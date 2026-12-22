/* =========================================================================
 * filtro_sepia.s - Filtro sepia
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Solo aritmetica entera y corrimientos (PDF 3.4): sin punto flotante ni NEON.
 * Rutinas publicas:
 *   aplicar_filtro_sepia   aplica el filtro sepia a toda la imagen
 * Rutinas privadas:
 *   filtro_sepia_pixel     transforma un pixel a sepia
 * Necesita: consts.inc, macros.inc, filtro_recorrido.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global aplicar_filtro_sepia

.section .text

/* -------------------------------------------------------------------------
 * filtro_sepia_pixel
 * Para cada canal de salida (PDF 2.3 y 2.4):
 *   canal' = min(255, (K1*R + K2*G + K3*B + 512) >> 10)
 * Los tres canales de salida dependen de los tres canales ORIGINALES, por eso
 * se calculan los tres antes de escribir cualquiera en memoria.
 * Entradas : x0 = direccion del pixel
 * Salidas  : ninguna (reescribe B, G y R del pixel)
 * Modifica : w1-w7 (temporales)
 * Alias    : w1 = canal_azul, w2 = canal_verde, w3 = canal_rojo, w4 = peso,
 *            w5 = nuevo_rojo, w6 = nuevo_verde, w7 = nuevo_azul
 * ------------------------------------------------------------------------- */
canal_azul   .req w1
canal_verde  .req w2
canal_rojo   .req w3
peso         .req w4
nuevo_rojo   .req w5
nuevo_verde  .req w6
nuevo_azul   .req w7

/* CALCULAR_CANAL_SEPIA destino, coef_rojo, coef_verde, coef_azul
 * Producto punto, redondeo (+512), division (>> 10) y saturacion a 255. */
.macro CALCULAR_CANAL_SEPIA destino, coef_rojo, coef_verde, coef_azul
    mov   peso, #\coef_rojo
    mul   \destino, canal_rojo, peso               // K1 * R
    mov   peso, #\coef_verde
    madd  \destino, canal_verde, peso, \destino    // + K2 * G
    mov   peso, #\coef_azul
    madd  \destino, canal_azul, peso, \destino     // + K3 * B
    add   \destino, \destino, #ESCALA_REDONDEO     // redondeo: + 512
    lsr   \destino, \destino, #ESCALA_DESPLAZAMIENTO // division entre 1024
    mov   peso, #255                               // limite de un byte
    cmp   \destino, peso
    csel  \destino, peso, \destino, hi             // si pasa de 255, queda en 255
.endm

filtro_sepia_pixel:
    ldrb  canal_azul,  [x0]               // orden en el archivo: B, G, R
    ldrb  canal_verde, [x0, #1]
    ldrb  canal_rojo,  [x0, #2]
    CALCULAR_CANAL_SEPIA nuevo_rojo,  K_SEPIA_R_R, K_SEPIA_R_G, K_SEPIA_R_B
    CALCULAR_CANAL_SEPIA nuevo_verde, K_SEPIA_G_R, K_SEPIA_G_G, K_SEPIA_G_B
    CALCULAR_CANAL_SEPIA nuevo_azul,  K_SEPIA_B_R, K_SEPIA_B_G, K_SEPIA_B_B
    strb  nuevo_azul,  [x0]               // B'
    strb  nuevo_verde, [x0, #1]           // G'
    strb  nuevo_rojo,  [x0, #2]           // R'
    ret

.unreq canal_azul
.unreq canal_verde
.unreq canal_rojo
.unreq peso
.unreq nuevo_rojo
.unreq nuevo_verde
.unreq nuevo_azul

/* -------------------------------------------------------------------------
 * aplicar_filtro_sepia
 * Aplica el filtro sepia a todos los pixeles de buf_imagen.
 * Entradas : ninguna (usa buf_imagen y la geometria calculada)
 * Salidas  : ninguna
 * Modifica : igual que _aplicar_filtro_por_pixel (salto directo, sin pila propia)
 * ------------------------------------------------------------------------- */
aplicar_filtro_sepia:
    CARGAR_DIRECCION x0, filtro_sepia_pixel
    b     _aplicar_filtro_por_pixel       // el retorno lo hace la rutina de recorrido
