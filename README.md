# Proyecto 2: Editor de imágenes y Esteganografía en ARM64

Arquitectura de Computadores y Ensambladores 1, Facultad de Ingeniería, Universidad de San Carlos de Guatemala.

Estudiante: Edwin Danilo Jerónimo Tomás, carnet: 20200081

Aplicación de consola escrita en ensamblador ARM64 (AArch64, GNU as) que procesa imágenes BMP de 24 bits sin compresión. Aplica tres filtros de color y permite ocultar y extraer mensajes de texto en el bit menos significativo de los bytes de color. Usa solo llamadas al sistema de Linux: sin libc, sin punto flotante y sin NEON.

## Funciones

| Opción | Función | Archivo de salida |
|---|---|---|
| 1 | Filtro sepia | `<ruta>_sepia.bmp` |
| 2 | Escala de grises | `<ruta>_grises.bmp` |
| 3 | Negativo fotográfico | `<ruta>_negativo.bmp` |
| 4 | Ocultar un mensaje en la imagen | `<ruta>_oculto.bmp` |
| 5 | Extraer el mensaje oculto | Se muestra en consola |
| 6 | Salir | |

El archivo original nunca se modifica. Cada operación parte del archivo original cargado al inicio. Para aplicar un filtro y además ocultar un mensaje, se aplica primero el filtro, se cierra el programa y se vuelve a ejecutar con la ruta del archivo ya filtrado.

## Requisitos

| Herramienta | Paquete en Debian, Ubuntu o Deepin |
|---|---|
| Ensamblador y enlazador ARM64 | `binutils-aarch64-linux-gnu` |
| Emulador ARM64 en modo usuario | `qemu-user` |
| Compilación | `make` |
| Depuración (opcional) | `gdb-multiarch` |

```
sudo apt install binutils-aarch64-linux-gnu qemu-user make gdb-multiarch
```

También puede ejecutarse en un equipo ARM64 real, como una Raspberry Pi, sin QEMU.

## Compilación y ejecución

Todos los comandos se ejecutan desde la raíz del proyecto.

| Comando | Acción |
|---|---|
| `make` | Compila todo y genera `build/p2` |
| `make run` | Compila y ejecuta con `qemu-aarch64` |
| `make debug` | Compila y deja QEMU esperando a GDB en el puerto 1234 |
| `make clean` | Borra `build/` |

Depuración con GDB, en dos terminales:

```
make debug
gdb-multiarch -q build/p2 -ex "set architecture aarch64" -ex "target remote :1234"
```

## Uso

1. Al iniciar, el programa pide la **ruta absoluta** de un BMP de 24 bits. Una ruta relativa se rechaza.
2. Si el archivo y su cabecera son válidos, se muestra el menú principal:

```
==== MENU PRINCIPAL ====
1. Aplicar filtro sepia
2. Aplicar escala de grises
3. Aplicar negativo fotográfico
4. Ocultar mensaje en la imagen
5. Extraer mensaje de la imagen
6. Salir
========================
Seleccione una opción:
```

3. Tras cada operación el programa vuelve al menú. La opción 6 termina la ejecución.
4. En los filtros se imprime paso a paso el cálculo del primer píxel; al ocultar, se imprime el ocultamiento de la segunda letra del mensaje.
5. El mensaje a ocultar admite hasta 99 caracteres.

Para recuperar un mensaje, se ejecuta el programa con la ruta del archivo `_oculto.bmp` y se elige la opción 5.

Las imágenes de prueba se generan con Paint de Windows o KolourPaint, guardadas como BMP de 24 bits. Hay ejemplos en `tests/`.

## Estructura del proyecto

```
.
├── Makefile
├── include/
│   ├── consts.inc            constantes compartidas
│   └── macros.inc            macro CARGAR_DIRECCION
├── src/
│   ├── main.s                punto de entrada y bucle del menú
│   ├── consola/              entrada y salida de consola
│   ├── menu/                 impresión del menú y lectura de la opción
│   ├── imagen/               ruta, carga, validación y guardado del BMP
│   ├── filtros/              sepia, grises, negativo y recorrido de píxeles
│   ├── esteganografia/       ocultar y extraer mensajes
│   └── traza/                impresión paso a paso de los cálculos
├── docs/
│   ├── documentacion_tecnica.md
│   └── evidencias/           capturas de ejecución
└── tests/                    imágenes BMP de prueba
```

## Documentación

La explicación de la arquitectura, el flujo del menú, las rutinas principales, las fórmulas de los filtros, el formato de la cabecera BMP, el procedimiento de ocultación y extracción, el diagrama de flujo, las pruebas y los errores controlados está en [`docs/documentacion_tecnica.md`](docs/documentacion_tecnica.md).

## Resumen técnico

| Tema | Detalle |
|---|---|
| Filtros lineales | Aritmética entera con factor 1024: `(K1·R + K2·G + K3·B + 512) >> 10`, saturado a 255 |
| Negativo | `canal XOR 0xFF` |
| Esteganografía | LSB de cada byte de color, 8 bytes por carácter, bit 0 primero, terminador 0x00 |
| Capacidad | `(longitud + 1) × 8 ≤ ancho × alto × 3` |
| Límite de extracción | 100 caracteres sin encontrar el terminador |
| Relleno de filas | Se salta al filtrar, ocultar y extraer |
| Memoria | Búfer fijo de 16 MB para la imagen |
| Convención de llamadas | AAPCS64 |
