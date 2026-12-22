/* =========================================================================
 * bmp_geometria.s - Geometria de la matriz de pixeles
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   calcular_geometria_bmp   calcula ancho, alto absoluto, stride y offset de
 *                            pixeles, y comprueba que el offset sea valido
 * Necesita: consts.inc, macros.inc, consola_imprimir.s,
 *           datos_imagen.s (buf_imagen y todas las variables var_*)
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global calcular_geometria_bmp

/* ---- Textos del modulo ---- */
.section .data
txt_error_offset_pixeles:
    .asciz "Error: el offset de píxeles no es válido o el archivo está incompleto.\n"

.section .text

/* -------------------------------------------------------------------------
 * calcular_geometria_bmp
 * Calcula y guarda ancho, alto absoluto, stride y offset de pixeles.
 *   stride = ((ancho * 3 + 3) / 4) * 4      (PDF 1.5)
 * Comprueba que el offset sea valido: no menor que la cabecera y que la
 * matriz de pixeles (stride * alto) quepa en el archivo (PDF 3.2.1).
 * Requiere que validar_cabecera_bmp haya devuelto 0.
 * Entradas : ninguna (lee buf_imagen y var_tam_archivo)
 * Salidas  : x0 = 0 exito, 1 error (ya imprimio el mensaje);
 *            guarda var_ancho, var_alto_absoluto, var_stride, var_offset_pixeles
 * Modifica : x0-x7, x9 (temporales); preserva x29, x30
 * Alias    : x9 = puntero_imagen, x1 = ancho, x2 = alto_absoluto,
 *            x3 = offset_pixeles, x4 = stride, x5 = fin_matriz,
 *            x6 = tam_archivo, x7 = direccion_variable
 * ------------------------------------------------------------------------- */
puntero_imagen     .req x9
ancho              .req x1
ancho_w            .req w1
alto_absoluto      .req x2
offset_pixeles     .req x3
offset_pixeles_w   .req w3
stride             .req x4
fin_matriz         .req x5
tam_archivo        .req x6
direccion_variable .req x7

calcular_geometria_bmp:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    CARGAR_DIRECCION puntero_imagen, buf_imagen

    ldur  ancho_w, [puntero_imagen, #OFF_WIDTH]            // ancho
    ldursw alto_absoluto, [puntero_imagen, #OFF_HEIGHT]    // alto con signo
    cmp   alto_absoluto, #0
    cneg  alto_absoluto, alto_absoluto, lt                 // alto absoluto
    ldur  offset_pixeles_w, [puntero_imagen, #OFF_PIXOFF]  // inicio de pixeles

    add   stride, ancho, ancho, lsl #1    // ancho * 3
    add   stride, stride, #3
    lsr   stride, stride, #2
    lsl   stride, stride, #2              // stride multiplo de 4

    cmp   offset_pixeles, #TAM_CABECERA_BMP
    b.lo  geometria_error_offset          // los pixeles no pueden empezar antes de la cabecera

    mul   fin_matriz, stride, alto_absoluto  // tamano de la matriz de pixeles
    add   fin_matriz, fin_matriz, offset_pixeles // fin de la matriz en el archivo
    CARGAR_DIRECCION direccion_variable, var_tam_archivo
    ldr   tam_archivo, [direccion_variable]
    cmp   fin_matriz, tam_archivo
    b.hi  geometria_error_offset          // la matriz no cabe: archivo incompleto

    CARGAR_DIRECCION direccion_variable, var_ancho
    str   ancho, [direccion_variable]
    CARGAR_DIRECCION direccion_variable, var_alto_absoluto
    str   alto_absoluto, [direccion_variable]
    CARGAR_DIRECCION direccion_variable, var_stride
    str   stride, [direccion_variable]
    CARGAR_DIRECCION direccion_variable, var_offset_pixeles
    str   offset_pixeles, [direccion_variable]
    mov   x0, #0                          // 0 = exito
    b     geometria_fin

geometria_error_offset:
    CARGAR_DIRECCION x0, txt_error_offset_pixeles
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = error
geometria_fin:
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

.unreq puntero_imagen
.unreq ancho
.unreq ancho_w
.unreq alto_absoluto
.unreq offset_pixeles
.unreq offset_pixeles_w
.unreq stride
.unreq fin_matriz
.unreq tam_archivo
.unreq direccion_variable
