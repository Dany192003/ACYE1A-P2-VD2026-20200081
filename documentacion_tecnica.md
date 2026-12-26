# Documentación técnica

**Proyecto 2: Editor de imágenes y Esteganografía en ARM64**
Arquitectura de Computadores y Ensambladores 1, Facultad de Ingeniería, USAC
Estudiante: Edwin Danilo Jerónimo Tomás, carnet 20200081

## Índice

1. Descripción y alcance
2. Entorno y compilación
3. Arquitectura del programa
4. Flujo del programa y del menú
5. Formato BMP de 24 bits
6. Filtros de color
7. Esteganografía LSB
8. Rutinas principales
9. Errores controlados
10. Pruebas realizadas
11. Decisiones de diseño y limitaciones
12. Cumplimiento de las restricciones del enunciado

---

## 1. Descripción y alcance

Aplicación de consola escrita por completo en ensamblador ARM64 que procesa imágenes BMP de 24 bits sin compresión. Trabaja directamente sobre los bytes del archivo, sin bibliotecas de imágenes ni libc.

| Función | Opción del menú |
|---|---|
| Filtro sepia | 1 |
| Escala de grises | 2 |
| Negativo fotográfico | 3 |
| Ocultar un mensaje en la imagen (esteganografía LSB) | 4 |
| Extraer el mensaje oculto | 5 |
| Salir | 6 |

Los filtros lineales usan aritmética entera con factor de escala 1024 y corrimientos de bits. No se usan registros de punto flotante ni instrucciones NEON.

**No incluye:** otros filtros, cifrado del mensaje, interfaz gráfica, BMP de otras profundidades de color o con compresión, otros formatos de imagen.

## 2. Entorno y compilación

| Elemento | Herramienta |
|---|---|
| Ensamblador | `aarch64-linux-gnu-as` (GNU Binutils 2.41) |
| Enlazador | `aarch64-linux-gnu-ld`, sin libc |
| Ejecución | `qemu-aarch64` en modo usuario (8.2.0) |
| Depuración | `gdb-multiarch` conectado a `qemu-aarch64 -g 1234` |
| Sistema de construcción | `make` |
| Editor | Visual Studio Code |

| Comando (desde la raíz del proyecto) | Acción |
|---|---|
| `make` | Ensambla todos los `.s` de `src/` y enlaza `build/p2` |
| `make run` | Compila y ejecuta con QEMU |
| `make debug` | Compila y deja QEMU esperando a GDB en el puerto 1234 |
| `make clean` | Borra `build/` |

El `Makefile` detecta automáticamente todos los `.s` de `src/` y de sus subcarpetas, y respeta esa estructura dentro de `build/`.

## 3. Arquitectura del programa

### 3.1 Estructura de carpetas y módulos

```
.
├── docs/
│   └── evidencias/               capturas de ejecución
├── include/
│   ├── consts.inc                constantes compartidas
│   └── macros.inc                macro CARGAR_DIRECCION
├── src/
│   ├── consola/
│   │   ├── consola_imprimir.s
│   │   └── consola_leer.s
│   ├── esteganografia/
│   │   ├── esteganografia_extraer.s
│   │   └── esteganografia_ocultar.s
│   ├── filtros/
│   │   ├── filtro_grises.s
│   │   ├── filtro_negativo.s
│   │   ├── filtro_recorrido.s
│   │   └── filtro_sepia.s
│   ├── imagen/
│   │   ├── bmp_cabecera.s
│   │   ├── bmp_cargar.s
│   │   ├── bmp_geometria.s
│   │   ├── bmp_guardar.s
│   │   ├── datos_imagen.s
│   │   ├── ruta_entrada.s
│   │   └── ruta_salida.s
│   ├── menu/
│   │   ├── menu_mostrar.s
│   │   └── menu_opcion.s
│   ├── traza/
│   │   ├── traza_comun.s
│   │   ├── traza_grises.s
│   │   ├── traza_negativo.s
│   │   ├── traza_ocultar.s
│   │   └── traza_sepia.s
│   └── main.s                    punto de entrada y bucle del menú
├── tests/                        imágenes BMP de prueba
├── documentacion_tecnica.md
├── .gitignore
├── Makefile
└── README.md
```

