#!/usr/bin/env python3
"""Texturas originales de la isla (MAPA4): caminos y arcos de los portales."""
import argparse
import math
from pathlib import Path

from generar_recursos_silabas import (
    AZUL, BLANCO, CALIPSO, CREMA, DORADO, ROJO, pixeles, png_transparente)
from generar_texturas_carreras import png, ruido, tono

ROOT = Path(__file__).resolve().parents[1]


def camino(x, y, color):
    """Baldosas de color de 32, trabadas como ladrillos."""
    fila = y // 32
    u, v = (x + 16*(fila % 2)) % 32, y % 32
    if u < 5 or v < 5:                  # juntas crema: que no parezca agua
        return tono(CREMA, ruido(x//2, y//2) % 13 - 10)
    brillo = 24 if u < 8 or v < 8 else 0
    otra = ((x + 16*(fila % 2)) // 32 + fila) % 2
    return tono(color, brillo - 18*otra)


def arco(x, y, colores, ancho):
    """Arco de madera pintada con franjas; el centro queda abierto."""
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
    franja = int((largo+600) // ancho)
    if len(colores) == 2:               # dos filas, como bandera de meta
        franja += radio > 111
    return (*tono(colores[franja % len(colores)],
                  ruido(x//3, y//3) % 13 - 6), 255)


def carpa(x, y):
    """Carpa de feria de 128x128, a franjas rojas y crema."""
    dx = x-63.5
    if y < 12:                          # banderin
        return (*DORADO, 255) if 0 <= dx < 18-abs(y-6)*3 else (0, 0, 0, 0)
    ancho = 4 + (y-12)*1.15 if y < 60 else 60 if y < 72 else 52
    if abs(dx) > ancho or y >= 72 and abs(dx) < 16 + (y-72)*0.15:
        return (0, 0, 0, 0)
    if y >= 66 and y < 72 or abs(dx) > ancho-2:
        return (*tono(DORADO, -40), 255)
    color = (ROJO, CREMA)[int((dx/ancho+1)*4.5) % 2]
    return (*tono(color, -24 if y >= 72 else 0), 255)


def texturas():
    return {
        "Flats/FNCALIP.png": png(64, lambda x, y: camino(x, y, CALIPSO)),
        "Flats/FNDORAD.png": png(64, lambda x, y: camino(x, y, DORADO)),
        "Textures/FNARCO.png": png_transparente(256, 256, lambda x, y: arco(
            x, y, (CALIPSO, BLANCO, AZUL, BLANCO, ROJO, CREMA), 22)),
        "Textures/FNARCOC.png": png_transparente(256, 256, lambda x, y: arco(
            x, y, (BLANCO, (53, 61, 58)), 12)),
        "Flats/FNROJO.png": png(64, lambda x, y: camino(x, y, ROJO)),
        "Textures/FNARCOF.png": png_transparente(256, 256, lambda x, y: arco(
            x, y, (ROJO, CREMA, DORADO, CREMA), 22)),
        "Sprites/FCRPA0.png": png_transparente(128, 128, carpa),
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
