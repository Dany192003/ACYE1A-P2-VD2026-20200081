/* =========================================================================
 * traza_ocultar.s - Traza del segundo caracter al ocultar (pedido del auxiliar)
 * Imprime los 8 bytes de la matriz donde se ocultaron los bits del SEGUNDO
 * caracter del mensaje, en binario, para verificar que su LSB forma ese
 * caracter.
 * Rutinas publicas:
 *   trazar_ocultar_segundo_caracter   imprime los 8 bytes (binario) del
 *                                     segundo caracter oculto
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global trazar_ocultar_segundo_caracter

/* ---- Textos del modulo ---- */
.section .data
txt_traza_ocultar_titulo:
    .asciz "\n--- Traza del segundo carácter oculto ---\n"
txt_traza_ocultar_caracter:
    .asciz "Segundo carácter: '"
txt_traza_ocultar_caracter_fin:
    .asciz "'\n"
txt_traza_ocultar_bytes:
    .asciz "Bytes de la matriz (binario):\n"
txt_traza_ocultar_salto:
    .asciz "\n"

.section .text

/* -------------------------------------------------------------------------
 * _imprimir_byte_binario
 * Imprime un byte en binario (8 bits, MSB primero) seguido de salto de linea.
 * Entradas : w0 = byte
 * Salidas  : ninguna
 * Modifica : x0-x5, x8, x19, x20 (temporales, se preservan)
 * ------------------------------------------------------------------------- */
_imprimir_byte_binario:
    stp   x29, x30, [sp, #-16]!
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!
    mov   w19, w0                         // guardar byte
    mov   w20, #7                         // contador de bit (7..0)
bucle_binario:
    lsr   w1, w19, w20
    and   w1, w1, #1
    add   w1, w1, #ASCII_CERO             // '0' o '1'
    sub   sp, sp, #16
    strb  w1, [sp]
    mov   x0, #STDOUT
    mov   x1, sp
    mov   x2, #1
    mov   x8, #SYS_WRITE
    svc   #0
    add   sp, sp, #16
    sub   w20, w20, #1
    cmp   w20, #0
    b.ge  bucle_binario
    CARGAR_DIRECCION x0, txt_traza_ocultar_salto
    bl    imprimir_cadena
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

/* -------------------------------------------------------------------------
 * trazar_ocultar_segundo_caracter
 * Imprime el segundo caracter del mensaje y los 8 bytes de la matriz donde
 * se ocultaron sus bits (en binario), para verificar que el LSB de cada
 * byte forma ese caracter.
 * Entradas : x0 = puntero al mensaje (cadena con 0x00)
 * Salidas  : ninguna
 * Modifica : x0-x9 (temporales); preserva x19-x26, x29, x30
 * ------------------------------------------------------------------------- */
puntero_mensaje   .req x19
puntero_fila      .req x20
filas_restantes   .req x21
bytes_en_fila     .req x22
puntero_byte      .req x23
stride_bytes      .req x24
contador_bytes    .req x25
segundo_caracter  .req w26

trazar_ocultar_segundo_caracter:
    stp   x29, x30, [sp, #-16]!
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!
    stp   x21, x22, [sp, #-16]!
    stp   x23, x24, [sp, #-16]!
    stp   x25, x26, [sp, #-16]!

    mov   puntero_mensaje, x0

    // Verificar que el mensaje tenga al menos 2 caracteres
    ldrb  w1, [puntero_mensaje]
    cbz   w1, traza_fin
    ldrb  w1, [puntero_mensaje, #1]
    cbz   w1, traza_fin
    mov   segundo_caracter, w1

    // Imprimir titulo y el segundo caracter
    CARGAR_DIRECCION x0, txt_traza_ocultar_titulo
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_traza_ocultar_caracter
    bl    imprimir_cadena
    sub   sp, sp, #16
    strb  w26, [sp]
    mov   x0, #STDOUT
    mov   x1, sp
    mov   x2, #1
    mov   x8, #SYS_WRITE
    svc   #0
    add   sp, sp, #16
    CARGAR_DIRECCION x0, txt_traza_ocultar_caracter_fin
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_traza_ocultar_bytes
    bl    imprimir_cadena

    // Recorrer la matriz como en ocultar_mensaje_bmp y mostrar los bytes 8..15
    CARGAR_DIRECCION x1, buf_imagen
    CARGAR_DIRECCION x2, var_offset_pixeles
    ldr   x2, [x2]
    add   puntero_fila, x1, x2
    CARGAR_DIRECCION x1, var_alto_absoluto
    ldr   filas_restantes, [x1]
    CARGAR_DIRECCION x1, var_stride
    ldr   stride_bytes, [x1]
    CARGAR_DIRECCION x1, var_ancho
    ldr   bytes_en_fila, [x1]
    add   bytes_en_fila, bytes_en_fila, bytes_en_fila, lsl #1

    mov   contador_bytes, #0

bucle_traza_filas:
    cbz   filas_restantes, traza_fin
    mov   puntero_byte, puntero_fila
    mov   x1, bytes_en_fila

bucle_traza_bytes:
    cbz   x1, siguiente_fila_traza
    cmp   contador_bytes, #8
    b.lt  saltar_byte
    cmp   contador_bytes, #16
    b.ge  traza_fin
    ldrb  w0, [puntero_byte]
    bl    _imprimir_byte_binario
saltar_byte:
    add   puntero_byte, puntero_byte, #1
    sub   x1, x1, #1
    add   contador_bytes, contador_bytes, #1
    b     bucle_traza_bytes

siguiente_fila_traza:
    add   puntero_fila, puntero_fila, stride_bytes
    sub   filas_restantes, filas_restantes, #1
    b     bucle_traza_filas

traza_fin:
    ldp   x25, x26, [sp], #16
    ldp   x23, x24, [sp], #16
    ldp   x21, x22, [sp], #16
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq puntero_mensaje
.unreq puntero_fila
.unreq filas_restantes
.unreq bytes_en_fila
.unreq puntero_byte
.unreq stride_bytes
.unreq contador_bytes
.unreq segundo_caracter