| Carpeta | Archivo | Responsabilidad |
|---|---|---|
| `src/` | `main.s` | Punto de entrada `_start`, secuencia de carga y bucle del menú |
| `consola/` | `consola_imprimir.s` | Escribir cadenas y números decimales en la salida estándar |
| | `consola_leer.s` | Leer una línea de la entrada estándar |
| `menu/` | `menu_mostrar.s` | Imprimir el menú principal |
| | `menu_opcion.s` | Leer y validar la opción (1 a 6) |
| `imagen/` | `datos_imagen.s` | Reserva del búfer de la imagen y variables de geometría compartidas |
| | `ruta_entrada.s` | Pedir la ruta y comprobar que sea absoluta |
| | `bmp_cargar.s` | Abrir el archivo y copiarlo completo a memoria; recargar el original |
| | `bmp_cabecera.s` | Validar la cabecera BMP |
| | `bmp_geometria.s` | Calcular ancho, alto, stride y offset de píxeles |
| | `ruta_salida.s` | Armar la ruta del archivo de salida |
| | `bmp_guardar.s` | Escribir el resultado en un archivo nuevo |
| `filtros/` | `filtro_recorrido.s` | Recorrer la matriz de píxeles saltando el relleno |
| | `filtro_grises.s`, `filtro_sepia.s`, `filtro_negativo.s` | Transformación de un píxel de cada filtro |
| `esteganografia/` | `esteganografia_ocultar.s` | Pedir el mensaje, validar capacidad y ocultar |
| | `esteganografia_extraer.s` | Reconstruir el mensaje a partir de los LSB |
| `traza/` | `traza_*.s` | Impresión paso a paso de los cálculos pedida por el enunciado |

Las constantes numéricas (syscalls, banderas de archivo, límites, offsets del BMP, coeficientes de los filtros) viven en `include/consts.inc`. Cada módulo conserva sus propios textos y búferes.

### 3.2 Mapa de memoria

Todo el almacenamiento está en `.data` y `.bss`; no se usa memoria dinámica.

| Símbolo | Tamaño | Archivo | Uso |
|---|---|---|---|
| `buf_imagen` | 16 777 216 bytes (16 MB) | `datos_imagen.s` | Archivo BMP completo |
| `buf_ruta_entrada` | 4 096 bytes | `datos_imagen.s` | Ruta escrita por el usuario |
| `var_tam_archivo` | 8 bytes | `datos_imagen.s` | Bytes leídos del archivo |
| `var_ancho` | 8 bytes | `datos_imagen.s` | Ancho en píxeles |
| `var_alto_absoluto` | 8 bytes | `datos_imagen.s` | Alto en píxeles (valor absoluto) |
| `var_stride` | 8 bytes | `datos_imagen.s` | Bytes por fila incluido el relleno |
| `var_offset_pixeles` | 8 bytes | `datos_imagen.s` | Posición del primer píxel en el archivo |
| `buf_ruta_salida` | 4 128 bytes | `ruta_salida.s` | Ruta del archivo de salida |
| `buf_mensaje_ocultar` | 100 bytes | `esteganografia_ocultar.s` | Mensaje a ocultar (máximo 99 caracteres) |
| `buf_mensaje_extraido` | 101 bytes | `esteganografia_extraer.s` | Mensaje recuperado (máximo 100 caracteres) |
| `buf_opcion` | 16 bytes | `menu_opcion.s` | Texto de la opción del menú |
| `buf_numero_texto` | 20 bytes | `consola_imprimir.s` | Dígitos de un número a imprimir |
| `buf_traza_originales`, `buf_linea_traza` | 16 bytes cada uno | `traza_ocultar.s` | Soporte de la traza de ocultar |

### 3.3 Llamadas al sistema de Linux AArch64

El número de la llamada va en `x8`, los argumentos en `x0` a `x5`, se ejecuta `svc #0` y el resultado vuelve en `x0` (negativo si hay error).

| Syscall | Número | Uso en el programa |
|---|---|---|
| `read` | 63 | Leer del teclado y del archivo BMP |
| `write` | 64 | Escribir en consola y en el archivo de salida |
| `openat` | 56 | Abrir el BMP de entrada y crear el de salida |
| `close` | 57 | Cerrar archivos |
| `exit` | 93 | Terminar el programa |

### 3.4 Convención de registros (AAPCS64)

| Registros | Uso |
|---|---|
| `x0` a `x7` | Argumentos y valor de retorno |
| `x0` a `x17` | Temporales; cada rutina documenta cuáles modifica |
| `x19` a `x28` | Se preservan: la rutina que los usa los guarda en la pila y los restaura |
| `x29`, `x30` | Se guardan en cada rutina que llama a otra con `bl` |
| `sp` | Siempre múltiplo de 16 |

Cada rutina tiene un encabezado con su descripción, entradas, salidas y registros modificados o preservados. Dentro de las rutinas, los registros importantes tienen nombre propio con `.req` (por ejemplo `canal_rojo`, `puntero_fila`, `stride_bytes`).

## 4. Flujo del programa y del menú

### 4.1 Diagrama de flujo general

