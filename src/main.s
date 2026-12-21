/* =========================================================================
 * main.s - Programa principal
 * Por ahora: bucle del menu. Las opciones 1 a 5 muestran un aviso
 * temporal hasta implementarlas (fases 5 a 9).
 * Flujo (PDF 3.2): mostrar menu -> leer opcion -> ejecutar -> volver al menu.
 * La opcion 6 termina el programa.
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global _start

.section .data
txt_main_opcion_pendiente: .asciz "Opción aún no implementada.\n"   // TEMPORAL

.section .text
_start:
main_bucle_menu:
    bl    mostrar_menu_principal
    bl    leer_opcion_menu                // x0 = opcion 1..6, o 0 si invalida
    cmp   x0, #OPCION_SALIR
    b.eq  main_salir                      // opcion 6: terminar
    cbz   x0, main_bucle_menu             // invalida: el error ya se informo
    CARGAR_DIRECCION x0, txt_main_opcion_pendiente   // TEMPORAL: opciones 1 a 5
    bl    imprimir_cadena
    b     main_bucle_menu                 // volver al menu tras cada operacion

main_salir:
    mov   x8, #SYS_EXIT                   // exit(0)
    mov   x0, #0
    svc   #0
