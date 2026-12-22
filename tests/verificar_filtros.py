#!/usr/bin/env python3
# Uso: python3 tests/verificar_filtros.py <grises|sepia|negativo> entrada.bmp salida.bmp
# Comprueba: cabecera y relleno intactos, salida igual al calculo entero
# (factor 1024) y diferencia maxima entre el calculo entero y el de punto flotante.
import sys

MATRIZ_ENTERA = {
    "grises": [(306, 601, 117)] * 3,
    "sepia": [(402, 787, 194), (357, 702, 172), (279, 547, 134)],
}
MATRIZ_FLOTANTE = {
    "grises": [(0.299, 0.587, 0.114)] * 3,
    "sepia": [(0.393, 0.769, 0.189), (0.349, 0.686, 0.168), (0.272, 0.534, 0.131)],
}


def calculo_entero(filtro, r, g, b):
    if filtro == "negativo":
        return (255 - r, 255 - g, 255 - b)
    return tuple(min(255, (k1 * r + k2 * g + k3 * b + 512) >> 10)
                 for k1, k2, k3 in MATRIZ_ENTERA[filtro])


def calculo_flotante(filtro, r, g, b):
    if filtro == "negativo":
        return (255 - r, 255 - g, 255 - b)
    return tuple(min(255, int(k1 * r + k2 * g + k3 * b + 0.5))
                 for k1, k2, k3 in MATRIZ_FLOTANTE[filtro])


filtro, ruta_entrada, ruta_salida = sys.argv[1:4]
entrada = open(ruta_entrada, "rb").read()
salida = open(ruta_salida, "rb").read()
offset = int.from_bytes(entrada[10:14], "little")
ancho = int.from_bytes(entrada[18:22], "little")
alto = abs(int.from_bytes(entrada[22:26], "little", signed=True))
stride = ((ancho * 3 + 3) // 4) * 4
fin_matriz = offset + stride * alto

correcto = len(entrada) == len(salida)
correcto &= entrada[:offset] == salida[:offset]           # cabecera intacta
correcto &= entrada[fin_matriz:] == salida[fin_matriz:]   # resto del archivo intacto
diferencia_maxima = 0
for fila in range(alto):
    inicio = offset + fila * stride
    for columna in range(ancho):
        p = inicio + columna * 3
        b, g, r = entrada[p], entrada[p + 1], entrada[p + 2]
        re, ge, be = calculo_entero(filtro, r, g, b)
        rf, gf, bf = calculo_flotante(filtro, r, g, b)
        correcto &= salida[p:p + 3] == bytes([be, ge, re])
        diferencia_maxima = max(diferencia_maxima, abs(re - rf), abs(ge - gf), abs(be - bf))
    fin_fila = inicio + ancho * 3
    correcto &= entrada[fin_fila:inicio + stride] == salida[fin_fila:inicio + stride]  # relleno

print("Salida igual al calculo entero:", "SI" if correcto else "NO")
print("Diferencia maxima entero vs flotante:", diferencia_maxima)