```mermaid
flowchart TD
    A([Inicio]) --> B["Pedir ruta del BMP"]
    B --> C{"¿Ruta absoluta?"}
    C -- No --> B
    C -- Sí --> D["Abrir y cargar el archivo en buf_imagen"]
    D --> E{"¿Carga correcta?"}
    E -- No --> B
    E -- Sí --> F{"¿Cabecera BMP válida?"}
    F -- No --> B
    F -- Sí --> G["Calcular geometría: ancho, alto, stride y offset"]
    G --> H{"¿Offset y tamaño válidos?"}
    H -- No --> B
    H -- Sí --> I["Mostrar menú principal"]
    I --> J["Leer opción"]
    J --> K{"Opción"}
    K -- "inválida" --> I
    K -- "1, 2 o 3" --> L["Recargar imagen original"]
    L --> M["Trazar primer píxel, aplicar filtro, trazar píxel nuevo"]
    M --> S["Guardar archivo nuevo con sufijo"]
    S --> I
    K -- "4" --> N["Recargar original y pedir mensaje"]
    N --> O{"¿Mensaje válido y cabe en la imagen?"}
    O -- No --> I
    O -- Sí --> P["Capturar bytes, ocultar bits en el LSB, trazar la segunda letra"]
    P --> S
    K -- "5" --> Q["Recargar original, extraer e imprimir el mensaje"]
    Q --> I
    K -- "6" --> Z([Salir])
```

### 4.2 Comportamiento de cada opción

| Opción | Acción | Archivo de salida |
|---|---|---|
| 1 | Recarga el original, imprime la traza del primer píxel, aplica sepia | `<ruta sin extensión>_sepia.bmp` |
| 2 | Igual, con escala de grises | `<ruta sin extensión>_grises.bmp` |
| 3 | Igual, con negativo fotográfico | `<ruta sin extensión>_negativo.bmp` |
| 4 | Pide el mensaje, valida capacidad, oculta y traza la segunda letra | `<ruta sin extensión>_oculto.bmp` |
| 5 | Lee los LSB y muestra el mensaje en consola | Ninguno |
| 6 | Termina con código 0 | Ninguno |

El archivo original nunca se modifica. Cada operación parte siempre del archivo original: antes de ejecutarla se vuelve a cargar `buf_imagen` desde la ruta indicada al inicio. Para aplicar un filtro y además ocultar un mensaje, se aplica primero el filtro, se cierra el programa y se vuelve a ejecutar con la ruta del archivo ya filtrado, y se oculta el mensaje en él. Este orden es obligatorio porque un filtro posterior recalcula todos los bytes y destruiría el mensaje.

## 5. Formato BMP de 24 bits

### 5.1 Estructura del archivo

| Bloque | Tamaño | Rango | Contenido |
|---|---|---|---|
| Cabecera de archivo | 14 bytes | `0x00` a `0x0D` | Firma, tamaño total y posición de los píxeles |
| Cabecera de información | 40 bytes | `0x0E` a `0x35` | Dimensiones, profundidad de color y compresión |
| Matriz de píxeles | `stride × alto` | desde el offset de píxeles | Valores B, G y R de cada píxel |

### 5.2 Campos de la cabecera que usa el programa

Todos son enteros little-endian y se leen con `ldur`/`ldurh`/`ldursw` porque no están alineados.

| Campo | Offset | Tamaño | Condición |
|---|---|---|---|
| Firma | `0x00` | 2 bytes | Igual a `42 4D` ("BM") |
| Offset de píxeles | `0x0A` | 4 bytes | No menor que 54 y la matriz debe caber en el archivo |
| Ancho | `0x12` | 4 bytes | Mayor que 0 |
| Alto | `0x16` | 4 bytes con signo | Distinto de 0; si es negativo se usa su valor absoluto |
| Bits por píxel | `0x1C` | 2 bytes | Igual a 24 |
| Compresión | `0x1E` | 4 bytes | Igual a 0 |

### 5.3 Matriz de píxeles y relleno de filas

Cada píxel ocupa 3 bytes en el orden **B, G, R** (inverso al RGB de las fórmulas). Cada fila ocupa un múltiplo de 4 bytes:

```
stride       = ((ancho × 3 + 3) / 4) × 4
tamaño matriz = stride × alto
```

Si `ancho × 3` no es múltiplo de 4, al final de cada fila hay de 1 a 3 bytes de relleno que el programa nunca lee ni modifica. Ejemplos:

| Imagen | Bytes útiles por fila | Stride | Relleno por fila |
|---|---|---|---|
| 64 × 64 | 192 | 192 | 0 |
| 5 × 3 | 15 | 16 | 1 |

### 5.4 Validaciones, en el orden en que se ejecutan

