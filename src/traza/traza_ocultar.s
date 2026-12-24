/* =========================================================================
 * traza_ocultar.s - Traza del ocultamiento de la segunda letra
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Formato pedido por el auxiliar: para la segunda letra del mensaje se
 * muestran los bytes de la matriz donde se oculta (valor original > valor
 * nuevo, en binario, en grupos de 3), mas el byte siguiente sin modificar, y
 * al final los 8 bits de la letra. El LSB de cada byte nuevo, leido en orden,
 * forma esa letra (el bit 0 de la letra va en el primer byte).
 * Los bytes se numeran como en ocultar_mensaje_bmp: solo bytes utiles de la
 * matriz, sin contar el relleno de las filas.
 * Rutinas publicas:
 *   capturar_bytes_segunda_letra      guarda los bytes originales (ANTES de ocultar)
 *   trazar_ocultar_segundo_caracter   imprime la traza (DESPUES de ocultar)
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global capturar_bytes_segunda_letra
.global trazar_ocultar_segundo_caracter

.equ TRAZA_INDICE_INICIO,     8    // indice del primer byte de la segunda letra
.equ TRAZA_BYTES_MODIFICADOS, 8    // un byte de la matriz por cada bit de la letra
.equ TRAZA_BYTES_MOSTRADOS,   9    // los 8 modificados + 1 siguiente sin modificar
.equ TRAZA_BYTES_POR_GRUPO,   3    // se separa cada 3 bytes (un pixel)

/* ---- Textos del modulo ---- */
.section .data
txt_ocultar_titulo:
    .asciz "\n--- Traza de ocultamiento: segunda letra ---\n"
txt_ocultar_tratando:
    .asciz "tratando de ocultar: \""
txt_ocultar_cierre_linea:
    .asciz "\"\n"
txt_ocultar_segunda_letra:
    .asciz "segunda letra: \""
txt_ocultar_cierre_flecha:
    .asciz "\" > "
txt_ocultar_espacio:
    .asciz " "
txt_ocultar_flecha:
    .asciz " > "
txt_ocultar_salto:
    .asciz "\n"
txt_ocultar_separador:
    .asciz "-----------------\n"
txt_ocultar_sin_segunda:
    .asciz "(el mensaje tiene un solo carácter: no hay segunda letra que mostrar)\n"
txt_ocultar_canales:
    .ascii "BGR"                        // canal segun el indice mod 3: 0=B, 1=G, 2=R

/* ---- Memoria reservada ---- */
.section .bss
.balign 16
buf_traza_originales: .skip 16         // bytes originales capturados antes de ocultar
buf_linea_traza:      .skip 16         // texto temporal (un caracter o 8 bits)

.section .text

/* -------------------------------------------------------------------------
 * _direccion_byte_matriz  (rutina privada)
 * Direccion en buf_imagen del byte util numero k de la matriz, saltando el
 * relleno de cada fila:  fila = k / (ancho*3),  columna = k mod (ancho*3),
 * direccion = buf_imagen + offset + fila*stride + columna.
 * Entradas : x0 = indice k (0 = primer byte de la matriz)
 * Salidas  : x0 = direccion del byte
 * Modifica : x0-x6 (temporales)
 * ------------------------------------------------------------------------- */
_direccion_byte_matriz:
    CARGAR_DIRECCION x1, var_ancho
    ldr   x1, [x1]
    add   x1, x1, x1, lsl #1              // x1 = bytes utiles por fila (ancho * 3)
    udiv  x2, x0, x1                      // x2 = fila
    msub  x3, x2, x1, x0                  // x3 = columna dentro de la fila
    CARGAR_DIRECCION x4, var_stride
    ldr   x4, [x4]
    mul   x2, x2, x4                      // x2 = fila * stride
    CARGAR_DIRECCION x5, buf_imagen
    CARGAR_DIRECCION x6, var_offset_pixeles
    ldr   x6, [x6]
    add   x5, x5, x6                      // inicio de la matriz de pixeles
    add   x5, x5, x2                      // inicio de la fila
    add   x0, x5, x3                      // direccion del byte
    ret

