/* =========================================================================
 * esteganografia_ocultar.s - Ocultar mensaje en el LSB de la imagen
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * PDF 3.2: 1 caracter ASCII = 8 bits = 8 bytes de imagen (1 bit por byte).
 * PDF 3.3: validar espacio disponible antes de ocultar; modificar solo el
 *          LSB de cada byte para mantener la apariencia visual.
 * PDF 3.5: terminador 0x00 al final del mensaje.
 * PDF 3.6: no mezclar con filtros -> se recarga el original antes.
 * Rutinas publicas:
 *   pedir_mensaje_ocultar      pide el mensaje al usuario con leer_linea
 *   validar_capacidad_ocultar  comprueba que (len+1)*8 quepa en la imagen
 *   ocultar_mensaje_bmp        oculta el mensaje en el LSB de la matriz
 * Necesita: consts.inc, macros.inc, consola_imprimir.s, consola_leer.s,
 *           datos_imagen.s
 * ========================================================================= */

.include "consts.inc"
.include "macros.inc"

.global pedir_mensaje_ocultar
.global validar_capacidad_ocultar
.global ocultar_mensaje_bmp
.global buf_mensaje_ocultar

/* ---- Textos del modulo ---- */
.section .data
txt_pedir_mensaje:
    .asciz "Ingrese el mensaje a ocultar (máx. 99 caracteres): "
txt_error_mensaje_vacio:
    .asciz "Error: el mensaje no puede estar vacío.\n"
txt_error_capacidad:
    .asciz "Error: el mensaje no cabe en la imagen (capacidad insuficiente).\n"
txt_ocultar_ok:
    .asciz "Mensaje oculto en la imagen.\n"

/* ---- Memoria reservada ---- */
.section .bss
.balign 16
buf_mensaje_ocultar: .skip MSG_MAX     // mensaje escrito por el usuario

.section .text

/* -------------------------------------------------------------------------
 * pedir_mensaje_ocultar
 * Pide el mensaje al usuario con leer_linea (PDF 3.2.1: entrada por consola).
 * Entradas : ninguna
 * Salidas  : x0 = longitud del mensaje (0 si vacio o error)
 * Modifica : x0-x2, x8, x9 (por imprimir_cadena y leer_linea); preserva x29, x30
 * ------------------------------------------------------------------------- */
pedir_mensaje_ocultar:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    CARGAR_DIRECCION x0, txt_pedir_mensaje
    bl    imprimir_cadena
    CARGAR_DIRECCION x0, buf_mensaje_ocultar
    mov   x1, #MSG_MAX
    bl    leer_linea                      // x0 = longitud del mensaje
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

/* -------------------------------------------------------------------------
 * validar_capacidad_ocultar
 * PDF 3.3: antes de ocultar, verificar que el mensaje quepa en la imagen.
 * PDF 3.2: cada caracter ocupa 8 bytes de imagen (1 bit por byte).
 * Necesita (len + 1) * 8 bytes (el +1 es el terminador 0x00 del PDF 3.5).
 * Bytes disponibles = ancho * 3 * alto (sin contar el padding, que no se usa).
 * Entradas : x0 = longitud del mensaje (sin contar el terminador)
 * Salidas  : x0 = 0 si hay capacidad, 1 si no (ya imprimio el error)
 * Modifica : x0-x5, x8 (temporales); preserva x29, x30
 * Alias    : x1 = bytes_necesarios, x2 = bytes_disponibles,
 *            x3 = ancho, x4 = alto, x5 = temporal para CARGAR_DIRECCION
 * ------------------------------------------------------------------------- */
bytes_necesarios  .req x1
bytes_disponibles .req x2
ancho_val         .req x3
alto_val          .req x4
temp_dir          .req x5

validar_capacidad_ocultar:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp

    // Primero: bytes_disponibles = ancho * 3 * alto
    // (usar temp_dir para no pisar x1, que guardara bytes_necesarios)
    CARGAR_DIRECCION temp_dir, var_ancho
    ldr   ancho_val, [temp_dir]
    CARGAR_DIRECCION temp_dir, var_alto_absoluto
    ldr   alto_val, [temp_dir]
    add   bytes_disponibles, ancho_val, ancho_val, lsl #1  // ancho * 3
    mul   bytes_disponibles, bytes_disponibles, alto_val

    // Despues: bytes_necesarios = (len + 1) * 8
    add   bytes_necesarios, x0, #1        // + terminador 0x00 (PDF 3.5)
    lsl   bytes_necesarios, bytes_necesarios, #3  // * 8 (PDF 3.2)

    cmp   bytes_necesarios, bytes_disponibles
    b.hi  capacidad_insuficiente
    mov   x0, #0                          // 0 = hay capacidad
    b     capacidad_fin
capacidad_insuficiente:
    CARGAR_DIRECCION x0, txt_error_capacidad
    bl    imprimir_cadena
    mov   x0, #1                          // 1 = error
capacidad_fin:
    ldp   x29, x30, [sp], #16             // restaurar FP y LR
    ret