| Paso | Rutina | Validación | Mensaje de error |
|---|---|---|---|
| 1 | `validar_ruta_absoluta` | La ruta empieza con `/` | La ruta debe ser absoluta |
| 2 | `cargar_archivo_bmp` | El archivo se abre y se lee completo, y cabe en 16 MB | No se pudo abrir / falló la lectura / supera 16 MB |
| 3 | `validar_cabecera_bmp` | Tamaño de al menos 54 bytes | Archivo demasiado pequeño |
| 4 | | Firma "BM" | No es un BMP |
| 5 | | 24 bits por píxel | Debe ser de 24 bits |
| 6 | | Compresión 0 | Está comprimido |
| 7 | | Ancho y alto distintos de 0 | Deben ser mayores que 0 |
| 8 | | Dimensiones no mayores que 16 777 216 (evita desbordes en los cálculos) | Dimensiones demasiado grandes |
| 9 | `calcular_geometria_bmp` | Offset de píxeles mayor o igual a 54 y `offset + stride × alto` no mayor que el tamaño del archivo | Offset inválido o archivo incompleto |

Si alguna validación falla se informa el error, no se modifica nada y el programa vuelve a pedir la ruta.

## 6. Filtros de color

### 6.1 Aritmética entera con factor 1024

Un filtro lineal calcula `[R' G' B'] = M · [R G B]` con coeficientes decimales. Para no usar punto flotante, cada coeficiente se multiplica por 1024 (2¹⁰) y se redondea; el resultado se divide con un corrimiento de 10 bits a la derecha:

```
K[i][j] = round(c[i][j] × 1024)
S       = K[i][1]·R + K[i][2]·G + K[i][3]·B
canal'  = min(255, (S + 512) >> 10)
```

| Paso | Operación | Instrucciones |
|---|---|---|
| 1 | Producto punto entero | `mul`, `madd` |
| 2 | Redondeo: sumar la mitad del divisor | `add ..., #512` |
| 3 | División entre 1024 | `lsr ..., #10` |
| 4 | Saturación al rango 0 a 255 | `cmp` y `csel` |

Análisis de rango: el peor caso es un píxel blanco con sepia, `S = (402 + 787 + 194) × 255 = 352 665`, que cabe en 32 bits. En grises la suma de pesos es exactamente 1024, por lo que el máximo es `(1024 × 255 + 512) >> 10 = 255` y la saturación nunca altera el resultado.

### 6.2 Matrices

| Filtro | Fila R' | Fila G' | Fila B' |
|---|---|---|---|
| Sepia | 402, 787, 194 | 357, 702, 172 | 279, 547, 134 |
| Grises | 306, 601, 117 | 306, 601, 117 | 306, 601, 117 |

Cada fila se aplica a los canales de entrada en el orden R, G, B. Las matrices salen de `[0.393 0.769 0.189]`, `[0.349 0.686 0.168]`, `[0.272 0.534 0.131]` y `[0.299 0.587 0.114]`, multiplicadas por 1024. Los tres canales de salida dependen de los tres canales originales, por eso el filtro sepia calcula los tres antes de escribir cualquiera.

### 6.3 Negativo fotográfico

```
R' = 255 − R = R XOR 0xFF
G' = 255 − G = G XOR 0xFF
B' = 255 − B = B XOR 0xFF
```

Restar de 255 equivale a invertir los 8 bits, así que cada canal se calcula con una sola instrucción, `eor ..., #0xFF`. No usa el factor 1024.

### 6.4 Recorrido de la matriz

`_aplicar_filtro_por_pixel` (en `filtro_recorrido.s`) recibe en `x0` la dirección de la rutina que transforma un píxel y la ejecuta con `blr` para cada píxel:

```
fila  = buf_imagen + offset_pixeles
repetir alto_absoluto veces:
    píxel = fila
    repetir ancho veces:
        rutina_pixel(píxel)        // reescribe B, G, R
        píxel += 3
    fila += stride                 // salta el relleno
```

Cada rutina de píxel recibe en `x0` la dirección del píxel (byte 0 = B, byte 1 = G, byte 2 = R) y solo usa registros temporales `w1` a `w7`.

### 6.5 Traza del primer píxel

Antes de aplicar el filtro, el programa imprime el cálculo completo del primer píxel de la matriz (los primeros 24 bits): los canales originales, cada producto, la suma, la suma más 512, el resultado del corrimiento y la saturación. Después del filtro imprime el píxel nuevo leído de memoria. Las rutinas están en `traza_grises.s`, `traza_sepia.s` y `traza_negativo.s`; el negativo muestra cada canal y su `XOR 0xFF`.

## 7. Esteganografía LSB

### 7.1 Fundamento

Cada canal es un byte de 0 a 255. Cambiar su bit menos significativo altera el tono en como máximo 1 unidad (menos de 0.4 %), un cambio imperceptible. Cada carácter ASCII ocupa 8 bits, por lo que se necesitan 8 bytes de color para guardarlo.

