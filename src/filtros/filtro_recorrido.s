/* =========================================================================
 * filtro_recorrido.s - Recorrido de pixeles saltando el relleno
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   _aplicar_filtro_por_pixel   recorre la matriz de pixeles saltando el
 *                               relleno y llama a una rutina de pixel por
 *                               cada pixel
 * Contrato de una rutina de pixel:
 *   Entrada : x0 = direccion del pixel (byte 0 = B, byte 1 = G, byte 2 = R)
 *   Efecto  : reescribe los 3 bytes del pixel
 *   Modifica: x1-x7 (no debe tocar x19-x28)
 * Necesita: consts.inc, macros.inc, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global _aplicar_filtro_por_pixel

.section .text

/* -------------------------------------------------------------------------
 * _aplicar_filtro_por_pixel
 * Recorre fila por fila los pixeles de buf_imagen. Cada fila empieza en
 * offset + fila * stride, por lo que los bytes de relleno nunca se tocan.
 * Entradas : x0 = direccion de la rutina de pixel a ejecutar
 * Salidas  : ninguna
 * Modifica : x0-x7 (temporales); preserva x19-x24, x29, x30
 * Alias    : x19 = rutina_pixel, x20 = puntero_fila, x21 = filas_restantes,
 *            x22 = columnas_restantes, x23 = puntero_pixel, x24 = stride_bytes
 * ------------------------------------------------------------------------- */
rutina_pixel         .req x19
puntero_fila         .req x20
filas_restantes      .req x21
columnas_restantes   .req x22
puntero_pixel        .req x23
stride_bytes         .req x24

_aplicar_filtro_por_pixel:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved a usar
    stp   x21, x22, [sp, #-16]!
    stp   x23, x24, [sp, #-16]!

    mov   rutina_pixel, x0
    CARGAR_DIRECCION x1, buf_imagen
    CARGAR_DIRECCION x2, var_offset_pixeles
    ldr   x2, [x2]
    add   puntero_fila, x1, x2            // primera fila = inicio + offset de pixeles
    CARGAR_DIRECCION x1, var_alto_absoluto
    ldr   filas_restantes, [x1]
    CARGAR_DIRECCION x1, var_stride
    ldr   stride_bytes, [x1]

filtro_bucle_filas:
    cbz   filas_restantes, filtro_fin     // ya se procesaron todas las filas
    CARGAR_DIRECCION x1, var_ancho
    ldr   columnas_restantes, [x1]        // pixeles por fila
    mov   puntero_pixel, puntero_fila     // primer pixel de la fila

filtro_bucle_columnas:
    mov   x0, puntero_pixel               // argumento: direccion del pixel
    blr   rutina_pixel                    // transformar el pixel
    add   puntero_pixel, puntero_pixel, #BYTES_POR_PIXEL
    subs  columnas_restantes, columnas_restantes, #1
    b.ne  filtro_bucle_columnas           // quedan pixeles en la fila

    add   puntero_fila, puntero_fila, stride_bytes   // saltar al inicio de la siguiente fila
    sub   filas_restantes, filas_restantes, #1
    b     filtro_bucle_filas

filtro_fin:
    ldp   x23, x24, [sp], #16             // restaurar en orden inverso
    ldp   x21, x22, [sp], #16
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq rutina_pixel
.unreq puntero_fila
.unreq filas_restantes
.unreq columnas_restantes
.unreq puntero_pixel
.unreq stride_bytes
