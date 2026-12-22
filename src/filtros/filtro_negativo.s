/* =========================================================================
 * filtro_negativo.s - Filtro de negativo fotografico
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Solo aritmetica entera y operaciones de bits (PDF 3.4): sin punto flotante.
 * El negativo invierte cada canal respecto a 255 (PDF 2.3):
 *   R' = 255 - R = R XOR 0xFF
 *   G' = 255 - G = G XOR 0xFF
 *   B' = 255 - B = B XOR 0xFF
 * Rutinas publicas:
 *   aplicar_filtro_negativo   aplica el negativo a toda la imagen
 * Rutinas privadas:
 *   filtro_negativo_pixel     transforma un pixel a negativo
 * Necesita: consts.inc, macros.inc, filtro_recorrido.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global aplicar_filtro_negativo

.section .text

/* -------------------------------------------------------------------------
 * filtro_negativo_pixel
 * Invierte cada canal del pixel con XOR 0xFF (equivale a 255 - canal).
 * Entradas : x0 = direccion del pixel (byte 0 = B, byte 1 = G, byte 2 = R)
 * Salidas  : ninguna (reescribe B, G y R del pixel)
 * Modifica : w1-w3 (temporales)
 * Alias    : w1 = canal_azul, w2 = canal_verde, w3 = canal_rojo
 * ------------------------------------------------------------------------- */
canal_azul   .req w1
canal_verde  .req w2
canal_rojo   .req w3

filtro_negativo_pixel:
    ldrb  canal_azul,  [x0]               // orden en el archivo: B, G, R
    ldrb  canal_verde, [x0, #1]
    ldrb  canal_rojo,  [x0, #2]
    eor   canal_azul,  canal_azul,  #MASCARA_NEGATIVO   // B' = B XOR 0xFF
    eor   canal_verde, canal_verde, #MASCARA_NEGATIVO   // G' = G XOR 0xFF
    eor   canal_rojo,  canal_rojo,  #MASCARA_NEGATIVO   // R' = R XOR 0xFF
    strb  canal_azul,  [x0]               // B'
    strb  canal_verde, [x0, #1]           // G'
    strb  canal_rojo,  [x0, #2]           // R'
    ret

.unreq canal_azul
.unreq canal_verde
.unreq canal_rojo

/* -------------------------------------------------------------------------
 * aplicar_filtro_negativo
 * Aplica el negativo fotografico a todos los pixeles de buf_imagen.
 * Entradas : ninguna (usa buf_imagen y la geometria calculada)
 * Salidas  : ninguna
 * Modifica : igual que _aplicar_filtro_por_pixel (salto directo, sin pila propia)
 * ------------------------------------------------------------------------- */
aplicar_filtro_negativo:
    CARGAR_DIRECCION x0, filtro_negativo_pixel
    b     _aplicar_filtro_por_pixel       // el retorno lo hace la rutina de recorrido