### 7.2 Ocultar (`esteganografia_ocultar.s`)

1. `pedir_mensaje_ocultar` lee el mensaje (máximo 99 caracteres), reemplaza el salto de línea final por 0x00 y devuelve su longitud. Si el mensaje está vacío (solo Enter), el programa vuelve al menú sin ocultar nada.
2. `validar_capacidad_ocultar` comprueba:
   ```
   (longitud + 1) × 8 ≤ ancho × alto × 3
   ```
   El `+ 1` corresponde al byte nulo de fin de mensaje. Si no cabe, informa el error y no modifica la imagen.
3. `ocultar_mensaje_bmp` recorre la matriz fila por fila, solo sobre los bytes útiles (el relleno se salta). Para cada bit del mensaje, del bit 0 al bit 7 de cada carácter:
   ```
   byte_imagen = (byte_imagen AND 0xFE) OR bit_del_mensaje
   ```
   Al terminar el último carácter se ocultan 8 ceros (el carácter nulo) como delimitador.

Capacidad máxima: `⌊ancho × alto × 3 / 8⌋ − 1` caracteres. Para 64 × 64 son 1 535; para 5 × 3 son 4.

### 7.3 Extraer (`esteganografia_extraer.s`)

1. Recorre la matriz con el mismo criterio que ocultar (mismos bytes, mismo orden, sin el relleno).
2. Lee el LSB de cada byte (`AND 0x01`), lo desplaza a la posición `0` a `7` con `LSL` y lo une con `OR` hasta completar un carácter.
3. Si el carácter es 0x00, termina e imprime el mensaje.
4. Si no aparece el nulo después de 100 caracteres, o la imagen se acaba antes, informa que la imagen no contiene un mensaje válido y no imprime lo leído.

La extracción no guarda ningún archivo: el resultado es el mensaje en consola.

### 7.4 Ejemplo: ocultar la letra "o" (0x6F = 01101111)

Los bits se ocultan del bit 0 al bit 7: 1, 1, 1, 1, 0, 1, 1, 0.

| Byte original | Bit | Byte nuevo |
|---|---|---|
| `11111001` | 1 | `11111001` |
| `00001100` | 1 | `00001101` |
| `00000000` | 1 | `00000001` |
| `11110110` | 1 | `11110111` |
| `00010000` | 0 | `00010000` |
| `00000000` | 1 | `00000001` |
| `11110011` | 1 | `11110011` |
| `00010100` | 0 | `00010100` |

### 7.5 Traza de la segunda letra

Para el ocultamiento se imprime la segunda letra del mensaje. Antes de ocultar, `capturar_bytes_segunda_letra` guarda los bytes originales de la matriz que recibirán esos bits (índices 8 a 15 de los bytes útiles, más el byte 16, que no se modifica). Después de ocultar, `trazar_ocultar_segundo_caracter` imprime cada byte como `canal original > nuevo` en binario, agrupados de 3 en 3 con una línea separadora, y al final los 8 bits de la letra. El LSB de los bytes nuevos, leído en orden, es el bit 0 al bit 7 de la letra.

La dirección de cada byte se calcula con `fila = k / (ancho × 3)`, `columna = k mod (ancho × 3)` y `dirección = base + fila × stride + columna`, por lo que el recorrido coincide con el de ocultar aun cuando la ventana cruza el relleno de una fila.

Ejemplo de salida para el mensaje `Hola mundo`:

```
tratando de ocultar: "Hola mundo"
segunda letra: "o" > 01101111
R 11111001 > 11111001
B 00001100 > 00001101
G 00000000 > 00000001
-----------------
R 11110110 > 11110111
B 00010000 > 00010000
G 00000000 > 00000001
-----------------
R 11110011 > 11110011
B 00010100 > 00010100
G 00000000
-----------------
01101111
```

## 8. Rutinas principales

Las rutinas públicas siguen la convención descrita en 3.4. "Modifica" lista los registros temporales; el resto se preserva.

### Consola y menú

| Rutina | Entradas | Salidas | Modifica |
|---|---|---|---|
| `imprimir_cadena` | `x0` = cadena terminada en 0x00 | ninguna | `x0`-`x2`, `x8` |
| `imprimir_numero_decimal` | `x0` = número sin signo | ninguna | `x0`-`x5`, `x8` |
| `leer_linea` | `x0` = búfer, `x1` = capacidad | `x0` = longitud sin el salto de línea | `x0`-`x2`, `x8`, `x9` |
| `mostrar_menu_principal` | ninguna | ninguna | `x0`-`x2`, `x8` |
| `leer_opcion_menu` | ninguna | `x0` = 1 a 6, o 0 si es inválida | `x0`-`x2`, `x8`, `x9` |

