/* =========================================================================
 * macros.inc - Macros compartidas del proyecto
 * ========================================================================= */

/* CARGAR_DIRECCION registro, simbolo
 * Carga en 'registro' la direccion de 'simbolo' (cualquier distancia).
 * Se usa adrp (pagina de 4 KB) mas add (desplazamiento dentro de la pagina). */
.macro CARGAR_DIRECCION registro, simbolo
    adrp  \registro, \simbolo                    // pagina del simbolo
    add   \registro, \registro, :lo12:\simbolo   // desplazamiento en la pagina
.endm
