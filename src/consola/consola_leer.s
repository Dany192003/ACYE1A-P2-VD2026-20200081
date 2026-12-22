/* =========================================================================
 * consola_leer.s - Entrada por consola
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Rutinas publicas:
 *   leer_linea   lee una linea de stdin, terminada en 0x00
 * Solo usa syscalls de Linux (sin libc).
 * Necesita: consts.inc
 * ========================================================================= */

.include "consts.inc"

.global leer_linea

.section .text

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