### Imagen BMP

| Rutina | Entradas | Salidas | Preserva |
|---|---|---|---|
| `pedir_ruta_imagen` | ninguna | `x0` = longitud de la ruta | `x29`, `x30` |
| `validar_ruta_absoluta` | `x0` = ruta | `x0` = 0 válida, 1 error | `x29`, `x30` |
| `cargar_archivo_bmp` | `x0` = ruta | `x0` = 0 éxito, 1 error | `x19`-`x21`, `x29`, `x30` |
| `recargar_imagen_original` | ninguna | ninguna | `x29`, `x30` |
| `validar_cabecera_bmp` | ninguna | `x0` = 0 válida, 1 error | `x29`, `x30` |
| `calcular_geometria_bmp` | ninguna | `x0` = 0 éxito, 1 error; guarda `var_ancho`, `var_alto_absoluto`, `var_stride`, `var_offset_pixeles` | `x29`, `x30` |
| `construir_ruta_salida` | `x0` = ruta de entrada, `x1` = sufijo | `x0` = dirección de `buf_ruta_salida` | `x29`, `x30` |
| `guardar_archivo_bmp` | `x0` = ruta de salida | `x0` = 0 éxito, 1 error | `x19`-`x22`, `x29`, `x30` |

`construir_ruta_salida` quita la extensión de la ruta de entrada (el último `.` después de la última `/`), agrega el sufijo y `.bmp`. `guardar_archivo_bmp` escribe el búfer completo con `openat` (crear o sobrescribir, permisos 0644), por lo que la cabecera es idéntica a la del original.

### Filtros

| Rutina | Entradas | Salidas | Notas |
|---|---|---|---|
| `aplicar_filtro_grises` | ninguna | ninguna | Aplica grises a toda la imagen |
| `aplicar_filtro_sepia` | ninguna | ninguna | Aplica sepia a toda la imagen |
| `aplicar_filtro_negativo` | ninguna | ninguna | Aplica negativo a toda la imagen |
| `_aplicar_filtro_por_pixel` | `x0` = rutina de píxel | ninguna | Preserva `x19`-`x24`; salta el relleno |

### Esteganografía

| Rutina | Entradas | Salidas | Preserva |
|---|---|---|---|
| `pedir_mensaje_ocultar` | ninguna | `x0` = longitud (0 si vacío o error) | `x29`, `x30` |
| `validar_capacidad_ocultar` | `x0` = longitud | `x0` = 0 cabe, 1 no cabe | `x29`, `x30` |
| `ocultar_mensaje_bmp` | `x0` = mensaje | ninguna | `x19`-`x26`, `x29`, `x30` |
| `extraer_mensaje_bmp` | ninguna | ninguna | `x19`-`x26`, `x29`, `x30` |

### Traza

| Rutina | Qué imprime |
|---|---|
| `trazar_grises_primer_pixel` | Cálculo de grises del primer píxel |
| `trazar_sepia_primer_pixel` | Cálculo de los tres canales de sepia del primer píxel |
| `trazar_negativo_primer_pixel` | Cálculo del negativo del primer píxel |
| `trazar_primer_pixel_nuevo` | Valores B, G y R del primer píxel después del filtro |
| `capturar_bytes_segunda_letra` | Nada; guarda los bytes originales antes de ocultar |
| `trazar_ocultar_segundo_caracter` | Ocultamiento de la segunda letra, en binario |

## 9. Errores controlados

| Mensaje | Causa |
|---|---|
| La ruta debe ser absoluta (debe iniciar con /) | La ruta no empieza con `/` |
| No se pudo abrir el archivo (no existe o no hay permiso) | `openat` devolvió un error |
| Falló la lectura del archivo | `read` devolvió un error (por ejemplo, una ruta que es un directorio) |
| El archivo supera el tamaño máximo de 16 MB | No cabe en `buf_imagen` |
| El archivo es demasiado pequeño para ser un BMP | Menos de 54 bytes |
| El archivo no es un BMP (firma distinta de BM) | Firma inválida |
| El BMP debe ser de 24 bits por píxel | Otra profundidad de color |
| El BMP está comprimido | Compresión distinta de 0 |
| El ancho y el alto del BMP deben ser mayores que 0 | Ancho o alto igual a 0 |
| Las dimensiones del BMP son demasiado grandes | Dimensión mayor que 16 777 216 |
| El offset de píxeles no es válido o el archivo está incompleto | Offset menor que 54 o matriz fuera del archivo |
| Opción inválida. Ingrese un número del 1 al 6 | Entrada del menú fuera de rango o con más de un carácter |
| El mensaje no cabe en la imagen | `(longitud + 1) × 8` supera `ancho × alto × 3` |
| La imagen no contiene un mensaje válido | No apareció el nulo en 100 caracteres o la imagen se acabó |
| No se pudo crear el archivo de salida | `openat` de salida falló (por ejemplo, carpeta de solo lectura) |
| Falló la escritura del archivo de salida | `write` devolvió un error |

