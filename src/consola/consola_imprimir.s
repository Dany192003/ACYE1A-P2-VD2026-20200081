/* =========================================================================
 * consola_imprimir.s - Salida por consola
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   imprimir_cadena          escribe una cadena terminada en 0x00 en stdout
 *   imprimir_numero_decimal  escribe un numero sin signo en decimal
 * Solo usa syscalls de Linux (sin libc).
 * Necesita: consts.inc, macros.inc
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global imprimir_cadena
.global imprimir_numero_decimal

/* ---- Datos propios del modulo ---- */
.section .bss
.balign 8
buf_numero_texto: .skip NUMERO_MAX_DIGITOS   // digitos del numero a imprimir

.section .text

/* -------------------------------------------------------------------------
 * imprimir_cadena
 * Escribe en stdout una cadena terminada en 0x00 (sin imprimir el nulo).
 * Entradas : x0 = puntero a la cadena
 * Salidas  : ninguna
 * Modifica : x0, x1, x2, x8 (temporales; no usa x19-x28)
 * ------------------------------------------------------------------------- */
imprimir_cadena:
    mov   x1, x0                          // x1 = puntero que recorre la cadena
imprimir_cadena_buscar_nulo:
    ldrb  w2, [x1], #1                    // w2 = byte actual; x1 avanza
    cbnz  w2, imprimir_cadena_buscar_nulo // repetir hasta leer el nulo
    sub   x2, x1, x0                      // x2 = longitud + 1 (cuenta el nulo)
    sub   x2, x2, #1                      // x2 = longitud sin el nulo
    mov   x1, x0                          // x1 = inicio del texto
    mov   x0, #STDOUT                     // x0 = descriptor de salida
    mov   x8, #SYS_WRITE                  // write(fd=x0, buf=x1, n=x2)
    svc   #0
    ret

/* -------------------------------------------------------------------------
 * imprimir_numero_decimal
 * Escribe en stdout un entero sin signo de 64 bits en base 10.
 * Entradas : x0 = numero
 * Salidas  : ninguna
 * Modifica : x0-x5, x8 (temporales; no usa x19-x28)
 * ------------------------------------------------------------------------- */
imprimir_numero_decimal:
    CARGAR_DIRECCION x1, buf_numero_texto
    add   x1, x1, #NUMERO_MAX_DIGITOS     // x1 = fin del buffer (se llena hacia atras)
    mov   x3, x1                          // x3 = fin, para calcular la longitud
    mov   x2, #10                         // x2 = base decimal
numero_extraer_digito:
    udiv  x4, x0, x2                      // x4 = numero / 10
    msub  x5, x4, x2, x0                  // x5 = numero - x4*10 = digito
    add   w5, w5, #ASCII_CERO             // digito -> caracter ASCII
    strb  w5, [x1, #-1]!                  // retroceder y guardar el caracter
    mov   x0, x4                          // numero = cociente
    cbnz  x0, numero_extraer_digito       // repetir hasta llegar a 0 (el 0 imprime "0")
    sub   x2, x3, x1                      // x2 = cantidad de digitos
    mov   x0, #STDOUT                     // x1 ya apunta al primer digito
    mov   x8, #SYS_WRITE                  // write(fd=x0, buf=x1, n=x2)
    svc   #0
    ret
