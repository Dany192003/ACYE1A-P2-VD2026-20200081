/* =========================================================================
 * bmp.s - Lectura y validacion del archivo BMP
 * Rutinas publicas:
 *   pedir_ruta_imagen       pide la ruta del BMP al usuario
 *   validar_ruta_absoluta   comprueba que la ruta empiece con '/' (PDF 3.2)
 *   cargar_archivo_bmp      abre el archivo y lo copia completo a buf_imagen
 *   validar_cabecera_bmp    valida firma, bits por pixel, compresion y
 *                           dimensiones (PDF 1.7 y 3.2.1)
 *   calcular_geometria_bmp  calcula ancho, alto absoluto, stride y offset de
 *                           pixeles, y comprueba que el offset sea valido
 * Datos publicos: buf_ruta_entrada, buf_imagen, var_tam_archivo,
 *                 var_ancho, var_alto_absoluto, var_stride, var_offset_pixeles
 * Necesita: consts.inc, macros.inc, io.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global pedir_ruta_imagen
.global validar_ruta_absoluta
.global cargar_archivo_bmp
.global validar_cabecera_bmp
.global calcular_geometria_bmp
.global buf_ruta_entrada
.global buf_imagen
.global var_tam_archivo
.global var_ancho
.global var_alto_absoluto
.global var_stride
.global var_offset_pixeles

/* ---- Textos del modulo ---- */
.section .data
txt_pedir_ruta:
    .asciz "Ingrese la ruta absoluta del archivo BMP: "
txt_error_ruta_no_absoluta:
    .asciz "Error: la ruta debe ser absoluta (debe iniciar con /).\n"
txt_error_abrir_archivo:
    .asciz "Error: no se pudo abrir el archivo (no existe o no hay permiso).\n"
txt_error_lectura_archivo:
    .asciz "Error: falló la lectura del archivo.\n"
txt_error_archivo_grande:
    .asciz "Error: el archivo supera el tamaño máximo de 16 MB.\n"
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
txt_error_offset_pixeles:
    .asciz "Error: el offset de píxeles no es válido o el archivo está incompleto.\n"

/* ---- Memoria reservada ---- */
.section .bss
.balign 16
buf_ruta_entrada:  .skip PATH_MAX       // ruta escrita por el usuario
.balign 16
buf_imagen:        .skip IMG_MAX        // archivo BMP completo (16 MB)
.balign 8
var_tam_archivo:   .skip 8              // bytes realmente leidos del archivo
var_ancho:         .skip 8              // ancho en pixeles
var_alto_absoluto: .skip 8              // alto en pixeles (valor absoluto)
var_stride:        .skip 8              // bytes por fila, incluido el relleno
var_offset_pixeles: .skip 8             // posicion del primer pixel en el archivo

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

/* -------------------------------------------------------------------------
 * cargar_archivo_bmp
 * Abre el archivo solo para lectura y copia todo su contenido a buf_imagen.
 * Guarda la cantidad de bytes leidos en var_tam_archivo.
 * Entradas : x0 = puntero a la ruta (cadena terminada en 0x00)
 * Salidas  : x0 = 0 exito, 1 error (ya imprimio el mensaje)
 * Modifica : x0-x3, x8 (temporales); preserva x19-x21, x29, x30
 * Alias    : x19 = descriptor_archivo, x20 = bytes_leidos,
 *            x21 = puntero_mensaje (texto de error a imprimir)
 * ------------------------------------------------------------------------- */
descriptor_archivo .req x19
bytes_leidos       .req x20
puntero_mensaje    .req x21

cargar_archivo_bmp:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved a usar
    str   x21, [sp, #-16]!                // (16 bytes para mantener sp alineado)

    // openat(AT_FDCWD, ruta, O_RDONLY, 0)
    mov   x1, x0                          // x1 = ruta
    mov   x0, #AT_FDCWD
    mov   x2, #O_RDONLY
    mov   x3, #0
    mov   x8, #SYS_OPENAT
    svc   #0                              // x0 = descriptor o -errno
    cmp   x0, #0
    b.lt  cargar_error_abrir
    mov   descriptor_archivo, x0
    mov   bytes_leidos, #0

cargar_bucle_lectura:
    // read(descriptor, buf_imagen + bytes_leidos, IMG_MAX - bytes_leidos)
    CARGAR_DIRECCION x1, buf_imagen
    add   x1, x1, bytes_leidos            // destino = inicio + lo ya leido
    mov   x2, #IMG_MAX
    sub   x2, x2, bytes_leidos            // espacio que queda en el buffer
    mov   x0, descriptor_archivo
    mov   x8, #SYS_READ
    svc   #0                              // x0 = bytes leidos, 0 = fin, <0 = error
    cmp   x0, #0
    b.lt  cargar_error_lectura
    b.eq  cargar_fin_lectura              // 0 bytes: se leyo todo el archivo
    add   bytes_leidos, bytes_leidos, x0
    mov   x3, #IMG_MAX
    cmp   bytes_leidos, x3
    b.lo  cargar_bucle_lectura            // aun hay espacio: seguir leyendo

cargar_error_archivo_grande:              // el buffer se lleno
    CARGAR_DIRECCION puntero_mensaje, txt_error_archivo_grande
    b     cargar_cerrar_y_avisar
cargar_error_lectura:
    CARGAR_DIRECCION puntero_mensaje, txt_error_lectura_archivo
cargar_cerrar_y_avisar:
    mov   x0, descriptor_archivo          // close(descriptor)
    mov   x8, #SYS_CLOSE
    svc   #0
    mov   x0, puntero_mensaje
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = error
    b     cargar_salir

cargar_fin_lectura:
    mov   x0, descriptor_archivo          // close(descriptor)
    mov   x8, #SYS_CLOSE
    svc   #0
    CARGAR_DIRECCION x1, var_tam_archivo
    str   bytes_leidos, [x1]              // guardar el tamano leido
    mov   x0, #0                          // 0 = exito
    b     cargar_salir

cargar_error_abrir:
    CARGAR_DIRECCION x0, txt_error_abrir_archivo
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = error

cargar_salir:
    ldr   x21, [sp], #16                  // restaurar en orden inverso
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq descriptor_archivo
.unreq bytes_leidos
.unreq puntero_mensaje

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
