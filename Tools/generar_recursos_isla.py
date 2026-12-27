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


def arbol(x, y):
    """Arbol de juguete de 128x128: tronco y tres copas redondas."""
    for cx, cy, r in ((64, 36, 34), (38, 62, 32), (90, 62, 32)):
        d = math.hypot(x-cx, y-cy)
        if d < r:
            luz = 26 if math.hypot(x-cx+9, y-cy+10) < r*0.55 else 0
            return (*tono((66, 150, 62), -46 if d > r-3 else luz), 255)
    if y > 70 and abs(x-63.5) < 9 + max(0, y-116)*0.6:
        return (*tono((138, 90, 48), -40 if x > 68 else 0), 255)
    return (0, 0, 0, 0)


def tobogan(x, y):
    """Flechas blancas sobre amarillo, que apuntan hacia abajo."""
    franja = (y - abs(x-31.5)*0.6) % 32
    return tono(BLANCO if franja < 9 else DORADO, -30 if x in (0, 63) else 0)


def planta(x, y, petalo):
    """Mata de 48x48: tres flores del color dado, u hongo si no hay color."""
    if petalo is None:
        d = math.hypot((x-23.5)*0.8, y-30)
        if y < 31 and d < 15:
            punto = any(math.hypot(x-a, y-b) < 3
                        for a, b in ((16, 25), (25, 20), (32, 26)))
            return (*(BLANCO if punto else tono(ROJO, -40 if d > 13 else 0)), 255)
        if 31 <= y and abs(x-23.5) < 6:
            return (*tono(CREMA, -26 if x > 25 else 0), 255)
        return (0, 0, 0, 0)
    for cx, cy in ((12, 24), (24, 15), (36, 25)):
        d = math.hypot(x-cx, y-cy)
        if d < 3:
            return (*DORADO, 255)
        if d < 5.5 + 2*math.cos(5*math.atan2(y-cy, x-cx)):
            return (*petalo, 255)
        if abs(x-cx) < 1.2 and y > cy:
            return (58, 126, 52, 255)
    if y > 38 and abs(x-23.5) < 20 - (47-y)*0.9 + 3*math.sin(x):
        return (*tono((66, 150, 62), -20 if y > 44 else 0), 255)
    return (0, 0, 0, 0)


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
        "Flats/FNAZUL.png": png(64, lambda x, y: camino(x, y, AZUL)),
        "Textures/FNARCOB.png": png_transparente(256, 256, lambda x, y: arco(
            x, y, (AZUL, CREMA, (66, 150, 62), CREMA), 22)),
        "Textures/FNARCOR.png": png_transparente(256, 256, lambda x, y: arco(
            x, y, (ROJO, DORADO, (66, 150, 62), CALIPSO, AZUL, BLANCO), 22)),
        "Sprites/FARBA0.png": png_transparente(128, 128, arbol),
        "Flats/FNCREMA.png": png(64, lambda x, y: camino(
            x, y, tono(CREMA, -44))),
        "Flats/FNTOBO.png": png(64, tobogan),
    } | {
        f"Sprites/FPLA{cuadro}0.png": png_transparente(
            48, 48, lambda x, y, color=color: planta(x, y, color))
        for cuadro, color in zip("ABCD", (ROJO, BLANCO, (232, 128, 176), None))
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
