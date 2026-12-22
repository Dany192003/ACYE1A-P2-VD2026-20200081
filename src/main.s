/* =========================================================================
 * main.s - Programa principal
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Flujo (PDF 3.2): pedir ruta -> validar ruta -> cargar imagen ->
 * validar cabecera -> calcular geometria -> menu.
 * Si algun paso falla, se vuelve a pedir la ruta (decision propia: el PDF
 * no indica que pasa tras el error).
 * Cada opcion del menu recarga buf_imagen desde el archivo original antes de
 * aplicar su operacion, para que no se acumulen en memoria.
 * Opciones 1 (sepia), 2 (grises), 3 (negativo), 4 (ocultar) y 5 (extraer)
 * implementadas. La opcion 6 termina el programa.
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global _start

.section .data
txt_main_sufijo_sepia:    .asciz "_sepia"
txt_main_sufijo_grises:   .asciz "_grises"
txt_main_sufijo_negativo: .asciz "_negativo"
txt_main_sufijo_oculto:   .asciz "_oculto"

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
    cmp   x0, #OPCION_SEPIA
    b.eq  main_aplicar_sepia
    cmp   x0, #OPCION_GRISES
    b.eq  main_aplicar_grises
    cmp   x0, #OPCION_NEGATIVO
    b.eq  main_aplicar_negativo
    cmp   x0, #OPCION_OCULTAR
    b.eq  main_ocultar_mensaje
    cmp   x0, #OPCION_EXTRAER
    b.eq  main_extraer_mensaje

    b     main_bucle_menu                 // no deberia llegar aqui

main_aplicar_sepia:
    bl    recargar_imagen_original
    bl    trazar_sepia_primer_pixel
    bl    aplicar_filtro_sepia
    bl    trazar_primer_pixel_nuevo
    CARGAR_DIRECCION x1, txt_main_sufijo_sepia
    b     main_guardar_resultado

main_aplicar_grises:
    bl    recargar_imagen_original
    bl    trazar_grises_primer_pixel
    bl    aplicar_filtro_grises
    bl    trazar_primer_pixel_nuevo
    CARGAR_DIRECCION x1, txt_main_sufijo_grises
    b     main_guardar_resultado

main_aplicar_negativo:
    bl    recargar_imagen_original
    bl    trazar_negativo_primer_pixel
    bl    aplicar_filtro_negativo
    bl    trazar_primer_pixel_nuevo
    CARGAR_DIRECCION x1, txt_main_sufijo_negativo
    b     main_guardar_resultado

main_ocultar_mensaje:
    bl    recargar_imagen_original        // PDF 3.6: no mezclar con filtros
    bl    pedir_mensaje_ocultar           // x0 = longitud
    cbz   x0, main_bucle_menu             // mensaje vacio: volver al menu
    bl    validar_capacidad_ocultar       // x0 = 1 si no cabe
    cbnz  x0, main_bucle_menu             // no cabe: volver al menu
    CARGAR_DIRECCION x0, buf_mensaje_ocultar
    bl    ocultar_mensaje_bmp
    CARGAR_DIRECCION x1, txt_main_sufijo_oculto
    b     main_guardar_resultado

main_extraer_mensaje:
    bl    recargar_imagen_original        // PDF 3.6: no mezclar con filtros
    bl    extraer_mensaje_bmp             // imprime el mensaje; no guarda archivo
    b     main_bucle_menu                 // volver al menu

main_guardar_resultado:                   // x1 = sufijo del archivo de salida
    CARGAR_DIRECCION x0, buf_ruta_entrada
    bl    construir_ruta_salida           // x0 = ruta de salida
    bl    guardar_archivo_bmp
    b     main_bucle_menu                 // volver al menu tras cada operacion

main_salir:
    mov   x8, #SYS_EXIT                   // exit(0)
    mov   x0, #0
    svc   #0
