#!/usr/bin/env python3
"""Texturas, campana y sonidos originales de El Rio de las Silabas (MAPA3)."""
import argparse
import math
import struct
import wave
import zlib
from pathlib import Path

from generar_texturas_carreras import png, ruido, tono

ROOT = Path(__file__).resolve().parents[1]
TASA = 22050
ROJO, DORADO = (196, 58, 48), (236, 180, 62)
CREMA, CALIPSO = (250, 236, 204), (52, 164, 172)
AZUL, BLANCO = (44, 84, 168), (250, 250, 244)


def parche(x, y):
    """Parche del tambor."""
    return disco(x, y, ROJO, CREMA, CALIPSO, 1)


def podio(x, y):
    """Piso del podio: azul, con una estrella mas grande."""
    return disco(x, y, BLANCO, AZUL, BLANCO, 1.45)


def disco(x, y, anillo, fondo, aro, escala):
    """Un octogono con anillos y una estrella dorada al centro."""
    dx, dy = (x+128) % 256 - 127.5, (y+128) % 256 - 127.5
    borde = max(abs(dx), abs(dy), (abs(dx)+abs(dy)) * 0.7071)
    radio = math.hypot(dx, dy)

    if borde > 116:
        return DORADO
    if borde > 106:
        return anillo

    # Estrella de cinco puntas.
    giro = (math.atan2(dy, dx) + math.pi/2) % (2*math.pi/5)
    punta = abs(giro - math.pi/5) / (math.pi/5)
    if radio < (20 + 24*punta) * escala:
        return DORADO
    if 72 < radio + 10/escala < 82:
        return aro

    return tono(fondo, ruido(x//4, y//4) % 9 - 4)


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


def tablas(x, y):
    """Tablas del puente, atravesadas, con clavos en los extremos."""
    fila, v = y//16, y % 16
    if v == 0:
        return (92, 58, 34)
    if v in (7, 8) and x % 64 in (5, 6, 57, 58):
        return (74, 70, 72)
    veta = ruido(x//6, y) % 15 - 7 + ruido(3, fila) % 23 - 11
    return tono((176, 122, 72), veta + (14 if v < 3 else 0))


def campana(x, y):
    """Campana dorada colgada de un marco de madera, de 96x128."""
    def forma(x, y):
        dx = abs(x-47.5)
        if 34 <= y < 94:
            ancho = 11 + 20*((y-34)/60)**2.2
            if dx < ancho:
                luz = 22 if -ancho*0.6 < x-47.5 < -ancho*0.25 else 0
                return tono(DORADO, luz - (14 if x-47.5 > ancho*0.5 else 0))
        if 92 <= y < 100 and dx < 34:
            return tono(DORADO, -26)
        if math.hypot(x-47.5, y-104) < 8:
            return (150, 98, 40)
        if dx < 3 and 24 <= y < 36:
            return (150, 98, 40)
        if 14 <= y < 26 and dx < 47 or 36 <= dx < 46 and y >= 14:
            return tono((158, 104, 60), ruido(x//2, y//6) % 21 - 10)
        return None

    color = forma(x, y)
    if color is None:
        return (0, 0, 0, 0)
    vecinos = ((x-2, y), (x+2, y), (x, y-2), (x, y+2))
    if any(forma(*v) is None for v in vecinos):
        return (70, 40, 26, 255)
    return (*color, 255)


def png_transparente(ancho, alto, pixel):
    """Como png(), pero rectangular y con transparencia."""
    def trozo(tipo, datos):
        return (struct.pack(">I", len(datos)) + tipo + datos
                + struct.pack(">I", zlib.crc32(tipo+datos)))

    filas = b"".join(
        b"\0" + bytes(c for x in range(ancho) for c in pixel(x, y))
        for y in range(alto))

    return (b"\x89PNG\r\n\x1a\n"
            + trozo(b"IHDR", struct.pack(">IIBBBBB", ancho, alto, 8, 6, 0, 0, 0))
            + trozo(b"IDAT", zlib.compress(filas, 9))
            + trozo(b"IEND", b""))


def texturas():
    return {
        "Flats/FNDRUM.png": png(256, parche),
        "Flats/FNPODIO.png": png(256, podio),
        "Flats/FNRIO.png": png(64, rio),
        "Flats/FNPLANK.png": png(64, tablas),
        "Textures/FNDRSIDE.png": png(64, costado),
        "Sprites/FCAMA0.png": png_transparente(96, 128, campana),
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


def golpe():
    """Golpe de tambor: un tono grave que cae y se apaga."""
    fase, muestras = 0.0, []
    for i in range(int(TASA*0.38)):
        t = i / TASA
        fase += 2*math.pi*(78 + 110*math.exp(-t*28)) / TASA
        palo = (ruido(i, 7)/127.5 - 1) * math.exp(-t*160) * 0.35
        muestras.append(math.sin(fase)*math.exp(-t*9)*0.85 + palo)
    return muestras


def tanido():
    """Campanada: varios tonos agudos que se apagan a distinto ritmo."""
    tonos = ((880, 0.42, 3.2), (1760, 0.2, 5), (2637, 0.14, 7),
             (3700, 0.08, 11))
    return [
        sum(v*math.sin(2*math.pi*f*i/TASA)*math.exp(-r*i/TASA)
            for f, v, r in tonos)
        for i in range(int(TASA*1.1))
    ]


def guardar(ruta, muestras):
    valores = [round(max(-1, min(1, v))*32000) for v in muestras]
    with wave.open(str(ruta), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(TASA)
        audio.writeframes(struct.pack(f"<{len(valores)}h", *valores))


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

    for nombre, crear in (("DSFNDRUM", golpe), ("DSFNBELL", tanido)):
        ruta = ROOT / f"Sounds/{nombre}.wav"
        if not args.check:
            guardar(ruta, crear())
        elif not ruta.is_file():
            raise SystemExit("Falta el sonido " + nombre)

    print("Recursos de MAPA3 "
          + ("verificados." if args.check else "generados."))


if __name__ == "__main__":
    main()
