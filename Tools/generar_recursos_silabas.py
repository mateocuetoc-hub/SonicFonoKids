#!/usr/bin/env python3
"""Texturas y sonido originales de El Rio de las Silabas (MAPA3)."""
import argparse
import math
import struct
import wave
import zlib
from pathlib import Path

from generar_texturas_carreras import png, ruido, tono

ROOT = Path(__file__).resolve().parents[1]
SONIDO = ROOT / "Sounds/DSFNDRUM.wav"
ROJO, DORADO = (196, 58, 48), (236, 180, 62)
CREMA, CALIPSO = (250, 236, 204), (52, 164, 172)


def parche(x, y):
    """Parche del tambor: un octogono con anillos y una estrella."""
    dx, dy = (x+128) % 256 - 127.5, (y+128) % 256 - 127.5
    borde = max(abs(dx), abs(dy), (abs(dx)+abs(dy)) * 0.7071)
    radio = math.hypot(dx, dy)

    if borde > 116:
        return DORADO
    if borde > 106:
        return ROJO

    # Estrella de cinco puntas.
    giro = (math.atan2(dy, dx) + math.pi/2) % (2*math.pi/5)
    punta = abs(giro - math.pi/5) / (math.pi/5)
    if radio < 20 + 24*punta:
        return DORADO
    if 62 < radio < 72:
        return CALIPSO

    return tono(CREMA, ruido(x//4, y//4) % 9 - 4)


def costado(x, y):
    """Costado del tambor: rojo, con cordones en zigzag."""
    y %= 24
    if y < 4 or y > 20:
        return DORADO
    if abs((x % 32) - 16) - (y-4) in (-1, 0, 1):
        return CREMA
    return ROJO


def rio(x, y):
    """Agua con olas suaves; se repite cada 64 pixeles."""
    giro = 2*math.pi/64
    ola = (math.sin(giro*(2*x + 6*math.sin(giro*y*2)))
           + math.sin(giro*(4*y + 5*math.sin(giro*x*2))))
    color = tono((48, 138, 206), round(ola*13))
    return (176, 226, 246) if ola > 1.72 else color


def texturas():
    return {
        "Flats/FNDRUM.png": png(256, parche),
        "Flats/FNRIO.png": png(64, rio),
        "Textures/FNDRSIDE.png": png(64, costado),
    }


def pixeles(datos):
    """Contenido sin comprimir: igual en cualquier version de zlib."""
    pos, cuerpo = 8, b""
    while pos < len(datos):
        largo, tipo = struct.unpack_from(">I4s", datos, pos)
        if tipo == b"IDAT":
            cuerpo += datos[pos+8:pos+8+largo]
        pos += largo + 12
    return zlib.decompress(cuerpo)


def golpe(ruta):
    """Golpe de tambor: un tono grave que cae y se apaga."""
    tasa, fase, muestras = 22050, 0.0, []
    for i in range(int(tasa*0.38)):
        t = i / tasa
        fase += 2*math.pi*(78 + 110*math.exp(-t*28)) / tasa
        palo = (ruido(i, 7)/127.5 - 1) * math.exp(-t*160) * 0.35
        valor = math.sin(fase)*math.exp(-t*9)*0.85 + palo
        muestras.append(round(max(-1, min(1, valor))*32000))

    with wave.open(str(ruta), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(tasa)
        audio.writeframes(struct.pack(f"<{len(muestras)}h", *muestras))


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

    if not args.check:
        golpe(SONIDO)
    elif not SONIDO.is_file():
        raise SystemExit("Falta el sonido del tambor.")

    print("Recursos de MAPA3 "
          + ("verificados." if args.check else "generados."))


if __name__ == "__main__":
    main()
