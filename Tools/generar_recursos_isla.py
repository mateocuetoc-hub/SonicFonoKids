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


def casita(x, y, color):
    """Frente de 256x128: puerta redonda al medio y dos ventanas."""
    dx, medio = abs(x-127.5), abs(abs(x-127.5)-76)
    if y < 6 or y > 105 or dx > 119:    # vigas y zocalo
        return tono((138, 90, 48), ruido(x//4, y//2) % 13 - 6)
    radio = math.hypot(dx, y-54) if y < 54 else dx
    if y > 26 and radio < 28:
        if radio > 23:
            return DORADO
        if math.hypot(x-140, y-74) < 3:
            return DORADO
        return tono(color, -26 if x % 12 == 0 else 0)
    if medio < 25 and 28 < y < 70:
        if medio > 20 or y < 33 or y > 65:
            return color
        if medio < 1.5 or 48 < y < 51:
            return BLANCO
        return tono((126, 206, 226), 26 if (x+y) % 40 < 9 else 0)
    if medio < 29 and 70 <= y < 84:     # macetero
        if y < 76 and x % 9 < 6:
            return (ROJO, DORADO, (232, 128, 176))[x//9 % 3]
        return (66, 150, 62) if y < 76 else tono((138, 90, 48), -18)
    return tono(CREMA, -10 if y % 16 == 0 else ruido(x//3, y//3) % 7 - 3)


def costado(x, y):
    """Costado de 128x256: tablas crema y una ventana redonda."""
    d = math.hypot(x-63.5, y-84)
    if d < 22:
        if d > 17 or abs(x-63.5) < 1.5 or abs(y-84) < 1.5:
            return DORADO if d > 17 else BLANCO
        return (126, 206, 226)
    if x < 6 or x > 121 or y > 169:
        return tono((138, 90, 48), ruido(x//2, y//4) % 13 - 6)
    return tono(CREMA, -10 if y % 16 == 6 else ruido(x//3, y//3) % 7 - 3)


def azulejo(x, y):
    """Azulejos de la fuente, de 32, con una guarda dorada arriba."""
    if y < 6:
        return DORADO
    if x % 32 < 2 or (y-6) % 32 < 2:
        return tono(CREMA, -20)
    rombo = abs(x % 32 - 16.5) + abs((y-6) % 32 - 16.5) < 9
    return BLANCO if rombo else tono(CALIPSO, ruido(x//4, y//4) % 11 - 5)


def banca(x, y):
    """Banca de 96x48: respaldo rojo, asiento dorado y patas."""
    madera = (138, 90, 48)
    if 4 <= x < 92 and (4 <= y < 11 or 14 <= y < 21):
        return (*tono(ROJO, -40 if y in (10, 20) else 0), 255)
    if 1 <= x < 95 and 27 <= y < 35:
        return (*tono(DORADO, -44 if y > 32 else 0), 255)
    if 12 <= x < 18 or 78 <= x < 84:
        return (*tono(madera, -20 if y > 34 else 0), 255) if y > 3 else (0,)*4
    return (0, 0, 0, 0)


def farol(x, y):
    """Farol de 48x144 con luz calida y un pie firme."""
    dx = abs(x-23.5)
    if y < 5:
        return (*DORADO, 255) if dx < 3 else (0, 0, 0, 0)
    if y < 14:
        return (*AZUL, 255) if dx < 4 + (y-5)*1.5 else (0, 0, 0, 0)
    if y < 40:
        if dx > 14 - (y-14)*0.2:
            return (0, 0, 0, 0)
        if dx > 11 - (y-14)*0.2 or y > 37:
            return (*AZUL, 255)
        return (*(BLANCO if math.hypot(dx, y-26) < 6 else (255, 222, 122)), 255)
    if dx < 3 or dx < 7 and y in range(60, 66) or y > 130 and dx < 5 + (y-130)*0.6:
        return (*tono(AZUL, 24 if x < 23 else -14), 255)
    return (0, 0, 0, 0)


def chorro(x, y, cuadro):
    """Surtidor de 128x96: gotas que suben y caen a los lados, en 4 cuadros."""
    if abs(x-63.5) < 5 and y > 14 + 3*(cuadro % 2):
        return (*(BLANCO if (y + 6*cuadro) % 24 < 8 else (126, 206, 236)), 255)
    for lado in (-1, 1):
        for ancho, alto in ((22, 78), (40, 64), (56, 46)):
            for gota in range(6):
                t = (gota + cuadro/4) / 6
                cx = 63.5 + lado*ancho*t
                cy = 92 - 4*alto*t*(1-t) if t < 0.5 else 92 - alto + (
                    alto*(2*t-1)**2)
                d = math.hypot(x-cx, y-cy)
                if d < 4.5:
                    return (*(BLANCO if d < 2 else (126, 206, 236)), 255)
    return (0, 0, 0, 0)


def mariposa(x, y, color, cerrada):
    """Mariposa de 32x32: SRB2 no trae. Alas abiertas o casi juntas."""
    dx = abs(x-15.5) / (0.45 if cerrada else 1)
    if abs(x-15.5) < 1.5 and 8 <= y < 25:
        return (70, 40, 26, 255)
    for cx, cy, r in ((8, 11, 7.5), (6.5, 21, 5.5)):
        d = math.hypot(dx-cx, y-cy)
        if d < r:
            return (*(BLANCO if d < 2 else tono(color, -50 if d > r-1.5
                                                else 0)), 255)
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
        "Textures/FNCASAL.png": png_transparente(
            128, 256, lambda x, y: (*costado(x, y), 255)),
        "Textures/FNFUENTE.png": png_transparente(
            64, 64, lambda x, y: (*azulejo(x, y), 255)),
        "Sprites/FBCOA0.png": png_transparente(96, 48, banca),
        "Sprites/FFARA0.png": png_transparente(48, 144, farol),
    } | {
        f"Textures/FNCASA{letra}.png": png_transparente(
            256, 128, lambda x, y, color=color: (*casita(x, y, color), 255))
        for letra, color in zip("ACDR", (AZUL, CALIPSO, DORADO, ROJO))
    } | {
        f"Sprites/FFUE{letra}0.png": png_transparente(
            128, 96, lambda x, y, n=n: chorro(x, y, n))
        for n, letra in enumerate("ABCD")
    } | {
        f"Sprites/FMAR{'ABCDEF'[2*c + n]}0.png": png_transparente(
            32, 32, lambda x, y, color=color, n=n: mariposa(x, y, color, n))
        for c, color in enumerate((DORADO, (232, 128, 176), CALIPSO))
        for n in range(2)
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
        # Si el dibujo no cambio, el archivo no se toca.
        if ruta.is_file() and pixeles(ruta.read_bytes()) == pixeles(datos):
            continue
        if args.check:
            raise SystemExit("Textura ausente o distinta: " + nombre)
        ruta.write_bytes(datos)

    print("Recursos de MAPA4 "
          + ("verificados." if args.check else "generados."))


if __name__ == "__main__":
    main()
