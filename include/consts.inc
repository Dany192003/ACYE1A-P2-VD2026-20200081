/* =========================================================================
 * consts.inc - Constantes globales del proyecto
 * Proposito: definir con nombre los valores numericos usados en varios
 * modulos (syscalls, banderas de archivo, limites y offsets del BMP).
 * Uso: cada modulo lo carga con   .include "consts.inc"
 * Nota: .equ no genera codigo ni datos; el ensamblador sustituye el valor.
 * ========================================================================= */

/* ---- Numeros de syscall de Linux AArch64 (van en x8, luego svc #0) ---- */
.equ SYS_OPENAT,   56            // openat(dirfd, ruta, flags, modo)
.equ SYS_CLOSE,    57            // close(fd)
.equ SYS_LSEEK,    62            // lseek(fd, desplazamiento, origen)
.equ SYS_READ,     63            // read(fd, buffer, cantidad)
.equ SYS_WRITE,    64            // write(fd, buffer, cantidad)
.equ SYS_EXIT,     93            // exit(codigo)

/* ---- Argumentos de openat ---- */
.equ AT_FDCWD,     -100          // dirfd: rutas relativas al directorio actual
.equ O_RDONLY,     0             // abrir solo para lectura
.equ O_WCT,        0x241         // O_WRONLY | O_CREAT | O_TRUNC (crear/sobrescribir)
.equ MODE_0644,    0x1A4         // permisos rw-r--r-- del archivo creado

/* ---- Descriptores estandar ---- */
.equ STDIN,        0             // entrada de teclado
.equ STDOUT,       1             // salida de consola

/* ---- Limites de memoria y de texto ---- */
.equ IMG_MAX,      16777216      // tamano del buffer de imagen: 16 MB
.equ PATH_MAX,     4096          // largo maximo de una ruta
.equ MSG_MAX,      100           // largo maximo del mensaje oculto/extraido

/* ---- Offsets de campos en la cabecera BMP (little-endian) ---- */
.equ OFF_SIG,      0x00          // firma "BM" (2 bytes)
.equ OFF_PIXOFF,   0x0A          // offset donde inician los pixeles (4 bytes)
.equ OFF_WIDTH,    0x12          // ancho en pixeles (4 bytes)
.equ OFF_HEIGHT,   0x16          // alto en pixeles (4 bytes, puede ser negativo)
.equ OFF_BPP,      0x1C          // bits por pixel, debe ser 24 (2 bytes)
.equ OFF_COMPR,    0x1E          // compresion, debe ser 0 (4 bytes)

/* ---- Caracteres ASCII y limites de texto ---- */
.equ ASCII_SALTO_LINEA,   10     // 0x0A: fin de linea al pulsar Enter
.equ ASCII_CERO,          48     // '0': base para convertir un digito a texto
.equ NUMERO_MAX_DIGITOS,  20     // digitos maximos de un entero de 64 bits

/* ---- Menu principal: numero de cada opcion ---- */
.equ OPCION_SEPIA,        1      // aplicar filtro sepia
.equ OPCION_GRISES,       2      // aplicar escala de grises
.equ OPCION_NEGATIVO,     3      // aplicar negativo fotografico
.equ OPCION_OCULTAR,      4      // ocultar mensaje en la imagen
.equ OPCION_EXTRAER,      5      // extraer mensaje de la imagen
.equ OPCION_SALIR,        6      // terminar el programa
.equ OPCION_BUF_TAM,      16     // tamano del buffer donde se lee la opcion

/* ---- Rutas ---- */
.equ ASCII_BARRA,         47     // '/': toda ruta absoluta empieza con este caracter

/* ---- Validacion de cabecera BMP ---- */
.equ TAM_CABECERA_BMP,    54     // bytes de BITMAPFILEHEADER + BITMAPINFOHEADER
.equ FIRMA_BM,            0x4D42 // "BM" leido como halfword little-endian
.equ BPP_REQUERIDO,       24     // unico formato soportado: 24 bits por pixel

/* ---- Archivo de salida ---- */
.equ ASCII_PUNTO,         46     // '.': separa el nombre de la extension
.equ RUTA_SALIDA_TAM,     PATH_MAX + 32   // ruta de entrada + sufijo + ".bmp"

/* ---- Filtros: aritmetica de punto fijo con factor 1024 (PDF 2.2 a 2.4) ---- */
.equ BYTES_POR_PIXEL,        3     // B, G y R
.equ ESCALA_DESPLAZAMIENTO,  10    // 1024 = 2^10: division por corrimiento
.equ ESCALA_REDONDEO,        512   // medio divisor, para redondear al mas cercano

/* ---- Escala de grises: pesos por canal de entrada (suman 1024) ---- */
.equ K_GRIS_ROJO,            306   // 0.299 * 1024
.equ K_GRIS_VERDE,           601   // 0.587 * 1024
.equ K_GRIS_AZUL,            117   // 0.114 * 1024

/* ---- Sepia: pesos por canal, K_SEPIA_<salida>_<entrada> (PDF 2.3) ---- */
.equ K_SEPIA_R_R,   402          // R' = 402*R + 787*G + 194*B
.equ K_SEPIA_R_G,   787
.equ K_SEPIA_R_B,   194
.equ K_SEPIA_G_R,   357          // G' = 357*R + 702*G + 172*B
.equ K_SEPIA_G_G,   702
.equ K_SEPIA_G_B,   172
.equ K_SEPIA_B_R,   279          // B' = 279*R + 547*G + 134*B
.equ K_SEPIA_B_G,   547
.equ K_SEPIA_B_B,   134

/* ---- Negativo: mascara de inversion por canal (PDF 2.3) ---- */
.equ MASCARA_NEGATIVO,       0xFF   // R' = R XOR 0xFF = 255 - R

/* ---- Esteganografia: limite de extraccion (PDF 3.2.1) ---- */
.equ LIMITE_EXTRACCION,  100   // maximo de caracteres a extraer
