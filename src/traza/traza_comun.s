/* =========================================================================
 * traza_comun.s - Rutinas compartidas de la traza
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   _direccion_primer_pixel   devuelve la direccion del primer pixel
 *   _imprimir_dato_traza      imprime texto + numero + salto de linea
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global _direccion_primer_pixel
.global _imprimir_dato_traza

/* ---- Textos compartidos ---- */
.section .data
txt_traza_salto:
    .asciz "\n"

.section .text

/* -------------------------------------------------------------------------
 * _direccion_primer_pixel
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
 * _imprimir_dato_traza
 * Imprime un texto, un numero sin signo en decimal y un salto de linea.
 * Entradas : x0 = texto (cadena con 0x00), x1 = numero
 * Salidas  : ninguna
 * Modifica : x0-x5, x8 (por las rutinas de consola); preserva x19, x29, x30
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
