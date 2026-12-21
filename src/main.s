/* =========================================================================
 * main.s - Programa principal
 * Flujo: pedir ruta -> validar ruta -> cargar imagen ->
 * validar cabecera -> calcular geometria -> menu.
 * Si algun paso falla, se vuelve a pedir la ruta (decision propia: el PDF
 * no indica que pasa tras el error).
 * Las opciones 1 a 5 muestran un aviso temporal hasta implementarlas.
 * La opcion 6 termina el programa.
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global _start

.section .data
txt_main_opcion_pendiente: .asciz "Opción aún no implementada.\n"   // TEMPORAL
txt_main_salto:            .asciz "\n"                              // TEMPORAL

/* TEMPORAL: imprime el valor de una variable y un salto de linea */
.macro TEMPORAL_MOSTRAR variable
    CARGAR_DIRECCION x0, \variable
    ldr   x0, [x0]
    bl    imprimir_numero_decimal
    CARGAR_DIRECCION x0, txt_main_salto
    bl    imprimir_cadena
.endm

.section .text
_start:
main_pedir_imagen:
    bl    pedir_ruta_imagen
    CARGAR_DIRECCION x0, buf_ruta_entrada
    bl    validar_ruta_absoluta           // 0 = ruta absoluta
    cbnz  x0, main_pedir_imagen           // ruta relativa: volver a pedir
    CARGAR_DIRECCION x0, buf_ruta_entrada
    bl    cargar_archivo_bmp              // 0 = imagen cargada en buf_imagen
    cbnz  x0, main_pedir_imagen           // fallo al abrir o leer: volver a pedir
    bl    validar_cabecera_bmp            // 0 = cabecera valida
    cbnz  x0, main_pedir_imagen           // BMP no soportado: volver a pedir
    bl    calcular_geometria_bmp          // 0 = geometria calculada
    cbnz  x0, main_pedir_imagen           // offset invalido: volver a pedir

    // TEMPORAL: mostrar ancho, alto absoluto, stride y offset de pixeles
    TEMPORAL_MOSTRAR var_ancho
    TEMPORAL_MOSTRAR var_alto_absoluto
    TEMPORAL_MOSTRAR var_stride
    TEMPORAL_MOSTRAR var_offset_pixeles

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
