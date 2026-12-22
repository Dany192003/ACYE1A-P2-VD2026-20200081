# ==========================================================================
# Makefile - Proyecto 2: Editor de imagenes y Esteganografia en ARM64
# Curso: Arquitectura de Computadores y Ensambladores 1 - USAC
# Proposito: ensamblar, enlazar, ejecutar y depurar el programa.
# Uso (siempre desde la raiz del proyecto):
#   make         compila todo
#   make run     compila y ejecuta con qemu-aarch64
#   make debug   compila y deja QEMU esperando a GDB en el puerto 1234
#   make clean   borra la carpeta build/
# ==========================================================================

# Usa '>' en lugar de TAB al inicio de cada comando de una regla
.RECIPEPREFIX = >

# Herramientas de la cadena cruzada ARM64 (se ejecutan en x86)
AS      = aarch64-linux-gnu-as
LD      = aarch64-linux-gnu-ld

# -g: simbolos de depuracion para GDB
# -I include: carpeta donde se busca consts.inc y macros.inc
ASFLAGS = -g -I include

# Todos los .s de src/ y de sus subcarpetas se detectan automaticamente
SRC     = $(shell find src -name '*.s')

# Cada src/<carpeta>/x.s genera su objeto build/<carpeta>/x.o
OBJ     = $(patsubst src/%.s,build/%.o,$(SRC))

# Ejecutable final (ELF ARM64)
TARGET  = build/p2

# Regla por defecto: construir el ejecutable
all: $(TARGET)

# Enlazar todos los objetos en el ejecutable (sin libc)
$(TARGET): $(OBJ)
> $(LD) -o $@ $(OBJ)

# Ensamblar un .s en su .o; crea antes la subcarpeta de destino en build/
build/%.o: src/%.s
> mkdir -p $(dir $@)
> $(AS) $(ASFLAGS) -o $@ $<

# Ejecutar el programa en modo usuario de QEMU
run: $(TARGET)
> qemu-aarch64 $(TARGET)

# Ejecutar con servidor GDB en el puerto 1234 (QEMU espera la conexion)
debug: $(TARGET)
> qemu-aarch64 -g 1234 $(TARGET)

# Eliminar archivos generados
clean:
> rm -rf build

# Reglas que no corresponden a archivos reales
.PHONY: all run debug clean
