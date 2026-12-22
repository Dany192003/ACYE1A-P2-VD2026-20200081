/* =========================================================================
 * traza_negativo.s - Traza del calculo del primer pixel (negativo)
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * El PDF (3.2, IMPORTANTE) pide imprimir cada paso del calculo, desde la
 * matriz RGB inicial hasta los valores nuevos, solo para el primer pixel.
 * Rutinas publicas:
 *   trazar_negativo_primer_pixel   imprime el calculo del negativo
 *                                  (se llama ANTES de aplicar el filtro)
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, traza_comun.s,
 *           datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global trazar_negativo_primer_pixel

/* ---- Textos del modulo ---- */
.section .data
txt_traza_titulo_negativo:
    .asciz "\n--- Traza del primer píxel: negativo fotográfico ---\n"
txt_traza_original_azul:
    .asciz "Píxel original  B = "
txt_traza_original_verde:
    .asciz "Píxel original  G = "
txt_traza_original_rojo:
    .asciz "Píxel original  R = "
txt_traza_negativo_azul:
    .asciz "255 - B = B XOR 0xFF = "
txt_traza_negativo_verde:
    .asciz "255 - G = G XOR 0xFF = "
txt_traza_negativo_rojo:
    .asciz "255 - R = R XOR 0xFF = "

.section .text

/* -------------------------------------------------------------------------
 * trazar_negativo_primer_pixel
 * Imprime el pixel original y el resultado de invertir cada canal con
 * XOR 0xFF (equivalente a 255 - canal).
 * Entradas : ninguna (lee el primer pixel de buf_imagen)
 * Salidas  : ninguna
 * Modifica : x0-x5, x8 (temporales); preserva x19-x21, x29, x30
 * Alias    : x19 = azul_original, x20 = verde_original, x21 = rojo_original
 * ------------------------------------------------------------------------- */
azul_original   .req x19
verde_original  .req x20
rojo_original   .req x21

trazar_negativo_primer_pixel:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved a usar
    str   x21, [sp, #-16]!                // (16 bytes por alineacion)

    CARGAR_DIRECCION x0, txt_traza_titulo_negativo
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

    eor   w1, w19, #MASCARA_NEGATIVO      // B' = B XOR 0xFF
    CARGAR_DIRECCION x0, txt_traza_negativo_azul
    bl    _imprimir_dato_traza

    eor   w1, w20, #MASCARA_NEGATIVO      // G' = G XOR 0xFF
    CARGAR_DIRECCION x0, txt_traza_negativo_verde
    bl    _imprimir_dato_traza

    eor   w1, w21, #MASCARA_NEGATIVO      // R' = R XOR 0xFF
    CARGAR_DIRECCION x0, txt_traza_negativo_rojo
    bl    _imprimir_dato_traza

    ldr   x21, [sp], #16                  // restaurar en orden inverso
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq azul_original
.unreq verde_original
.unreq rojo_original
