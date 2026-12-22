/* =========================================================================
 * bmp_cabecera.s - Validacion de la cabecera BMP
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   validar_cabecera_bmp   valida firma, bits por pixel, compresion y
 *                          dimensiones (PDF 1.7 y 3.2.1)
 * Necesita: consts.inc, macros.inc, consola_imprimir.s,
 *           datos_imagen.s (buf_imagen, var_tam_archivo)
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global validar_cabecera_bmp

/* ---- Textos del modulo ---- */
.section .data
txt_error_cabecera_corta:
    .asciz "Error: el archivo es demasiado pequeño para ser un BMP.\n"
txt_error_firma:
    .asciz "Error: el archivo no es un BMP (firma distinta de BM).\n"
txt_error_bits_por_pixel:
    .asciz "Error: el BMP debe ser de 24 bits por píxel.\n"
txt_error_compresion:
    .asciz "Error: el BMP está comprimido (compresión distinta de 0).\n"
txt_error_dimension_cero:
    .asciz "Error: el ancho y el alto del BMP deben ser mayores que 0.\n"
txt_error_dimension_grande:
    .asciz "Error: las dimensiones del BMP son demasiado grandes.\n"

.section .text

/* -------------------------------------------------------------------------
 * validar_cabecera_bmp
 * Comprueba que buf_imagen contenga un BMP soportado (PDF 1.7 y 3.2.1):
 * tamano minimo, firma "BM", 24 bits por pixel, compresion 0, ancho y alto
 * distintos de 0. El alto puede ser negativo (se usa su valor absoluto).
 * Rechaza dimensiones mayores que IMG_MAX para evitar desbordes de calculo.
 * Entradas : ninguna (lee buf_imagen y var_tam_archivo)
 * Salidas  : x0 = 0 cabecera valida, 1 error (ya imprimio el mensaje)
 * Modifica : x0-x3, x8-x10 (temporales); preserva x29, x30
 * Alias    : x9 = puntero_imagen, x10 = tam_archivo, x1 = ancho,
 *            x2 = alto_absoluto, x3 = limite_dimension
 * ------------------------------------------------------------------------- */
puntero_imagen   .req x9
tam_archivo      .req x10
ancho            .req x1
ancho_w          .req w1
alto_absoluto    .req x2
limite_dimension .req x3

validar_cabecera_bmp:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    CARGAR_DIRECCION puntero_imagen, buf_imagen
    CARGAR_DIRECCION tam_archivo, var_tam_archivo
    ldr   tam_archivo, [tam_archivo]      // bytes leidos del archivo

    cmp   tam_archivo, #TAM_CABECERA_BMP
    b.lo  cabecera_error_corta            // no cabe la cabecera completa

    ldurh w0, [puntero_imagen, #OFF_SIG]  // firma (2 bytes)
    mov   w1, #FIRMA_BM
    cmp   w0, w1
    b.ne  cabecera_error_firma

    ldurh w0, [puntero_imagen, #OFF_BPP]  // bits por pixel (2 bytes)
    cmp   w0, #BPP_REQUERIDO
    b.ne  cabecera_error_bits_por_pixel

    ldur  w0, [puntero_imagen, #OFF_COMPR] // compresion (4 bytes)
    cbnz  w0, cabecera_error_compresion

    ldur  ancho_w, [puntero_imagen, #OFF_WIDTH]   // ancho sin signo
    cbz   ancho_w, cabecera_error_dimension_cero
    ldursw alto_absoluto, [puntero_imagen, #OFF_HEIGHT] // alto con signo
    cbz   alto_absoluto, cabecera_error_dimension_cero
    cmp   alto_absoluto, #0
    cneg  alto_absoluto, alto_absoluto, lt        // valor absoluto del alto

    mov   limite_dimension, #IMG_MAX      // ninguna dimension real supera el archivo
    cmp   ancho, limite_dimension
    b.hi  cabecera_error_dimension_grande
    cmp   alto_absoluto, limite_dimension
    b.hi  cabecera_error_dimension_grande

    mov   x0, #0                          // 0 = cabecera valida
    b     cabecera_fin

cabecera_error_corta:
    CARGAR_DIRECCION x0, txt_error_cabecera_corta
    b     cabecera_informar_error
cabecera_error_firma:
    CARGAR_DIRECCION x0, txt_error_firma
    b     cabecera_informar_error
cabecera_error_bits_por_pixel:
    CARGAR_DIRECCION x0, txt_error_bits_por_pixel
    b     cabecera_informar_error
cabecera_error_compresion:
    CARGAR_DIRECCION x0, txt_error_compresion
    b     cabecera_informar_error
cabecera_error_dimension_cero:
    CARGAR_DIRECCION x0, txt_error_dimension_cero
    b     cabecera_informar_error
cabecera_error_dimension_grande:
    CARGAR_DIRECCION x0, txt_error_dimension_grande
cabecera_informar_error:
    bl    imprimir_cadena                 // x0 = texto del error
    mov   x0, #1                          // 1 = error
cabecera_fin:
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

.unreq puntero_imagen
.unreq tam_archivo
.unreq ancho
.unreq ancho_w
.unreq alto_absoluto
.unreq limite_dimension