.unreq bytes_necesarios
.unreq bytes_disponibles
.unreq ancho_val
.unreq alto_val
.unreq temp_dir

/* -------------------------------------------------------------------------
 * ocultar_mensaje_bmp
 * Oculta el mensaje en el LSB de los bytes de la matriz de pixeles.
 * Recorre fila por fila respetando el stride (PDF 1.5: saltar el padding).
 * Para cada byte del mensaje (incluido el terminador 0x00), reparte sus 8
 * bits en 8 bytes consecutivos de la matriz (PDF 3.2 y 3.3).
 * Entradas : x0 = puntero al mensaje (cadena con 0x00)
 * Salidas  : ninguna
 * Modifica : x0-x9 (temporales); preserva x19-x26, x29, x30
 * Alias    : x19 = puntero_mensaje, x20 = puntero_fila, x21 = filas_restantes,
 *            x22 = bytes_en_fila, x23 = puntero_byte, x24 = stride_bytes,
 *            x25 = byte_actual_mensaje, x26 = contador_bits
 * ------------------------------------------------------------------------- */
puntero_mensaje   .req x19
puntero_fila      .req x20
filas_restantes   .req x21
bytes_en_fila     .req x22
puntero_byte      .req x23
stride_bytes      .req x24
byte_mensaje      .req w25             // w25: registro de 32 bits
contador_bits     .req w26             // w26: registro de 32 bits

ocultar_mensaje_bmp:
    stp   x29, x30, [sp, #-16]!           // guardar FP y LR
    mov   x29, sp
    stp   x19, x20, [sp, #-16]!           // guardar registros callee-saved
    stp   x21, x22, [sp, #-16]!
    stp   x23, x24, [sp, #-16]!
    stp   x25, x26, [sp, #-16]!

    mov   puntero_mensaje, x0
    CARGAR_DIRECCION x1, buf_imagen
    CARGAR_DIRECCION x2, var_offset_pixeles
    ldr   x2, [x2]
    add   puntero_fila, x1, x2            // primera fila = inicio + offset
    CARGAR_DIRECCION x1, var_alto_absoluto
    ldr   filas_restantes, [x1]
    CARGAR_DIRECCION x1, var_stride
    ldr   stride_bytes, [x1]
    CARGAR_DIRECCION x1, var_ancho
    ldr   bytes_en_fila, [x1]
    add   bytes_en_fila, bytes_en_fila, bytes_en_fila, lsl #1  // ancho * 3 bytes por fila

    // Leer el primer byte del mensaje
    ldrb  byte_mensaje, [puntero_mensaje], #1
    mov   contador_bits, #0

bucle_filas:
    cbz   filas_restantes, ocultar_fin     // no quedan filas
    mov   puntero_byte, puntero_fila       // primer byte de la fila
    mov   x1, bytes_en_fila                // bytes utiles de esta fila

bucle_bytes_fila:
    cbz   x1, siguiente_fila               // fin de la fila: saltar padding
    // Extraer el bit actual del byte del mensaje (contador_bits 0..7)
    lsr   w2, byte_mensaje, contador_bits
    and   w2, w2, #1                       // w2 = bit actual (0 o 1)

    // Leer el byte de la imagen, limpiar su LSB y poner el bit del mensaje
    ldrb  w3, [puntero_byte]
    and   w3, w3, #0xFE                    // limpiar LSB
    orr   w3, w3, w2                       // poner el bit del mensaje en el LSB
    strb  w3, [puntero_byte]

    add   puntero_byte, puntero_byte, #1
    sub   x1, x1, #1

    // Avanzar el contador de bits; si llega a 8, terminamos un byte del mensaje
    add   contador_bits, contador_bits, #1
    cmp   contador_bits, #8
    b.lt  bucle_bytes_fila                 // aun quedan bits de este byte

    // Terminamos de escribir un byte completo del mensaje
    mov   contador_bits, #0
    cbz   byte_mensaje, ocultar_terminador // si era 0x00, ya se escribio: terminar
    // Si no, leer el siguiente byte del mensaje y continuar
    ldrb  byte_mensaje, [puntero_mensaje], #1
    b     bucle_bytes_fila

siguiente_fila:
    add   puntero_fila, puntero_fila, stride_bytes
    sub   filas_restantes, filas_restantes, #1
    b     bucle_filas

ocultar_terminador:
    // El byte 0x00 ya se escribio completo (8 bits) en el bucle anterior.
ocultar_fin:
    CARGAR_DIRECCION x0, txt_ocultar_ok
    bl    imprimir_cadena

    ldp   x25, x26, [sp], #16              // restaurar en orden inverso
    ldp   x23, x24, [sp], #16
    ldp   x21, x22, [sp], #16
    ldp   x19, x20, [sp], #16
    ldp   x29, x30, [sp], #16
    ret

.unreq puntero_mensaje
.unreq puntero_fila
.unreq filas_restantes
.unreq bytes_en_fila
.unreq puntero_byte
.unreq stride_bytes
.unreq byte_mensaje
.unreq contador_bits
