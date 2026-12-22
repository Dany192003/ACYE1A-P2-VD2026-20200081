/* =========================================================================
 * menu_opcion.s - Lectura y validacion de la opcion del menu
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   leer_opcion_menu   lee y valida la opcion elegida (1 a 6)
 * Necesita: consts.inc, macros.inc, consola_leer.s, consola_imprimir.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global leer_opcion_menu

/* ---- Datos propios del modulo ---- */
.section .data
txt_error_opcion_invalida:
    .asciz "Error: opción inválida. Ingrese un número del 1 al 6.\n"

.section .bss
buf_opcion: .skip OPCION_BUF_TAM         // texto escrito por el usuario

.section .text

/* -------------------------------------------------------------------------
 * leer_opcion_menu
 * Lee una linea y comprueba que sea un unico digito entre 1 y 6.
 * Si no lo es, informa el error.
 * Entradas : ninguna
 * Salidas  : x0 = numero de opcion (1 a 6), o 0 si la entrada es invalida
 * Modifica : x0-x2, x8, x9 (por leer_linea e imprimir_cadena); preserva x29 y x30
 * ------------------------------------------------------------------------- */
leer_opcion_menu:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR (se llama a otras rutinas)
    mov   x29, sp
    CARGAR_DIRECCION x0, buf_opcion
    mov   x1, #OPCION_BUF_TAM
    bl    leer_linea                      // x0 = longitud del texto escrito
    cmp   x0, #1
    b.ne  opcion_invalida                 // debe ser exactamente un caracter
    CARGAR_DIRECCION x1, buf_opcion
    ldrb  w0, [x1]                        // w0 = caracter escrito
    sub   w0, w0, #ASCII_CERO             // caracter -> valor numerico
    sub   w1, w0, #1                      // w1 = valor - 1
    cmp   w1, #(OPCION_SALIR - 1)         // valor - 1 <= 5 ? (sin signo)
    b.hi  opcion_invalida                 // fuera de 1..6
    b     opcion_fin                      // valida: w0 ya tiene la opcion
opcion_invalida:
    CARGAR_DIRECCION x0, txt_error_opcion_invalida
    bl    imprimir_cadena
    mov   x0, #0                          // 0 = opcion invalida
opcion_fin:
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret
