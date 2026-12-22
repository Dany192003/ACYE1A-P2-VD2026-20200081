/* =========================================================================
 * traza_sepia.s - Traza del calculo del primer pixel (sepia)
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * El PDF (3.2, IMPORTANTE) pide imprimir cada paso del calculo, desde la
 * matriz RGB inicial hasta los valores nuevos, solo para el primer pixel.
 * Rutinas publicas:
 *   trazar_sepia_primer_pixel   imprime el calculo del filtro sepia
 *                               (se llama ANTES de aplicar el filtro)
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, traza_comun.s,
 *           datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global trazar_sepia_primer_pixel

/* ---- Textos del modulo ---- */
.section .data
txt_traza_titulo_sepia:
    .asciz "\n--- Traza del primer píxel: sepia ---\n"
txt_traza_original_azul:
    .asciz "Píxel original  B = "
txt_traza_original_verde:
    .asciz "Píxel original  G = "
txt_traza_original_rojo:
    .asciz "Píxel original  R = "

txt_traza_r_prod_r:
    .asciz "402 * R = "
txt_traza_r_prod_g:
    .asciz "787 * G = "
txt_traza_r_prod_b:
    .asciz "194 * B = "
txt_traza_r_suma:
    .asciz "R' suma = 402*R + 787*G + 194*B = "
txt_traza_r_redondeo:
    .asciz "R' + 512 = "
txt_traza_r_desplazamiento:
    .asciz "R' >> 10 = "
txt_traza_r_saturacion:
    .asciz "R' saturación = "

txt_traza_g_prod_r:
    .asciz "357 * R = "
txt_traza_g_prod_g:
    .asciz "702 * G = "
txt_traza_g_prod_b:
    .asciz "172 * B = "
txt_traza_g_suma:
    .asciz "G' suma = 357*R + 702*G + 172*B = "
txt_traza_g_redondeo:
    .asciz "G' + 512 = "
txt_traza_g_desplazamiento:
    .asciz "G' >> 10 = "
txt_traza_g_saturacion:
    .asciz "G' saturación = "

txt_traza_b_prod_r:
    .asciz "279 * R = "
txt_traza_b_prod_g:
    .asciz "547 * G = "
txt_traza_b_prod_b:
    .asciz "134 * B = "
txt_traza_b_suma:
    .asciz "B' suma = 279*R + 547*G + 134*B = "
txt_traza_b_redondeo:
    .asciz "B' + 512 = "
txt_traza_b_desplazamiento:
    .asciz "B' >> 10 = "
txt_traza_b_saturacion:
    .asciz "B' saturación = "

.section .text

/* -------------------------------------------------------------------------
 * trazar_sepia_primer_pixel
 * Imprime el pixel original y cada paso del calculo del sepia (PDF 2.3 y 2.4)
 * para los tres canales de salida: productos, suma, redondeo (+512),
 * division (>> 10) y saturacion a 255.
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

/* MACRO_TRAZA_PRODUCTO texto, canal, coeficiente
 * Imprime el producto (canal * coeficiente) y lo suma al acumulado. */
.macro TRAZA_PRODUCTO texto, canal, coeficiente
    mov   w1, #\coeficiente
    mul   w1, \canal, w1
    add   w22, w22, w1
    CARGAR_DIRECCION x0, \texto
    bl    _imprimir_dato_traza
.endm

trazar_sepia_primer_pixel:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved a usar
    stp   x21, x22, [sp, #-16]!

    CARGAR_DIRECCION x0, txt_traza_titulo_sepia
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

    // ---- Canal R' ----
    mov   acumulado, #0
    TRAZA_PRODUCTO txt_traza_r_prod_r, w21, K_SEPIA_R_R
    TRAZA_PRODUCTO txt_traza_r_prod_g, w20, K_SEPIA_R_G
    TRAZA_PRODUCTO txt_traza_r_prod_b, w19, K_SEPIA_R_B
    CARGAR_DIRECCION x0, txt_traza_r_suma
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    add   w22, w22, #ESCALA_REDONDEO
    CARGAR_DIRECCION x0, txt_traza_r_redondeo
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    lsr   w22, w22, #ESCALA_DESPLAZAMIENTO
    CARGAR_DIRECCION x0, txt_traza_r_desplazamiento
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    mov   w1, #255
    cmp   w22, w1
    csel  w22, w1, w22, hi
    CARGAR_DIRECCION x0, txt_traza_r_saturacion
    mov   x1, acumulado
    bl    _imprimir_dato_traza

    // ---- Canal G' ----
    mov   acumulado, #0
    TRAZA_PRODUCTO txt_traza_g_prod_r, w21, K_SEPIA_G_R
    TRAZA_PRODUCTO txt_traza_g_prod_g, w20, K_SEPIA_G_G
    TRAZA_PRODUCTO txt_traza_g_prod_b, w19, K_SEPIA_G_B
    CARGAR_DIRECCION x0, txt_traza_g_suma
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    add   w22, w22, #ESCALA_REDONDEO
    CARGAR_DIRECCION x0, txt_traza_g_redondeo
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    lsr   w22, w22, #ESCALA_DESPLAZAMIENTO
    CARGAR_DIRECCION x0, txt_traza_g_desplazamiento
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    mov   w1, #255
    cmp   w22, w1
    csel  w22, w1, w22, hi
    CARGAR_DIRECCION x0, txt_traza_g_saturacion
    mov   x1, acumulado
    bl    _imprimir_dato_traza

    // ---- Canal B' ----
    mov   acumulado, #0
    TRAZA_PRODUCTO txt_traza_b_prod_r, w21, K_SEPIA_B_R
    TRAZA_PRODUCTO txt_traza_b_prod_g, w20, K_SEPIA_B_G
    TRAZA_PRODUCTO txt_traza_b_prod_b, w19, K_SEPIA_B_B
    CARGAR_DIRECCION x0, txt_traza_b_suma
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    add   w22, w22, #ESCALA_REDONDEO
    CARGAR_DIRECCION x0, txt_traza_b_redondeo
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    lsr   w22, w22, #ESCALA_DESPLAZAMIENTO
    CARGAR_DIRECCION x0, txt_traza_b_desplazamiento
    mov   x1, acumulado
    bl    _imprimir_dato_traza
    mov   w1, #255
    cmp   w22, w1
    csel  w22, w1, w22, hi
    CARGAR_DIRECCION x0, txt_traza_b_saturacion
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
