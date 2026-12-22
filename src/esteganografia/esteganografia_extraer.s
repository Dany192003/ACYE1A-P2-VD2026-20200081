/* =========================================================================
 * esteganografia_extraer.s - Extraer mensaje del LSB de la imagen
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * PDF 3.2: 1 caracter ASCII = 8 bits = 8 bytes de imagen (1 bit por byte).
 * PDF 3.5: el mensaje termina en un byte 0x00 (terminador).
 * PDF 3.2.1: si no aparece el nulo tras LIMITE_EXTRACCION caracteres, la
 *            extraccion se detiene y se informa el error.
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
    .asciz "(el mensaje está vacío)\n"
txt_extraer_salto:
    .asciz "\n"
txt_extraer_error_sin_mensaje:
    .asciz "Error: la imagen no contiene un mensaje válido (no se encontró el terminador).\n"

/* ---- Memoria reservada ---- */
.section .bss
.balign 16
buf_mensaje_extraido: .skip LIMITE_EXTRACCION + 1   // caracteres mas el nulo

.section .text

/* -------------------------------------------------------------------------
 * extraer_mensaje_bmp
 * Lee el LSB de los bytes de la matriz y reconstruye el mensaje hasta
 * encontrar el terminador 0x00. Lo imprime en consola. Si no hay terminador
 * dentro de LIMITE_EXTRACCION caracteres, o la imagen se acaba antes,
 * informa el error y no imprime nada del contenido leido.
 * Entradas : ninguna (lee buf_imagen y la geometria)
 * Salidas  : ninguna
 * Modifica : x0-x9 (temporales); preserva x19-x26, x29, x30
 * Alias    : x19 = puntero_fila, x20 = filas_restantes, x21 = bytes_en_fila,
 *            x22 = puntero_byte, x23 = stride_bytes, x24 = indice_mensaje,
 *            w25 = byte_actual, w26 = contador_bits
 * ------------------------------------------------------------------------- */
puntero_fila      .req x19
filas_restantes   .req x20
bytes_en_fila     .req x21
puntero_byte      .req x22
stride_bytes      .req x23
indice_mensaje    .req x24
byte_actual       .req w25             // byte en construccion
contador_bits     .req w26             // bit actual (0 a 7)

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

    mov   indice_mensaje, #0              // posicion en buf_mensaje_extraido
    mov   byte_actual, #0
    mov   contador_bits, #0

extraer_bucle_filas:
    cbz   filas_restantes, extraer_error_sin_terminador   // imagen agotada sin nulo
    mov   puntero_byte, puntero_fila
    mov   x1, bytes_en_fila               // bytes utiles de esta fila

extraer_bucle_bytes:
    cbz   x1, extraer_siguiente_fila      // fin de la fila: saltar el relleno
    ldrb  w2, [puntero_byte]
    and   w2, w2, #1                      // w2 = LSB del byte de imagen
    lsl   w2, w2, contador_bits           // llevarlo a su posicion en el caracter
    orr   byte_actual, byte_actual, w2
    add   puntero_byte, puntero_byte, #1
    sub   x1, x1, #1
    add   contador_bits, contador_bits, #1
    cmp   contador_bits, #8
    b.lt  extraer_bucle_bytes             // faltan bits para completar el byte

    // Byte completo
    mov   contador_bits, #0
    cbz   byte_actual, extraer_terminador // 0x00: fin del mensaje
    cmp   indice_mensaje, #LIMITE_EXTRACCION
    b.hs  extraer_error_sin_terminador    // ya hay LIMITE_EXTRACCION caracteres y sigue sin nulo
    CARGAR_DIRECCION x2, buf_mensaje_extraido
    strb  byte_actual, [x2, indice_mensaje]
    add   indice_mensaje, indice_mensaje, #1
    mov   byte_actual, #0
    b     extraer_bucle_bytes

extraer_siguiente_fila:
    add   puntero_fila, puntero_fila, stride_bytes
    sub   filas_restantes, filas_restantes, #1
    b     extraer_bucle_filas

extraer_terminador:
    CARGAR_DIRECCION x2, buf_mensaje_extraido
    strb  wzr, [x2, indice_mensaje]       // cerrar la cadena con el nulo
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
    b     extraer_ret

extraer_error_sin_terminador:
    CARGAR_DIRECCION x0, txt_extraer_error_sin_mensaje
    bl    imprimir_cadena

extraer_ret:
    ldp   x25, x26, [sp], #16             // restaurar en orden inverso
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