## 10. Pruebas realizadas

Las capturas de cada prueba están en `docs/evidencias/`. Las imágenes de prueba están en `tests/`: `imagen_64x64.bmp` (sin relleno) e `imagen_5x3.bmp` (con 1 byte de relleno por fila).

### 10.1 Matriz de pruebas

| N° | Prueba | Entrada | Resultado esperado | Evidencia |
|---|---|---|---|---|
| 1 | Ruta relativa | `tests/imagen_64x64.bmp` | Error de ruta no absoluta; vuelve a pedir | `01_errores_ruta.png` |
| 2 | Archivo inexistente | `/tmp/no_existe.bmp` | Error al abrir; vuelve a pedir | `01_errores_ruta.png` |
| 3 | Ruta que es un directorio | `/tmp` | Error de lectura; vuelve a pedir | `01_errores_ruta.png` |
| 4 | Firma inválida | 100 bytes en cero | Error de firma | `02_errores_cabecera.png` |
| 5 | Archivo corto | primeros 20 bytes de un BMP | Error de tamaño | `02_errores_cabecera.png` |
| 6 | Bits por píxel distinto de 24 | campo `0x1C` en 32 | Error de 24 bits | `02_errores_cabecera.png` |
| 7 | Compresión distinta de 0 | campo `0x1E` en 1 | Error de compresión | `02_errores_cabecera.png` |
| 8 | Ancho igual a 0 | campo `0x12` en 0 | Error de dimensiones | `02_errores_cabecera.png` |
| 9 | Archivo truncado | primeros 1000 bytes de un BMP | Error de offset o archivo incompleto | `02_errores_cabecera.png` |
| 10 | Imagen válida 64 × 64 | `imagen_64x64.bmp` | Aparece el menú | `03_menu.png` |
| 11 | Imagen con relleno 5 × 3 | `imagen_5x3.bmp` | Aparece el menú (stride 16) | `03_menu.png` |
| 12 | Opción inválida | `x`, `9`, `12`, solo Enter | Error y vuelve al menú | `03_menu.png` |
| 13 | Sepia | 64 × 64 y 5 × 3 | Traza del primer píxel y archivo `_sepia.bmp` | `04_sepia.png` |
| 14 | Grises | 64 × 64 y 5 × 3 | Traza del primer píxel y archivo `_grises.bmp` | `05_grises.png` |
| 15 | Negativo | 64 × 64 y 5 × 3 | Traza del primer píxel y archivo `_negativo.bmp` | `06_negativo.png` |
| 16 | Ocultar y extraer en 64 × 64 | `Hola mundo` | Traza de la segunda letra; al extraer del `_oculto.bmp` aparece `Hola mundo` | `07_ocultar_extraer.png` |
| 17 | Ocultar y extraer con relleno | 5 × 3 con `Hola` | La ventana de la segunda letra cruza el relleno; se recupera `Hola` | `08_ocultar_relleno.png` |
| 18 | Capacidad insuficiente | 5 × 3 con `abcde` | Error de capacidad; no se genera archivo | `09_capacidad.png` |
| 19 | Extraer sin mensaje | `imagen_64x64.bmp` original | Error de mensaje no válido | `10_sin_mensaje.png` |
| 20 | Mensaje de 99 caracteres | 64 × 64 | Se oculta y se extrae completo | `11_mensaje_largo.png` |
| 21 | Alto negativo | BMP con alto -64 | Se procesa igual que el de alto positivo | `12_alto_negativo.png` |
| 22 | Original intacto | `md5sum` antes y después de cada operación | Mismo valor | `13_md5.png` |

Imagen con alto negativo (prueba 21), derivada de la de 64 × 64:

```
cp tests/imagen_64x64.bmp tests/imagen_alto_negativo.bmp
printf '\xc0\xff\xff\xff' | dd of=tests/imagen_alto_negativo.bmp bs=1 seek=22 conv=notrunc
```

### 10.2 Comparación entre el cálculo entero y el de punto flotante

El enunciado pide verificar cada filtro con un píxel de referencia calculado en punto flotante y compararlo con el resultado entero. El cálculo flotante se hizo fuera del programa (calculadora) y se redondea al entero más cercano.

**Píxel de referencia del enunciado** (B = 36, G = 28, R = 237)

