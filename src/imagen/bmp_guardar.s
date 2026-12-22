/* =========================================================================
 * bmp_guardar.s - Escritura del archivo BMP de salida
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   guardar_archivo_bmp   escribe buf_imagen completo en un archivo nuevo
 * La cabecera es la misma que la del archivo original (PDF 3.2).
 * Necesita: consts.inc, macros.inc, consola_imprimir.s,
 *           datos_imagen.s (buf_imagen, var_tam_archivo)
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global guardar_archivo_bmp

/* ---- Textos del modulo ---- */
.section .data
txt_archivo_guardado:
    .asciz "Archivo guardado: "
txt_salto_linea:
    .asciz "\n"
txt_error_crear_salida:
    .asciz "Error: no se pudo crear el archivo de salida.\n"
txt_error_escribir_salida:
    .asciz "Error: falló la escritura del archivo de salida.\n"

.section .text

/* -------------------------------------------------------------------------
 * guardar_archivo_bmp
 * Crea (o sobrescribe) el archivo indicado y escribe en el los var_tam_archivo
 * bytes de buf_imagen: cabecera original mas la matriz de pixeles actual.
 * Entradas : x0 = ruta del archivo de salida (cadena con 0x00)
 * Salidas  : x0 = 0 exito, 1 error (ya imprimio el mensaje)
 * Modifica : x0-x3, x8 (temporales); preserva x19-x22, x29, x30
 * Alias    : x19 = descriptor_archivo, x20 = bytes_escritos,
 *            x21 = total_bytes, x22 = ruta_salida
 * ------------------------------------------------------------------------- */
descriptor_archivo .req x19
bytes_escritos     .req x20
total_bytes        .req x21
ruta_salida        .req x22

guardar_archivo_bmp:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved a usar
    stp   x21, x22, [sp, #-16]!

    mov   ruta_salida, x0
    CARGAR_DIRECCION x1, var_tam_archivo
    ldr   total_bytes, [x1]               // bytes a escribir
    mov   bytes_escritos, #0

    // openat(AT_FDCWD, ruta, O_WRONLY | O_CREAT | O_TRUNC, 0644)
    mov   x1, ruta_salida
    mov   x0, #AT_FDCWD
    mov   x2, #O_WCT
    mov   x3, #MODE_0644
    mov   x8, #SYS_OPENAT
    svc   #0                              // x0 = descriptor o -errno
    cmp   x0, #0
    b.lt  guardar_error_crear
    mov   descriptor_archivo, x0

guardar_bucle_escritura:
    cmp   bytes_escritos, total_bytes
    b.hs  guardar_fin_escritura           // ya se escribio todo
    // write(descriptor, buf_imagen + bytes_escritos, total - bytes_escritos)
    CARGAR_DIRECCION x1, buf_imagen
    add   x1, x1, bytes_escritos
    sub   x2, total_bytes, bytes_escritos
    mov   x0, descriptor_archivo
    mov   x8, #SYS_WRITE
    svc   #0                              // x0 = bytes escritos o -errno
    cmp   x0, #0
    b.le  guardar_error_escribir          // error o escritura sin progreso
    add   bytes_escritos, bytes_escritos, x0
    b     guardar_bucle_escritura

guardar_fin_escritura:
    mov   x0, descriptor_archivo          // close(descriptor)
    mov   x8, #SYS_CLOSE
    svc   #0
    CARGAR_DIRECCION x0, txt_archivo_guardado
    bl    imprimir_cadena
    mov   x0, ruta_salida
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_salto_linea
    bl    imprimir_cadena
    mov   x0, #0                          // 0 = exito
    b     guardar_salir

guardar_error_escribir:
    mov   x0, descriptor_archivo          // close(descriptor)
    mov   x8, #SYS_CLOSE
    svc   #0
    CARGAR_DIRECCION x0, txt_error_escribir_salida
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = error
    b     guardar_salir

guardar_error_crear:
    CARGAR_DIRECCION x0, txt_error_crear_salida
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = error

guardar_salir:
    ldp   x21, x22, [sp], #16             // restaurar en orden inverso
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq descriptor_archivo
.unreq bytes_escritos
.unreq total_bytes
.unreq ruta_salida
