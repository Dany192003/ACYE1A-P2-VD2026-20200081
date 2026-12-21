/* =========================================================================
 * salida.s - Escritura del archivo BMP de salida
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * El archivo original nunca se modifica: el resultado se guarda en un archivo
 * nuevo con la misma cabecera que el original (PDF 3.2).
 * Rutinas publicas:
 *   construir_ruta_salida   arma la ruta de salida: <ruta sin extension><sufijo>.bmp
 *   guardar_archivo_bmp     escribe buf_imagen completo en un archivo nuevo
 * Necesita: consts.inc, macros.inc, io.s, bmp.s (buf_imagen, var_tam_archivo)
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global construir_ruta_salida
.global guardar_archivo_bmp

/* ---- Textos del modulo ---- */
.section .data
txt_extension_bmp:
    .asciz ".bmp"
txt_archivo_guardado:
    .asciz "Archivo guardado: "
txt_salto_linea:
    .asciz "\n"
txt_error_crear_salida:
    .asciz "Error: no se pudo crear el archivo de salida.\n"
txt_error_escribir_salida:
    .asciz "Error: falló la escritura del archivo de salida.\n"

/* ---- Memoria reservada ---- */
.section .bss
.balign 16
buf_ruta_salida: .skip RUTA_SALIDA_TAM   // ruta del archivo de salida

.section .text

/* -------------------------------------------------------------------------
 * _copiar_texto  (rutina privada)
 * Copia una cadena terminada en 0x00 y deja el nulo escrito en el destino.
 * Entradas : x0 = destino, x1 = origen
 * Salidas  : x0 = direccion del nulo escrito (permite encadenar copias)
 * Modifica : x0-x2 (temporales)
 * ------------------------------------------------------------------------- */
_copiar_texto:
    ldrb  w2, [x1], #1                    // w2 = caracter del origen; x1 avanza
    strb  w2, [x0]                        // escribirlo en el destino
    cbz   w2, copiar_texto_fin            // era el nulo: terminar sin avanzar
    add   x0, x0, #1
    b     _copiar_texto
copiar_texto_fin:
    ret

/* -------------------------------------------------------------------------
 * construir_ruta_salida
 * Arma en buf_ruta_salida:  <ruta de entrada sin su extension><sufijo>.bmp
 * La extension es el ultimo '.' que aparece despues de la ultima '/'.
 * Si la ruta no tiene extension, se conserva completa.
 * Entradas : x0 = ruta de entrada (cadena con 0x00), x1 = sufijo (cadena con 0x00)
 * Salidas  : x0 = direccion de buf_ruta_salida
 * Modifica : x0-x6 (temporales); preserva x29, x30
 * Alias    : x0 = puntero_origen, x1 = sufijo, x2 = puntero_lectura,
 *            x3 = posicion_punto, w4 = caracter, x6 = destino
 * ------------------------------------------------------------------------- */
puntero_origen   .req x0
sufijo           .req x1
puntero_lectura  .req x2
posicion_punto   .req x3
caracter         .req w4
destino          .req x6

construir_ruta_salida:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR (se llama a _copiar_texto)
    mov   x29, sp
    mov   puntero_lectura, puntero_origen
    mov   posicion_punto, #0              // 0 = aun no se encontro un punto

ruta_buscar_punto:
    ldrb  caracter, [puntero_lectura]
    cbz   caracter, ruta_fin_busqueda     // fin de la ruta
    cmp   caracter, #ASCII_BARRA
    b.ne  ruta_revisar_punto
    mov   posicion_punto, #0              // un punto anterior era de un directorio
ruta_revisar_punto:
    cmp   caracter, #ASCII_PUNTO
    b.ne  ruta_siguiente_caracter
    mov   posicion_punto, puntero_lectura // recordar la posicion del punto
ruta_siguiente_caracter:
    add   puntero_lectura, puntero_lectura, #1
    b     ruta_buscar_punto

ruta_fin_busqueda:
    cmp   posicion_punto, #0
    csel  posicion_punto, posicion_punto, puntero_lectura, ne  // limite: el punto o el final

    CARGAR_DIRECCION destino, buf_ruta_salida
ruta_copiar_base:
    cmp   puntero_origen, posicion_punto
    b.hs  ruta_agregar_sufijo             // se copio la ruta hasta el limite
    ldrb  caracter, [puntero_origen], #1
    strb  caracter, [destino], #1
    b     ruta_copiar_base

ruta_agregar_sufijo:
    mov   x0, destino                     // destino de la copia
    bl    _copiar_texto                   // x1 = sufijo; x0 = fin del texto copiado
    CARGAR_DIRECCION x1, txt_extension_bmp
    bl    _copiar_texto                   // agregar ".bmp" y el nulo final
    CARGAR_DIRECCION x0, buf_ruta_salida  // devolver la ruta armada
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

.unreq puntero_origen
.unreq sufijo
.unreq puntero_lectura
.unreq posicion_punto
.unreq caracter
.unreq destino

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
