/* =========================================================================
 * test.s - Programa de prueba del entorno (TEMPORAL)
 * Proposito: comprobar que se puede ensamblar, enlazar y ejecutar ARM64
 * con QEMU. Imprime "OK ARM64" y termina.
 * Se elimina antes de crear main.s para no duplicar el simbolo _start.
 * ========================================================================= */

.global _start                   // punto de entrada visible para el enlazador

/* ---- Datos ---- */
.section .data
msg: .ascii "OK ARM64\n"         // texto a imprimir, 9 bytes con el salto de linea

/* ---- Codigo ---- */
.section .text
_start:
    // write(fd = 1, buf = msg, n = 9)
    mov  x8, #64                 // x8 = numero de syscall write
    mov  x0, #1                  // x0 = descriptor 1 (stdout)
    adr  x1, msg                 // x1 = direccion del texto
    mov  x2, #9                  // x2 = cantidad de bytes a escribir
    svc  #0                      // llamar al kernel

    // exit(0)
    mov  x8, #93                 // x8 = numero de syscall exit
    mov  x0, #0                  // x0 = codigo de salida 0 (sin error)
    svc  #0                      // llamar al kernel
