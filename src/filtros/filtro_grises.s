/* =========================================================================
 * filtro_grises.s - Filtro de escala de grises
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Solo aritmetica entera y corrimientos (PDF 3.4): sin punto flotante ni NEON.
 * Rutinas publicas:
 *   aplicar_filtro_grises   convierte toda la imagen a escala de grises
 * Rutinas privadas:
 *   filtro_grises_pixel     transforma un pixel a gris
 * Necesita: consts.inc, macros.inc, filtro_recorrido.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global aplicar_filtro_grises

.section .text

/* -------------------------------------------------------------------------
 * filtro_grises_pixel
 * Y = (306*R + 601*G + 117*B + 512) >> 10   (PDF 2.3 y 2.4)
 * Los tres canales de salida valen Y. Como los pesos suman exactamente 1024,
 * el maximo es (1024*255 + 512) >> 10 = 255: la saturacion nunca altera el
 * resultado (PDF 2.4, paso 4) y por eso se omite.
 * Entradas : x0 = direccion del pixel
 * Salidas  : ninguna (reescribe B, G y R del pixel con Y)
 * Modifica : w1-w5 (temporales)
 * Alias    : w1 = canal_azul, w2 = canal_verde, w3 = canal_rojo,
 *            w4 = peso, w5 = acumulador
 * ------------------------------------------------------------------------- */
canal_azul   .req w1
canal_verde  .req w2
canal_rojo   .req w3
peso         .req w4
acumulador   .req w5

filtro_grises_pixel:
    ldrb  canal_azul,  [x0]               // orden en el archivo: B, G, R
    ldrb  canal_verde, [x0, #1]
    ldrb  canal_rojo,  [x0, #2]
    mov   peso, #K_GRIS_ROJO
    mul   acumulador, canal_rojo, peso            // 306 * R
    mov   peso, #K_GRIS_VERDE
    madd  acumulador, canal_verde, peso, acumulador // + 601 * G
    mov   peso, #K_GRIS_AZUL
    madd  acumulador, canal_azul, peso, acumulador  // + 117 * B
    add   acumulador, acumulador, #ESCALA_REDONDEO  // redondeo: + 512
    lsr   acumulador, acumulador, #ESCALA_DESPLAZAMIENTO // division entre 1024
    strb  acumulador, [x0]                // B' = Y
    strb  acumulador, [x0, #1]            // G' = Y
    strb  acumulador, [x0, #2]            // R' = Y
    ret

.unreq canal_azul
.unreq canal_verde
.unreq canal_rojo
.unreq peso
.unreq acumulador

/* -------------------------------------------------------------------------
 * aplicar_filtro_grises
 * Aplica la escala de grises a todos los pixeles de buf_imagen.
 * Entradas : ninguna (usa buf_imagen y la geometria calculada)
 * Salidas  : ninguna
 * Modifica : igual que _aplicar_filtro_por_pixel (salto directo, sin pila propia)
 * ------------------------------------------------------------------------- */
aplicar_filtro_grises:
    CARGAR_DIRECCION x0, filtro_grises_pixel
    b     _aplicar_filtro_por_pixel       // el retorno lo hace la rutina de recorrido
