/* =========================================================================
 * ruta_entrada.s - Ruta del archivo BMP de entrada
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   pedir_ruta_imagen       pide la ruta del BMP al usuario
 *   validar_ruta_absoluta   comprueba que la ruta empiece con '/' (PDF 3.2)
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, consola_leer.s,
 *           datos_imagen.s (buf_ruta_entrada)
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global pedir_ruta_imagen
.global validar_ruta_absoluta

/* ---- Textos del modulo ---- */
.section .data
txt_pedir_ruta:
    .asciz "Ingrese la ruta absoluta del archivo BMP: "
txt_error_ruta_no_absoluta:
    .asciz "Error: la ruta debe ser absoluta (debe iniciar con /).\n"

.section .text

/* -------------------------------------------------------------------------
 * pedir_ruta_imagen
 * Muestra la peticion y lee la ruta en buf_ruta_entrada (terminada en 0x00).
 * Entradas : ninguna
 * Salidas  : x0 = longitud de la ruta escrita
 * Modifica : x0-x2, x8, x9 (por imprimir_cadena y leer_linea); preserva x29, x30
 * ------------------------------------------------------------------------- */
pedir_ruta_imagen:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    CARGAR_DIRECCION x0, txt_pedir_ruta
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, buf_ruta_entrada
    mov   x1, #PATH_MAX
    bl    leer_linea                      // x0 = longitud de la ruta
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

/* -------------------------------------------------------------------------
 * validar_ruta_absoluta
 * Una ruta absoluta empieza con '/'. Una ruta relativa o vacia se rechaza.
 * Entradas : x0 = puntero a la ruta (cadena terminada en 0x00)
 * Salidas  : x0 = 0 si es absoluta, 1 si no (ya imprimio el error)
 * Modifica : x0-x2, x8 (por imprimir_cadena); preserva x29, x30
 * ------------------------------------------------------------------------- */
validar_ruta_absoluta:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    ldrb  w1, [x0]                        // w1 = primer caracter de la ruta
    cmp   w1, #ASCII_BARRA
    b.ne  ruta_no_absoluta
    mov   x0, #0                          // 0 = ruta valida
    b     ruta_validada_fin
ruta_no_absoluta:
    CARGAR_DIRECCION x0, txt_error_ruta_no_absoluta
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = ruta rechazada
ruta_validada_fin:
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret
