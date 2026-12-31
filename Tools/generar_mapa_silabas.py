#!/usr/bin/env python3
"""Genera MAPA3, El Rio de las Silabas, para SRB2 2.2.

Cada sector es un poligono convexo y es su propio subsector. A diferencia
de MAPA2, acepta lados diagonales: por eso el tambor puede ser octogonal.
"""
import argparse
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Maps/MAPA3.wad"
TECHO = 256                             # muros bajos: se ve mas cielo

# Un bosque con pocos colores: verde, madera y blanco. Todo es de SRB2.
# El azul queda solo para el rio, que asi se nota mas.
PASTO, TIERRA, CORRIENTE = "GFZFLR02", "DIRT", "LWATER1"
# Tambor y podio: cuero blanco y costado de tronco.
PARCHE, MADERA = "ACZFLR20", "JNGWD8"
# Muros: troncos con hojas, y cascadas a los lados del rio.
TRONCOS, CASCADA = "JNGWL08", "LFALL1"

# Tags que lee Lua/main.lua.
ORILLA, TAMBOR, RIO, META = 401, 400, 410, 420

# Puente: seis piedras (tags 411 a 416) que parten bajo el agua.
PIEDRAS, FONDO, AGUA = 6, 96, -48
NORTE = PIEDRAS*FONDO

# Tambor: centro y medidas. El centro es multiplo de 256 para que
# el dibujo del parche, de 256x256, quede justo al medio.
CX, CY, RADIO, LADO, ALTO = 0, -512, 128, 53, 24

# Podio de la llegada: igual de grande, con centro multiplo de 256.
PODIO, PODIO_Y, FINAL = 421, 1024, 1344


def caja(x0, y0, x1, y1):
    return [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]


def octogono(cy, piso, textura, tag, alrededor, tag_suelo):
    """Un octogono en x=0 y los cuatro triangulos de sus esquinas."""
    r, l, s, n = RADIO, LADO, cy - RADIO, cy + RADIO
    return [
        ([(-r, cy-l), (-r, cy+l), (-l, n), (l, n),
          (r, cy+l), (r, cy-l), (l, s), (-l, s)], piso, textura, tag),
    ] + [
        (puntos, 0, alrededor, tag_suelo)
        for puntos in (
            [(-r, cy+l), (-r, n), (-l, n)],
            [(l, n), (r, n), (r, cy+l)],
            [(r, cy-l), (r, s), (l, s)],
            [(-l, s), (-r, s), (-r, cy-l)],
        )
    ]


def orilla_norte():
    """Un claro de tierra alrededor del podio y pasto a los lados."""
    xs = (-768, -384, -RADIO, RADIO, 384, 768)
    ys = (NORTE, 640, PODIO_Y-RADIO, PODIO_Y+RADIO, FINAL)
    celdas = []
    for x0, x1 in zip(xs, xs[1:]):
        for y0, y1 in zip(ys, ys[1:]):
            centro = x0 == -RADIO
            if centro and y0 == PODIO_Y-RADIO:
                continue                    # aqui va el podio
            if centro or x0 >= -384 and x1 <= 384 and y0 >= 640:
                textura = TIERRA
            else:
                textura = PASTO
            celdas.append((caja(x0, y0, x1, y1), 0, textura, META))
    return celdas


def crear_sectores():
    """(puntos en sentido horario, piso, textura del piso, tag)."""
    r, s, n = RADIO, CY - RADIO, CY + RADIO
    sectores = [
        # Orilla sur, alrededor del tambor.
        (caja(-768, -1280, -r, s), 0, PASTO, ORILLA),
        (caja(-r, -1280, r, s), 0, TIERRA, ORILLA),
        (caja(r, -1280, 768, s), 0, PASTO, ORILLA),
        (caja(-768, s, -r, n), 0, PASTO, ORILLA),
        (caja(r, s, 768, n), 0, PASTO, ORILLA),
        (caja(-768, n, -r, 0), 0, PASTO, ORILLA),
        (caja(-r, n, r, 0), 0, TIERRA, ORILLA),
        (caja(r, n, 768, 0), 0, PASTO, ORILLA),
        # Rio a los dos lados del puente.
        (caja(-768, 0, -r, NORTE), AGUA, CORRIENTE, RIO),
        (caja(r, 0, 768, NORTE), AGUA, CORRIENTE, RIO),
    ]
    sectores += orilla_norte()
    sectores += octogono(CY, ALTO, PARCHE, TAMBOR, PASTO, ORILLA)
    sectores += octogono(PODIO_Y, ALTO, PARCHE, PODIO, TIERRA, META)

    # Las piedras se ven como agua hasta que Lua las levanta.
    for i in range(PIEDRAS):
        sectores.append((caja(-r, i*FONDO, r, (i+1)*FONDO),
                         AGUA, CORRIENTE, RIO+1+i))

    return unir_bordes(sectores)


def cruz(a, b, p):
    """Positivo si p queda a la izquierda de la linea a -> b."""
    return (b[0]-a[0])*(p[1]-a[1]) - (b[1]-a[1])*(p[0]-a[0])


def unir_bordes(sectores):
    """Agrega los vertices vecinos que caen sobre un borde."""
    vertices = {p for puntos, *_ in sectores for p in puntos}
    salida = []
    for puntos, *resto in sectores:
        nuevos = []
        for a, b in zip(puntos, puntos[1:] + puntos[:1]):
            medio = [
                p for p in vertices - {a, b}
                if cruz(a, b, p) == 0
                and min(a[0], b[0]) <= p[0] <= max(a[0], b[0])
                and min(a[1], b[1]) <= p[1] <= max(a[1], b[1])
            ]
            nuevos += [a] + sorted(medio, key=lambda p: math.dist(a, p))
        salida.append((nuevos, *resto))
    return salida


SECTORES = crear_sectores()


def cosas():
    """Solo el inicio del jugador: x, y, angulo, tipo. Lo demas va en Lua."""
    return [(0, -1120, 90, 1, 0)]


def nombre(texto):
    return texto.encode("ascii").ljust(8, b"\0")


def empacar(formato, filas):
    return b"".join(struct.pack(formato, *fila) for fila in filas)


def limites(indices):
    puntos = [p for i in indices for p in SECTORES[i][0]]
    xs, ys = zip(*puntos)
    return max(ys), min(ys), min(xs), max(xs)


def crear_bsp():
    """Divide usando los bordes de los sectores, sin cortar ninguno."""
    nodos = []

    def dividir(indices):
        if len(indices) == 1:
            return 0x8000 | indices[0]

        opciones = []
        for i in indices:
            puntos = SECTORES[i][0]
            for a, b in zip(puntos, puntos[1:] + puntos[:1]):
                derecha, izquierda = [], []
                for j in indices:
                    lados = [cruz(a, b, p) for p in SECTORES[j][0]]
                    if max(lados) <= 0:
                        derecha.append(j)
                    elif min(lados) >= 0:
                        izquierda.append(j)
                    else:
                        break
                else:
                    if derecha and izquierda:
                        opciones.append((
                            abs(len(derecha)-len(izquierda)),
                            a, b, derecha, izquierda))

        if not opciones:
            raise ValueError("No hay un corte valido entre los sectores")

        _, a, b, derecha, izquierda = min(opciones)
        hijo_d, hijo_i = dividir(derecha), dividir(izquierda)
        nodos.append((*a, b[0]-a[0], b[1]-a[1],
                      *limites(derecha), *limites(izquierda),
                      hijo_d, hijo_i))
        return len(nodos)-1

    dividir(list(range(len(SECTORES))))
    return nodos


def crear_mapa():
    vertices, lineas, lados, segs, subsectores = [], [], [], [], []
    bordes = {}

    def vertice(p):
        if p not in vertices:
            vertices.append(p)
        return vertices.index(p)

    for sector, (puntos, piso, _, tag) in enumerate(SECTORES):
        subsectores.append((len(puntos), len(segs)))

        for a, b in zip(puntos, puntos[1:] + puntos[:1]):
            v1, v2 = vertice(a), vertice(b)
            angulo = round(math.atan2(b[1]-a[1], b[0]-a[0])
                           * 32768 / math.pi) & 0xFFFF
            # Las cascadas caen solo a los lados del rio.
            muro = [0, 0, "-", "-", CASCADA if tag == RIO else TRONCOS,
                    sector]

            if (v2, v1) in bordes:
                linea = bordes[v2, v1]
                otro = lados[lineas[linea][5]]
                tags = {tag, SECTORES[otro[5]][3]}
                muro[2:5] = otro[2:5] = [MADERA, MADERA, "-"]
                # 4: dos lados. 1: nadie cae al rio, tampoco desde el puente.
                lineas[linea][2] = 4 | (1 if RIO in tags else 0)
                lineas[linea][6] = len(lados)
                direccion = 1
            else:
                linea = bordes[v1, v2] = len(lineas)
                lineas.append([v1, v2, 1, 0, 0, len(lados), 0xFFFF])
                direccion = 0

            lados.append(muro)
            segs.append((v1, v2, angulo, linea, direccion, 0))

    partes = [
        ("MAPA3", b""),
        ("THINGS", empacar("<5h", cosas())),
        ("LINEDEFS", empacar("<7H", lineas)),
        ("SIDEDEFS", empacar("<hh8s8s8sH", [
            (x, y, nombre(u), nombre(d), nombre(m), s)
            for x, y, u, d, m, s in lados])),
        ("VERTEXES", empacar("<hh", vertices)),
        ("SEGS", empacar("<6H", segs)),
        ("SSECTORS", empacar("<2H", subsectores)),
        ("NODES", empacar("<12h2H", crear_bsp())),
        ("SECTORS", empacar("<hh8s8shhh", [
            (piso, TECHO, nombre(textura), nombre("F_SKY1"), 248, 0, tag)
            for _, piso, textura, tag in SECTORES])),
    ]

    datos, indice = b"", b""
    for titulo, contenido in partes:
        indice += struct.pack(
            "<II8s", 12+len(datos), len(contenido), nombre(titulo))
        datos += contenido

    return (struct.pack("<4sII", b"PWAD", len(partes), 12+len(datos))
            + datos + indice)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("salida", type=Path, nargs="?", default=OUTPUT)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    mapa = crear_mapa()

    if args.check:
        if not args.salida.is_file() or args.salida.read_bytes() != mapa:
            raise SystemExit("MAPA3 falta o es distinto: vuelve a generarlo.")
        print(f"MAPA3 verificado: {len(mapa)} bytes")
    else:
        args.salida.write_bytes(mapa)
        print(f"MAPA3 generado: {len(mapa)} bytes")


if __name__ == "__main__":
    main()
