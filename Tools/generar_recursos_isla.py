#!/usr/bin/env python3
"""Texturas originales de la isla (MAPA4): camino calipso y arco del portal."""
import argparse
import math
from pathlib import Path

from generar_recursos_silabas import (
    AZUL, BLANCO, CALIPSO, CREMA, DORADO, ROJO, pixeles, png_transparente)
from generar_texturas_carreras import png, ruido, tono

ROOT = Path(__file__).resolve().parents[1]


def camino(x, y):
    """Baldosas calipso de 32, trabadas como ladrillos."""
    fila = y // 32
    u, v = (x + 16*(fila % 2)) % 32, y % 32
    if u < 5 or v < 5:                  # juntas crema: que no parezca agua
        return tono(CREMA, ruido(x//2, y//2) % 13 - 10)
    brillo = 24 if u < 8 or v < 8 else 0
    otra = ((x + 16*(fila % 2)) // 32 + fila) % 2
    return tono(CALIPSO, brillo - 18*otra)


def arco(x, y):
    """Arco de madera pintada con olas; el centro queda abierto."""
    dx, dy = x-127.5, y-140
    radio = math.hypot(dx, dy) if dy < 0 else abs(dx)
    if radio < 96 or y < 8:
        return (0, 0, 0, 0)
    if dy < 0 and radio > 127:
        return (0, 0, 0, 0)
    if radio < 99 or radio > 124:
        return (*tono(DORADO, -70), 255)
    if radio < 104 or radio > 119:
        return (*DORADO, 255)
    # Franjas de color alrededor del arco.
    largo = math.atan2(-dy, dx)*112 if dy < 0 else dy
    colores = (CALIPSO, BLANCO, AZUL, BLANCO, ROJO, CREMA)
    return (*tono(colores[int((largo+600) // 22) % 6],
                  ruido(x//3, y//3) % 13 - 6), 255)


def texturas():
    return {
        "Flats/FNCALIP.png": png(64, camino),
        "Textures/FNARCO.png": png_transparente(256, 256, arco),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    for nombre, datos in texturas().items():
        ruta = ROOT / nombre
        if not args.check:
            ruta.write_bytes(datos)
        elif not ruta.is_file() or pixeles(ruta.read_bytes()) != pixeles(datos):
            raise SystemExit("Textura ausente o distinta: " + nombre)

    print("Recursos de MAPA4 "
          + ("verificados." if args.check else "generados."))


if __name__ == "__main__":
    main()
