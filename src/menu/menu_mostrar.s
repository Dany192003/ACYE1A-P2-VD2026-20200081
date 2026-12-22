/* =========================================================================
 * menu_mostrar.s - Impresion del menu principal
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   mostrar_menu_principal   imprime el menu de 6 opciones (PDF 3.2)
 * Necesita: consts.inc, macros.inc, consola_imprimir.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global mostrar_menu_principal

/* ---- Datos propios del modulo ---- */
.section .data
txt_menu_principal:
    .ascii "\n==== MENU PRINCIPAL ====\n"
    .ascii "1. Aplicar filtro sepia\n"
    .ascii "2. Aplicar escala de grises\n"
    .ascii "3. Aplicar negativo fotográfico\n"
    .ascii "4. Ocultar mensaje en la imagen\n"
    .ascii "5. Extraer mensaje de la imagen\n"
    .ascii "6. Salir\n"
    .ascii "========================\n"
    .asciz "Seleccione una opción: "

.section .text

/* -------------------------------------------------------------------------
 * mostrar_menu_principal
 * Imprime el menu principal con la peticion de opcion al final.
 * Entradas : ninguna
 * Salidas  : ninguna
 * Modifica : x0-x2, x8 (por imprimir_cadena); preserva x29 y x30
 * ------------------------------------------------------------------------- */
mostrar_menu_principal:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR (se llama a otra rutina)
    mov   x29, sp
    CARGAR_DIRECCION x0, txt_menu_principal
    bl    imprimir_cadena
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret
