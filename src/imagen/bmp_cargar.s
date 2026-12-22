/* =========================================================================
 * bmp_cargar.s - Carga del archivo BMP en memoria
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   cargar_archivo_bmp        abre el archivo y lo copia completo a buf_imagen
 *   recargar_imagen_original  vuelve a cargar buf_imagen desde el original
 * Necesita: consts.inc, macros.inc, consola_imprimir.s,
 *           datos_imagen.s (buf_imagen, buf_ruta_entrada, var_tam_archivo)
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global cargar_archivo_bmp
.global recargar_imagen_original

/* ---- Textos del modulo ---- */
.section .data
txt_error_abrir_archivo:
    .asciz "Error: no se pudo abrir el archivo (no existe o no hay permiso).\n"
txt_error_lectura_archivo:
    .asciz "Error: falló la lectura del archivo.\n"
txt_error_archivo_grande:
    .asciz "Error: el archivo supera el tamaño máximo de 16 MB.\n"

.section .text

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
 * recargar_imagen_original
 * Vuelve a cargar buf_imagen desde el archivo original (buf_ruta_entrada).
 * Se usa antes de cada filtro para que las operaciones no se acumulen en
 * memoria: cada opcion del menu parte siempre del BMP original.
 * Entradas : ninguna
 * Salidas  : ninguna (buf_imagen queda con el original; si falla la carga
 *            se imprime el error pero no se detiene el programa)
 * Modifica : x0-x3, x8 (por cargar_archivo_bmp); preserva x29, x30
 * ------------------------------------------------------------------------- */
recargar_imagen_original:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    CARGAR_DIRECCION x0, buf_ruta_entrada
    bl    cargar_archivo_bmp              // recarga buf_imagen y var_tam_archivo
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret