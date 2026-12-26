# Proyecto 2: Editor de imágenes y Esteganografía en ARM64

Arquitectura de Computadores y Ensambladores 1, USAC. Estudiante: Edwin Danilo Jerónimo Tomás, carnet: 20200081.

Aplicación de consola en ensamblador ARM64 que procesa BMP de 24 bits sin compresión: tres filtros de color y esteganografía en el bit menos significativo. Solo usa syscalls de Linux (sin libc, sin punto flotante, sin NEON).

| Opción | Función | Archivo de salida |
|---|---|---|
| 1 | Filtro sepia | `<ruta>_sepia.bmp` |
| 2 | Escala de grises | `<ruta>_grises.bmp` |
| 3 | Negativo fotográfico | `<ruta>_negativo.bmp` |
| 4 | Ocultar mensaje (máx. 99 caracteres) | `<ruta>_oculto.bmp` |
| 5 | Extraer mensaje | Se muestra en consola |
| 6 | Salir | |

El archivo original nunca se modifica.

## Requisitos

```
sudo apt install binutils-aarch64-linux-gnu qemu-user make gdb-multiarch
```

## Uso

Desde la raíz del proyecto:

| Comando | Acción |
|---|---|
| `make run` | Compila y ejecuta con `qemu-aarch64` |
| `make debug` | Deja QEMU esperando a GDB en el puerto 1234 |
| `make clean` | Borra `build/` |

El programa pide la **ruta absoluta** de un BMP de 24 bits y muestra el menú. Para aplicar un filtro y luego ocultar un mensaje, se aplica el filtro, se reinicia el programa y se usa el archivo ya filtrado.

## Estructura

```
docs/evidencias/    capturas de ejecución
include/            consts.inc, macros.inc
src/
  main.s            punto de entrada y bucle del menú
  consola/          entrada y salida de consola
  menu/             menú y lectura de la opción
  imagen/           ruta, carga, validación y guardado del BMP
  filtros/          sepia, grises, negativo y recorrido de píxeles
  esteganografia/   ocultar y extraer
  traza/            impresión paso a paso de los cálculos
tests/              imágenes BMP de prueba
```

Documentación completa: [documentacion_tecnica.md](documentacion_tecnica.md).
