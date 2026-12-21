/* =========================================================================
 * io.s - Entrada y salida de consolax
 * Rutinas publicas:
 *   imprimir_cadena          escribe una cadena terminada en 0x00 en stdout
 *   leer_linea               lee una linea de stdin, terminada en 0x00
 *   imprimir_numero_decimal  escribe un numero sin signo en decimal
 * Solo usa syscalls de Linux (sin libc).
 * Necesita: consts.inc, macros.inc
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global imprimir_cadena
.global leer_linea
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
 * leer_linea
 * Lee una linea de stdin. Reemplaza el salto de linea final por 0x00 y
 * deja el texto terminado en 0x00 (PDF 3.2.1). La longitud no cuenta el salto.
 * Entradas : x0 = puntero al buffer, x1 = capacidad del buffer (incluye el nulo)
 * Salidas  : x0 = longitud del texto (0 si no hay datos o hubo error)
 * Modifica : x0, x1, x2, x8, x9 (temporales; no usa x19-x28)
 * ------------------------------------------------------------------------- */
leer_linea:
    sub   x2, x1, #1                      // x2 = maximo a leer (deja lugar al nulo)
    mov   x1, x0                          // x1 = buffer destino de read
    mov   x9, x0                          // x9 = inicio del buffer (read pisa x0)
    mov   x0, #STDIN                      // read(fd=x0, buf=x1, n=x2)
    mov   x8, #SYS_READ
    svc   #0                              // x0 = bytes leidos o -errno
    cmp   x0, #0
    b.gt  leer_linea_con_datos
    strb  wzr, [x9]                       // sin datos o error: cadena vacia
    mov   x0, #0
    ret
leer_linea_con_datos:
    sub   x1, x0, #1                      // x1 = indice del ultimo byte leido
    ldrb  w2, [x9, x1]
    cmp   w2, #ASCII_SALTO_LINEA          // el ultimo byte es el salto?
    b.ne  leer_linea_sin_salto
    strb  wzr, [x9, x1]                   // reemplazar el salto por 0x00
    mov   x0, x1                          // longitud sin el salto
    ret
leer_linea_sin_salto:
    strb  wzr, [x9, x0]                   // sin salto: poner el nulo tras los datos
    ret                                   // x0 ya es la longitud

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