/* -------------------------------------------------------------------------
 * _imprimir_caracter  (rutina privada)
 * Entradas : w0 = caracter ASCII
 * Modifica : x0-x5, x8 (por imprimir_cadena); preserva x29, x30
 * ------------------------------------------------------------------------- */
_imprimir_caracter:
    stp   x29, x30, [sp, #-16]!
    mov   x29, sp
    CARGAR_DIRECCION x1, buf_linea_traza
    strb  w0, [x1]                        // caracter
    strb  wzr, [x1, #1]                   // terminador
    mov   x0, x1
    bl    imprimir_cadena
    ldp   x29, x30, [sp], #16
    ret

/* -------------------------------------------------------------------------
 * _imprimir_binario  (rutina privada)
 * Imprime un byte como 8 digitos binarios, bit 7 primero.
 * Entradas : w0 = byte
 * Modifica : x0-x5, x8 (temporales); preserva x29, x30
 * Alias    : w3 = bit_actual, w4 = digito
 * ------------------------------------------------------------------------- */
bit_actual .req w3
digito     .req w4

_imprimir_binario:
    stp   x29, x30, [sp, #-16]!
    mov   x29, sp
    CARGAR_DIRECCION x1, buf_linea_traza
    mov   x2, x1                          // x2 = inicio del texto
    mov   bit_actual, #7
binario_bucle:
    lsr   digito, w0, bit_actual
    and   digito, digito, #1
    add   digito, digito, #ASCII_CERO     // '0' o '1'
    strb  digito, [x1], #1
    subs  bit_actual, bit_actual, #1
    b.ge  binario_bucle                   // del bit 7 al bit 0
    strb  wzr, [x1]                       // terminador
    mov   x0, x2
    bl    imprimir_cadena
    ldp   x29, x30, [sp], #16
    ret

.unreq bit_actual
.unreq digito

/* -------------------------------------------------------------------------
 * capturar_bytes_segunda_letra
 * Guarda los 9 bytes de la matriz que se mostraran en la traza, ANTES de
 * ocultar. Si el mensaje tiene menos de 2 caracteres no hace nada.
 * Entradas : x0 = puntero al mensaje (cadena con 0x00)
 * Salidas  : ninguna
 * Modifica : x0-x6 (temporales); preserva x19, x29, x30
 * Alias    : x19 = indice (0 a 8)
 * ------------------------------------------------------------------------- */
indice_traza .req x19

capturar_bytes_segunda_letra:
    stp   x29, x30, [sp, #-16]!
    mov   x29, sp
    str   x19, [sp, #-16]!
    ldrb  w1, [x0]
    cbz   w1, capturar_fin                // mensaje vacio
    ldrb  w1, [x0, #1]
    cbz   w1, capturar_fin                // sin segunda letra
    mov   indice_traza, #0
capturar_bucle:
    cmp   indice_traza, #TRAZA_BYTES_MOSTRADOS
    b.hs  capturar_fin
    add   x0, indice_traza, #TRAZA_INDICE_INICIO
    bl    _direccion_byte_matriz
    ldrb  w1, [x0]                        // byte original de la matriz
    CARGAR_DIRECCION x2, buf_traza_originales
    strb  w1, [x2, indice_traza]
    add   indice_traza, indice_traza, #1
    b     capturar_bucle
capturar_fin:
    ldr   x19, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq indice_traza

/* -------------------------------------------------------------------------
 * trazar_ocultar_segundo_caracter
 * Imprime, para la segunda letra del mensaje, cada byte de la matriz como
 * "canal original > nuevo" y al final los 8 bits de la letra.
 * Debe llamarse DESPUES de ocultar_mensaje_bmp (lee los bytes nuevos de la
 * matriz) y despues de capturar_bytes_segunda_letra.
 * Entradas : x0 = puntero al mensaje (cadena con 0x00)
 * Salidas  : ninguna
 * Modifica : x0-x6, x8 (temporales); preserva x19-x22, x29, x30
 * Alias    : x19 = puntero_mensaje, x20 = indice_traza, w22 = segunda_letra
 * ------------------------------------------------------------------------- */
puntero_mensaje  .req x19
indice_traza     .req x20
segunda_letra    .req w22

trazar_ocultar_segundo_caracter:
    stp   x29, x30, [sp, #-16]!
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!
    stp   x21, x22, [sp, #-16]!
    mov   puntero_mensaje, x0
    ldrb  w1, [puntero_mensaje]
    cbz   w1, trazar_fin                  // mensaje vacio: nada que mostrar
    ldrb  segunda_letra, [puntero_mensaje, #1]
    cbz   segunda_letra, trazar_sin_segunda

    CARGAR_DIRECCION x0, txt_ocultar_titulo
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_ocultar_tratando
    bl    imprimir_cadena
    mov   x0, puntero_mensaje             // mensaje completo
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_ocultar_cierre_linea
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, txt_ocultar_segunda_letra
    bl    imprimir_cadena
    mov   w0, segunda_letra
    bl    _imprimir_caracter              // la letra
    CARGAR_DIRECCION x0, txt_ocultar_cierre_flecha
    bl    imprimir_cadena
    mov   w0, segunda_letra
    bl    _imprimir_binario               // sus 8 bits (bit 7 primero)
    CARGAR_DIRECCION x0, txt_ocultar_salto
    bl    imprimir_cadena

    mov   indice_traza, #0
trazar_bucle:
    cmp   indice_traza, #TRAZA_BYTES_MOSTRADOS
    b.hs  trazar_letra_final
    // letra del canal: (indice + 8) mod 3 -> B, G o R
    add   x1, indice_traza, #TRAZA_INDICE_INICIO
    mov   x2, #3
    udiv  x3, x1, x2
    msub  x3, x3, x2, x1                  // x3 = indice mod 3
    CARGAR_DIRECCION x4, txt_ocultar_canales
    ldrb  w0, [x4, x3]
    bl    _imprimir_caracter
    CARGAR_DIRECCION x0, txt_ocultar_espacio
    bl    imprimir_cadena
    CARGAR_DIRECCION x1, buf_traza_originales
    ldrb  w0, [x1, indice_traza]          // byte original
    bl    _imprimir_binario
    cmp   indice_traza, #TRAZA_BYTES_MODIFICADOS
    b.hs  trazar_fin_linea                // el noveno byte no se modifica
    CARGAR_DIRECCION x0, txt_ocultar_flecha
    bl    imprimir_cadena
    add   x0, indice_traza, #TRAZA_INDICE_INICIO
    bl    _direccion_byte_matriz
    ldrb  w0, [x0]                        // byte nuevo, leido de la matriz
    bl    _imprimir_binario
trazar_fin_linea:
    CARGAR_DIRECCION x0, txt_ocultar_salto
    bl    imprimir_cadena
    add   indice_traza, indice_traza, #1
    mov   x1, #TRAZA_BYTES_POR_GRUPO
    udiv  x2, indice_traza, x1
    msub  x2, x2, x1, indice_traza        // x2 = indice mod 3
    cbnz  x2, trazar_bucle                // grupo incompleto: seguir
    CARGAR_DIRECCION x0, txt_ocultar_separador
    bl    imprimir_cadena                 // fin de un grupo de 3 bytes
    b     trazar_bucle

trazar_letra_final:
    mov   w0, segunda_letra
    bl    _imprimir_binario               // los 8 bits que forman la letra
    CARGAR_DIRECCION x0, txt_ocultar_salto
    bl    imprimir_cadena
    b     trazar_fin

trazar_sin_segunda:
    CARGAR_DIRECCION x0, txt_ocultar_sin_segunda
    bl    imprimir_cadena

trazar_fin:
    ldp   x21, x22, [sp], #16
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq puntero_mensaje
.unreq indice_traza
.unreq segunda_letra
