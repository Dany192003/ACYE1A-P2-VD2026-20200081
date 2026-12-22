/* =========================================================================
 * datos_imagen.s - Memoria compartida de la imagen
 * Proyecto 2: Editor de imagenes y Esteganografia en ARM64
 * Reserva el buffer donde se carga el BMP y las variables de su geometria.
 * Es el unico lugar donde se definen; los demas modulos las usan por nombre.
 * Datos publicos:
 *   buf_ruta_entrada    ruta del BMP escrita por el usuario
 *   buf_imagen          archivo BMP completo (16 MB)
 *   var_tam_archivo     bytes realmente leidos del archivo
 *   var_ancho           ancho en pixeles
 *   var_alto_absoluto   alto en pixeles (valor absoluto)
 *   var_stride          bytes por fila, incluido el relleno
 *   var_offset_pixeles  posicion del primer pixel en el archivo
 * Necesita: consts.inc
 * ========================================================================= */

.include "consts.inc"

.global buf_ruta_entrada
.global buf_imagen
.global var_tam_archivo
.global var_ancho
.global var_alto_absoluto
.global var_stride
.global var_offset_pixeles

.section .bss
.balign 16
buf_ruta_entrada:   .skip PATH_MAX      // ruta escrita por el usuario
.balign 16
buf_imagen:         .skip IMG_MAX       // archivo BMP completo (16 MB)
.balign 8
var_tam_archivo:    .skip 8             // bytes realmente leidos del archivo
var_ancho:          .skip 8             // ancho en pixeles
var_alto_absoluto:  .skip 8             // alto en pixeles (valor absoluto)
var_stride:         .skip 8             // bytes por fila, incluido el relleno
var_offset_pixeles: .skip 8             // posicion del primer pixel en el archivo
