/* =========================================================================
 * ruta_salida.s - Ruta del archivo BMP de salida
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * El archivo original nunca se modifica: el resultado se guarda en un
 * archivo nuevo (PDF 3.2).
 * Rutinas publicas:
 *   construir_ruta_salida   arma la ruta: <ruta sin extension><sufijo>.bmp
 * Necesita: consts.inc, macros.inc
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global construir_ruta_salida

/* ---- Textos del modulo ---- */
.section .data
txt_extension_bmp:
    .asciz ".bmp"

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
