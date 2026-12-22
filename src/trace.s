/* =========================================================================
 * trace.s - Traza del calculo del primer pixel
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * El PDF (3.2, IMPORTANTE) pide imprimir cada paso del calculo, desde la
 * matriz RGB inicial hasta los valores nuevos, solo para el primer pixel
 * (los primeros 24 bits de la matriz de colores).
 * Rutinas publicas:
 *   trazar_grises_primer_pixel   imprime el calculo del filtro de grises
 *                                (se llama ANTES de aplicar el filtro)
 *   trazar_primer_pixel_nuevo    imprime el pixel resultante leido del buffer
 *                                (se llama DESPUES de aplicar el filtro)
 * Necesita: consts.inc, macros.inc, io.s, bmp.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global trazar_grises_primer_pixel
.global trazar_primer_pixel_nuevo

/* ---- Textos del modulo ---- */
.section .data
txt_traza_salto:
    .asciz "\n"
txt_traza_titulo_grises:
    .asciz "\n--- Traza del primer píxel: escala de grises ---\n"
txt_traza_original_azul:
    .asciz "Píxel original  B = "
txt_traza_original_verde:
    .asciz "Píxel original  G = "
txt_traza_original_rojo:
    .asciz "Píxel original  R = "
txt_traza_producto_rojo:
    .asciz "306 * R = "
txt_traza_producto_verde:
    .asciz "601 * G = "
txt_traza_producto_azul:
    .asciz "117 * B = "
txt_traza_suma:
    .asciz "S = 306*R + 601*G + 117*B = "
txt_traza_redondeo:
    .asciz "S + 512 = "
txt_traza_desplazamiento:
    .asciz "(S + 512) >> 10 = "
txt_traza_saturacion:
    .asciz "Saturación a [0, 255] = "
txt_traza_nuevo_azul:
    .asciz "Píxel nuevo     B' = "
txt_traza_nuevo_verde:
    .asciz "Píxel nuevo     G' = "
txt_traza_nuevo_rojo:
    .asciz "Píxel nuevo     R' = "

.section .text

/* -------------------------------------------------------------------------
 * _direccion_primer_pixel  (rutina privada)
 * Entradas : ninguna
 * Salidas  : x0 = direccion del primer pixel (buf_imagen + offset de pixeles)
 * Modifica : x0, x1
 * ------------------------------------------------------------------------- */
_direccion_primer_pixel:
    CARGAR_DIRECCION x0, buf_imagen
    CARGAR_DIRECCION x1, var_offset_pixeles
    ldr   x1, [x1]
    add   x0, x0, x1
    ret

/* -------------------------------------------------------------------------
 * _imprimir_dato_traza  (rutina privada)
 * Imprime un texto, un numero sin signo en decimal y un salto de linea.
 * Entradas : x0 = texto (cadena con 0x00), x1 = numero
 * Salidas  : ninguna
 * Modifica : x0-x5, x8 (por las rutinas de io.s); preserva x19, x29, x30
 * ------------------------------------------------------------------------- */
