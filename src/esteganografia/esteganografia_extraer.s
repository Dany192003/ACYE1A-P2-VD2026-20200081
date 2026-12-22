/* =========================================================================
 * esteganografia_extraer.s - Extraer mensaje del LSB de la imagen
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * PDF 3.2: 1 caracter ASCII = 8 bits = 8 bytes de imagen (1 bit por byte).
 * PDF 3.5: el mensaje termina en un byte 0x00 (terminador).
 * Recorre la matriz fila por fila respetando el stride (PDF 1.5: saltar
 * el padding). Reconstruye cada byte leyendo el LSB de 8 bytes consecutivos
 * de la matriz. Imprime el mensaje en consola (no guarda archivo: el
 * resultado de extraer es el mensaje, PDF 3.2).
 * Rutinas publicas:
 *   extraer_mensaje_bmp   lee el mensaje del LSB y lo imprime
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global extraer_mensaje_bmp

/* ---- Textos del modulo ---- */
.section .data
txt_extraer_titulo:
    .asciz "\n--- Mensaje extraído ---\n"
txt_extraer_vacio:
    .asciz "(no hay mensaje oculto o está vacío)\n"
txt_extraer_salto:
    .asciz "\n"

/* ---- Memoria reservada ---- */
.section .bss
.balign 16
buf_mensaje_extraido: .skip MSG_MAX     // mensaje reconstruido

.section .text

/* -------------------------------------------------------------------------
 * extraer_mensaje_bmp
 * Lee el LSB de los bytes de la matriz y reconstruye el mensaje hasta
 * encontrar el terminador 0x00. Lo imprime en consola.
 * Entradas : ninguna (lee buf_imagen y la geometria)
 * Salidas  : ninguna
 * Modifica : x0-x9 (temporales); preserva x19-x26, x29, x30
 * Alias    : x19 = puntero_fila, x20 = filas_restantes, x21 = bytes_en_fila,
 *            x22 = puntero_byte, x23 = stride_bytes, x24 = indice_mensaje,
 *            x25 = byte_actual, x26 = contador_bits
 * ------------------------------------------------------------------------- */
puntero_fila      .req x19
filas_restantes   .req x20
bytes_en_fila     .req x21
puntero_byte      .req x22
stride_bytes      .req x23
indice_mensaje    .req x24
byte_actual       .req w25             // w25: byte en construccion (32 bits)
contador_bits     .req w26             // w26: bit actual (32 bits)

extraer_mensaje_bmp:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved
    stp   x21, x22, [sp, #-16]!
    stp   x23, x24, [sp, #-16]!
    stp   x25, x26, [sp, #-16]!

    CARGAR_DIRECCION x1, buf_imagen
    CARGAR_DIRECCION x2, var_offset_pixeles
    ldr   x2, [x2]
    add   puntero_fila, x1, x2            // primera fila = inicio + offset
    CARGAR_DIRECCION x1, var_alto_absoluto
    ldr   filas_restantes, [x1]
    CARGAR_DIRECCION x1, var_stride
    ldr   stride_bytes, [x1]
    CARGAR_DIRECCION x1, var_ancho
    ldr   bytes_en_fila, [x1]
    add   bytes_en_fila, bytes_en_fila, bytes_en_fila, lsl #1  // ancho * 3 bytes por fila

    mov   indice_mensaje, #0              // indice en buf_mensaje_extraido
    mov   byte_actual, #0
    mov   contador_bits, #0

bucle_filas:
    cbz   filas_restantes, extraer_fin
    mov   puntero_byte, puntero_fila
    mov   x1, bytes_en_fila

bucle_bytes_fila:
    cbz   x1, siguiente_fila
    // Leer el LSB del byte actual de la matriz
    ldrb  w2, [puntero_byte]
    and   w2, w2, #1                       // w2 = LSB (0 o 1)

    // Poner el bit en la posicion contador_bits del byte en construccion
    lsl   w2, w2, contador_bits
    orr   byte_actual, byte_actual, w2

    add   puntero_byte, puntero_byte, #1
    sub   x1, x1, #1

    add   contador_bits, contador_bits, #1
    cmp   contador_bits, #8
    b.lt  bucle_bytes_fila                 // aun faltan bits para completar el byte

    // Byte completo: guardar en buf_mensaje_extraido
    mov   contador_bits, #0
    // Si es el terminador 0x00, terminar
    cbz   byte_actual, extraer_terminador
    // Si el mensaje ya llego a MSG_MAX-1, terminar (evitar desborde)
    mov   x2, #MSG_MAX
    sub   x2, x2, #1
    cmp   indice_mensaje, x2
    b.ge  extraer_terminador
    // Guardar el byte y avanzar el indice
    CARGAR_DIRECCION x2, buf_mensaje_extraido
    strb  byte_actual, [x2, indice_mensaje]
    add   indice_mensaje, indice_mensaje, #1
    mov   byte_actual, #0
    b     bucle_bytes_fila

siguiente_fila:
    add   puntero_fila, puntero_fila, stride_bytes
    sub   filas_restantes, filas_restantes, #1
    b     bucle_filas

extraer_terminador:
    // Poner el nulo al final del mensaje extraido
    CARGAR_DIRECCION x2, buf_mensaje_extraido
    strb  wzr, [x2, indice_mensaje]

extraer_fin:
    // Imprimir el mensaje
    CARGAR_DIRECCION x0, txt_extraer_titulo
    bl    imprimir_cadena
    cbz   indice_mensaje, extraer_imprimir_vacio
    CARGAR_DIRECCION x0, buf_mensaje_extraido
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_extraer_salto
    bl    imprimir_cadena
    b     extraer_ret
extraer_imprimir_vacio:
    CARGAR_DIRECCION x0, txt_extraer_vacio
    bl    imprimir_cadena

extraer_ret:
    ldp   x25, x26, [sp], #16              // restaurar en orden inverso
    ldp   x23, x24, [sp], #16
    ldp   x21, x22, [sp], #16
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq puntero_fila
.unreq filas_restantes
.unreq bytes_en_fila
.unreq puntero_byte
.unreq stride_bytes
.unreq indice_mensaje
.unreq byte_actual
.unreq contador_bits