| Salida | Suma S | S + 512 | `>> 10` (entero) | Flotante | Redondeado | Diferencia |
|---|---|---|---|---|---|---|
| Sepia R' | 124 294 | 124 806 | 121 | 121.477 | 121 | 0 |
| Sepia G' | 110 457 | 110 969 | 108 | 107.969 | 108 | 0 |
| Sepia B' | 86 263 | 86 775 | 84 | 84.132 | 84 | 0 |
| Grises Y | 93 562 | 94 074 | 91 | 91.403 | 91 | 0 |
| Negativo (R', G', B') | | | 18, 227, 219 | 18, 227, 219 | | 0 |

**Primer píxel de `imagen_64x64.bmp`** (B = 0, G = 128, R = 255)

| Salida | Suma S | S + 512 | `>> 10` (entero) | Flotante | Redondeado | Diferencia |
|---|---|---|---|---|---|---|
| Sepia R' | 203 246 | 203 758 | 198 | 198.647 | 199 | 1 |
| Sepia G' | 180 891 | 181 403 | 177 | 176.803 | 177 | 0 |
| Sepia B' | 141 161 | 141 673 | 138 | 137.712 | 138 | 0 |
| Grises Y | 154 958 | 155 470 | 151 | 151.381 | 151 | 0 |
| Negativo (R', G', B') | | | 0, 127, 255 | 0, 127, 255 | | 0 |

La diferencia máxima es 1, y proviene de redondear los coeficientes a enteros (por ejemplo `0.393 × 1024 = 402.4` pasa a 402). Está dentro de la precisión esperada de la aritmética de punto fijo con factor 1024.

## 11. Decisiones de diseño y limitaciones

| Tema | Decisión |
|---|---|
| Tras un error de ruta, carga o cabecera | Se vuelve a pedir la ruta |
| Nombre del archivo de salida | `<ruta sin extensión>_<sufijo>.bmp` con los sufijos `_sepia`, `_grises`, `_negativo` y `_oculto`; si existe, se sobrescribe |
| Operaciones sobre la misma imagen | Cada opción recarga el original; para combinar filtro y mensaje se reinicia el programa con el archivo ya filtrado |
| Alto del BMP | Se acepta cualquier alto distinto de 0; si es negativo se usa el valor absoluto |
| Largo del mensaje | Máximo 99 caracteres (búfer de 100 bytes con el nulo) |
| Límite de extracción | 100 caracteres; pasado ese límite sin nulo se informa el error |
| Memoria | Reserva fija de 16 MB en `.bss` para la imagen |

Limitaciones conocidas:

| Limitación | Detalle |
|---|---|
| Mensaje de más de 99 caracteres | Se ocultan los primeros 99; el resto de la línea queda pendiente en la entrada estándar y llega al menú como opciones inválidas |
| Fin de entrada (Ctrl+D) en la petición de ruta | El programa vuelve a pedir la ruta indefinidamente |
| Byte 0x00 en el mensaje | No se valida; por teclado solo puede ingresarse con una combinación especial de control |
| Imágenes de más de 16 MB | Se rechazan con un error |

## 12. Cumplimiento de las restricciones del enunciado

| Restricción | Cumplimiento |
|---|---|
| Lógica en ensamblador ARM64 | Todo el programa está en `.s` |
| Sin librerías externas de C (`printf`, `malloc`, `realloc`) | Se enlaza con `ld` sin libc; solo syscalls |
| Sin punto flotante ni NEON en los filtros | Solo registros `x` y `w`; instrucciones enteras |
| Filtros lineales con factor 1024 | `mul`/`madd`, `+ 512`, `lsr #10`, saturación |
| Ruta absoluta; la relativa se rechaza | `validar_ruta_absoluta` |
| Validaciones de archivo y de cabecera | Sección 5.4 |
| Reserva de memoria de varios MB | 16 MB en `.bss` |
| Padding consistente al filtrar, ocultar y extraer | Todos recorren la matriz fila por fila usando el stride |
| Capacidad: `(longitud + 1) × 8 ≤ ancho × alto × 3` | `validar_capacidad_ocultar` |
| Salto de línea del mensaje reemplazado por 0x00 | `leer_linea` |
| Límite de extracción de 100 caracteres | `LIMITE_EXTRACCION` |
| Filtro primero y esteganografía al final | Sección 4.2 |
| El original no se modifica; resultado en archivo nuevo con la misma cabecera | `guardar_archivo_bmp` |
| Menú de 6 opciones que vuelve tras cada operación | `main.s` |
| Impresión del cálculo del primer píxel y de la segunda letra | Módulos de `traza/` |
| Código modular, comentado y con convención AAPCS64 | Secciones 3.1 y 3.4 |
| Repositorio con historial de commits | GitHub `ACYE1A-P2-VD2026-20200081` |