_imprimir_dato_traza:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    str   x19, [sp, #-16]!                // guardar x19 (16 bytes por alineacion)
    mov   x19, x1                         // conservar el numero durante imprimir_cadena
    bl    imprimir_cadena                 // imprime el texto
    mov   x0, x19
    bl    imprimir_numero_decimal         // imprime el numero
    CARGAR_DIRECCION x0, txt_traza_salto
    bl    imprimir_cadena                 // salto de linea
    ldr   x19, [sp], #16                  // restaurar x19
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

/* -------------------------------------------------------------------------
 * trazar_grises_primer_pixel
 * Imprime el pixel original y cada paso del calculo de grises (PDF 2.4):
 * productos, suma, redondeo (+512), division (>> 10) y saturacion.
 * Entradas : ninguna (lee el primer pixel de buf_imagen)
 * Salidas  : ninguna
 * Modifica : x0-x5, x8 (temporales); preserva x19-x22, x29, x30
 * Alias    : x19 = azul_original, x20 = verde_original, x21 = rojo_original,
 *            x22 = acumulado (suma, luego resultado)
 * ------------------------------------------------------------------------- */
azul_original   .req x19
verde_original  .req x20
rojo_original   .req x21
acumulado       .req x22

trazar_grises_primer_pixel:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved a usar
    stp   x21, x22, [sp, #-16]!

    CARGAR_DIRECCION x0, txt_traza_titulo_grises
    bl    imprimir_cadena

    bl    _direccion_primer_pixel         // x0 = direccion del primer pixel
    ldrb  w19, [x0]                       // B (orden en el archivo: B, G, R)
    ldrb  w20, [x0, #1]                   // G
    ldrb  w21, [x0, #2]                   // R

    CARGAR_DIRECCION x0, txt_traza_original_azul
    mov   x1, azul_original
    bl    _imprimir_dato_traza
    CARGAR_DIRECCION x0, txt_traza_original_verde
    mov   x1, verde_original
    bl    _imprimir_dato_traza
    CARGAR_DIRECCION x0, txt_traza_original_rojo
    mov   x1, rojo_original
    bl    _imprimir_dato_traza

    mov   acumulado, #0                   // S = 0

    mov   w1, #K_GRIS_ROJO                // paso 1: productos y suma
    mul   w1, w21, w1                     // 306 * R
    add   w22, w22, w1
    CARGAR_DIRECCION x0, txt_traza_producto_rojo
    bl    _imprimir_dato_traza            // x1 = producto
    mov   w1, #K_GRIS_VERDE
    mul   w1, w20, w1                     // 601 * G
    add   w22, w22, w1
    CARGAR_DIRECCION x0, txt_traza_producto_verde
    bl    _imprimir_dato_traza
    mov   w1, #K_GRIS_AZUL
    mul   w1, w19, w1                     // 117 * B
    add   w22, w22, w1
    CARGAR_DIRECCION x0, txt_traza_producto_azul
    bl    _imprimir_dato_traza

    CARGAR_DIRECCION x0, txt_traza_suma
    mov   x1, acumulado                   // S
    bl    _imprimir_dato_traza

    add   w22, w22, #ESCALA_REDONDEO      // paso 2: redondeo (+ 512)
    CARGAR_DIRECCION x0, txt_traza_redondeo
    mov   x1, acumulado
    bl    _imprimir_dato_traza

    lsr   w22, w22, #ESCALA_DESPLAZAMIENTO // paso 3: division entre 1024
    CARGAR_DIRECCION x0, txt_traza_desplazamiento
    mov   x1, acumulado
    bl    _imprimir_dato_traza

    mov   w1, #255                        // paso 4: saturacion a un byte
    cmp   w22, w1
    csel  w22, w1, w22, hi                // si pasa de 255, queda en 255
    CARGAR_DIRECCION x0, txt_traza_saturacion
    mov   x1, acumulado
    bl    _imprimir_dato_traza

    ldp   x21, x22, [sp], #16             // restaurar en orden inverso
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq azul_original
.unreq verde_original
.unreq rojo_original
.unreq acumulado

/* -------------------------------------------------------------------------
 * trazar_primer_pixel_nuevo
 * Imprime B, G y R del primer pixel tal como quedaron en buf_imagen.
 * Entradas : ninguna
 * Salidas  : ninguna
 * Modifica : x0-x5, x8 (temporales); preserva x19, x29, x30
 * Alias    : x19 = puntero_pixel
 * ------------------------------------------------------------------------- */
puntero_pixel .req x19

trazar_primer_pixel_nuevo:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    str   x19, [sp, #-16]!                // guardar x19 (16 bytes por alineacion)

    bl    _direccion_primer_pixel
    mov   puntero_pixel, x0
    ldrb  w1, [puntero_pixel]             // B'
    CARGAR_DIRECCION x0, txt_traza_nuevo_azul
    bl    _imprimir_dato_traza
    ldrb  w1, [puntero_pixel, #1]         // G'
    CARGAR_DIRECCION x0, txt_traza_nuevo_verde
    bl    _imprimir_dato_traza
    ldrb  w1, [puntero_pixel, #2]         // R'
    CARGAR_DIRECCION x0, txt_traza_nuevo_rojo
    bl    _imprimir_dato_traza

    ldr   x19, [sp], #16                  // restaurar x19
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

.unreq puntero_pixel
