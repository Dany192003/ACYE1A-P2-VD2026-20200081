/* =========================================================================
 * main.s - Programa principal
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Flujo (PDF 3.2): pedir ruta -> validar ruta -> cargar imagen ->
 * validar cabecera -> calcular geometria -> menu.
 * Si algun paso falla, se vuelve a pedir la ruta (decision propia: el PDF
 * no indica que pasa tras el error).
 * Las opciones 1 a 5 guardan por ahora una copia sin cambios (TEMPORAL)
 * hasta implementarlas (fases 5 a 9). La opcion 6 termina el programa.
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global _start

.section .data
txt_main_sufijo_prueba: .asciz "_copia"      // TEMPORAL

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

main_bucle_menu:
    bl    mostrar_menu_principal
    bl    leer_opcion_menu                // x0 = opcion 1..6, o 0 si invalida
    cmp   x0, #OPCION_SALIR
    b.eq  main_salir                      // opcion 6: terminar
    cbz   x0, main_bucle_menu             // invalida: el error ya se informo

    // TEMPORAL: guardar una copia sin cambios (opciones 1 a 5)
    CARGAR_DIRECCION x0, buf_ruta_entrada
    CARGAR_DIRECCION x1, txt_main_sufijo_prueba
    bl    construir_ruta_salida           // x0 = ruta de salida
    bl    guardar_archivo_bmp
    b     main_bucle_menu                 // volver al menu tras cada operacion

main_salir:
    mov   x8, #SYS_EXIT                   // exit(0)
    mov   x0, #0
    svc   #0
