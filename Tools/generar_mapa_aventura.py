#!/usr/bin/env python3
"""Genera la Aventura Clasica, "La vuelta al cerro", para SRB2 2.2.

Seis claros rodean una laguna y al centro hay un cerro con la meta. El plano
se pinta por capas: cada figura tapa a las anteriores. Despues se corta en
piezas convexas y esos mismos cortes son los nodos (BSP) que usa el motor.

El marcador del mapa sigue siendo MAP01: build.sh lo cambia a MAPA0.
"""
import argparse
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Maps/MAP01.wad"
TECHO = 512

# Todo es de SRB2: pasto, baldosa cafe, agua y madera.
PASTO, BALDOSA, LAGUNA, TABLAS = "OLDGFZF2", "GFZFLR01", "LWATER1", "WOODFLR4"
BLOQUE, TRONCO = "GFZBLOCK", "WOODWLL3"

# Tags que lee Lua/main.lua. Cada etapa tiene su claro, y el camino que
# sigue se divide en tramo previo (mismo tag del claro), puerta y salida.
CLAROS = [100, 110, 120, 130, 140, 160]
SALIDAS = [101, 111, 121, 131, 150]
PUERTAS = [102, 112, 122, 132, 152]
PUENTE, FALDA, CIMA = 161, 168, 170
TERRAZA, AGUA, BORDE = 190, 191, 199
SE_PISA = {*CLAROS, *SALIDAS, *PUERTAS, PUENTE, FALDA, CIMA}

VUELTA = 1640                           # del cerro al centro de cada claro
CLARO, BOCA = 470, 336                  # medio ancho del claro, y del camino
CERRO, ORILLA, LIMITE = 600, 1100, 2350     # cerro, laguna y muro de afuera
GRADAS = 7


def polar(grados, radio):
    a = math.radians(grados)
    return radio*math.cos(a), radio*math.sin(a)


# La partida queda al sur y se avanza como las agujas del reloj.
ANGULOS = [-90 - 60*i for i in range(6)]
CENTROS = [polar(a, VUELTA) for a in ANGULOS]


def redondo(radio, lados, cx=0, cy=0):
    """Poligono regular, en sentido antihorario."""
    return [(cx+x, cy+y) for x, y in
            (polar(360*(i+0.5)/lados, radio) for i in range(lados))]


def claro(i, medio, boca):
    """Doce lados: los seis largos miran a los caminos y al puente."""
    cx, cy = CENTROS[i]
    puntos = []
    for k in range(6):
        a = ANGULOS[i] + 60*k
        nx, ny = polar(a, 1)
        for lado in (-1, 1):
            puntos.append((cx + nx*medio - ny*lado*boca/2,
                           cy + ny*medio + nx*lado*boca/2))
    return puntos


def tramo(p, q, desde, hasta, ancho):
    """Rectangulo sobre la linea p-q, entre dos distancias desde p."""
    largo = math.dist(p, q)
    ux, uy = (q[0]-p[0])/largo, (q[1]-p[1])/largo
    return [(p[0] + ux*d - uy*s*ancho/2, p[1] + uy*d + ux*s*ancho/2)
            for d, s in ((desde, -1), (hasta, -1), (hasta, 1), (desde, 1))]


def crear_figuras():
    """(puntos, piso, altura, tag, giro del piso). La ultima tapa al resto."""
    figuras = [
        (redondo(LIMITE + 64, 24), PASTO, 176, BORDE, 0),
        (redondo(LIMITE, 24), PASTO, 48, TERRAZA, 0),
        # Por dentro del camino la terraza es baja, para ver la laguna.
        ([CENTROS[-i] for i in range(6)], PASTO, 16, TERRAZA, 0),
        (redondo(ORILLA, 24), LAGUNA, -40, AGUA, 0),
        (tramo((0, 0), CENTROS[5], CERRO - 40, VUELTA, 256), TABLAS, 0, PUENTE,
         -ANGULOS[5]),
    ]
    # El cerro es una escalera redonda: cada grada se sube caminando.
    for i in range(GRADAS):
        figuras.append((redondo(CERRO - 52*i, 16), PASTO, 24*(i+1), FALDA, 0))
    figuras.append((redondo(CERRO - 52*GRADAS, 16), BALDOSA, 24*GRADAS,
                    CIMA, 0))

    for i in range(5):
        p, q = CENTROS[i], CENTROS[i+1]
        giro = ANGULOS[i] - 120
        for desde, hasta, tag in ((0, VUELTA/2 - 16, CLAROS[i]),
                                  (VUELTA/2 - 16, VUELTA/2 + 16, PUERTAS[i]),
                                  (VUELTA/2 + 16, VUELTA, SALIDAS[i])):
            figuras.append((tramo(p, q, desde, hasta, BOCA), BALDOSA, 0,
                            tag, -giro))
    for i in range(6):
        figuras.append((claro(i, CLARO, BOCA), BALDOSA, 0, CLAROS[i], 0))
        figuras.append((claro(i, CLARO - 60, BOCA - 32), PASTO, 0,
                        CLAROS[i], 0))
    return figuras


FIGURAS = crear_figuras()


def lejos(a, b, p):
    """Distancia de p a la linea a -> b; positiva si queda a la izquierda."""
    dx, dy = b[0]-a[0], b[1]-a[1]
    return (dx*(p[1]-a[1]) - dy*(p[0]-a[0])) / math.hypot(dx, dy)


def bordes(puntos):
    return zip(puntos, puntos[1:] + puntos[:1])


def cortar(puntos, a, b):
    """(izquierda, derecha) de un poligono convexo partido por a -> b."""
    izquierda, derecha = [], []
    for p, q in bordes(puntos):
        dp, dq = lejos(a, b, p), lejos(a, b, q)
        if dp >= -0.01:
            izquierda.append(p)
        if dp <= 0.01:
            derecha.append(p)
        if (dp > 0.01 and dq < -0.01) or (dp < -0.01 and dq > 0.01):
            t = dp / (dp-dq)
            medio = (p[0] + t*(q[0]-p[0]), p[1] + t*(q[1]-p[1]))
            izquierda.append(medio)
            derecha.append(medio)
    return izquierda, derecha


def area(puntos):
    return abs(sum(a[0]*b[1] - b[0]*a[1] for a, b in bordes(puntos))) / 2


def comun(puntos, figura):
    """Parte de una pieza que cae dentro de una figura."""
    for a, b in bordes(figura):
        puntos, _ = cortar(puntos, a, b)
        if len(puntos) < 3:
            return []
    return puntos


def cruza(puntos, a, b):
    lados = [lejos(a, b, p) for p in puntos]
    return min(lados) < -0.5 and max(lados) > 0.5


def crear_piezas():
    """Corta el plano y arma el BSP al mismo tiempo."""
    piezas, nodos = [], []

    def caja(puntos):
        xs, ys = zip(*puntos)
        return (math.ceil(max(ys)), math.floor(min(ys)),
                math.floor(min(xs)), math.ceil(max(xs)))

    def dividir(puntos, capas):
        partes = {c: comun(puntos, FIGURAS[c][0]) for c in capas}
        capas = [c for c in capas if area(partes[c]) > 1]
        # Debajo de una figura que tapa toda la pieza no se ve nada.
        for n in range(len(capas)-1, 0, -1):
            if area(partes[capas[n]]) > area(puntos) - 1:
                capas = capas[n:]
                break
        opciones = []
        for c in capas[1:]:
            for a, b in bordes(FIGURAS[c][0]):
                if cruza(puntos, a, b):
                    mitades = cortar(puntos, a, b)
                    cortadas = sum(cruza(partes[o], a, b) for o in capas[1:])
                    opciones.append((cortadas, round(abs(
                        area(mitades[0]) - area(mitades[1]))), a, b))
        if not opciones:
            piezas.append((puntos[::-1], capas[-1]))    # sentido horario
            return 0x80000000 | (len(piezas)-1)

        _, _, a, b = min(opciones)
        izquierda, derecha = cortar(puntos, a, b)
        hijo_d, hijo_i = dividir(derecha, capas), dividir(izquierda, capas)
        nodos.append((*(round(v*65536) for v in
                        (a[0], a[1], b[0]-a[0], b[1]-a[1])),
                      *caja(derecha), *caja(izquierda), hijo_d, hijo_i))
        return len(nodos)-1

    dividir(FIGURAS[0][0], list(range(len(FIGURAS))))
    return unir_vertices(piezas), nodos


def unir_vertices(piezas):
    """Junta los vertices casi iguales y agrega los que caen en un borde."""
    malla, C = {}, 64

    def vertice(p):
        gx, gy = math.floor(p[0]/C), math.floor(p[1]/C)
        for x in range(gx-1, gx+2):
            for y in range(gy-1, gy+2):
                for v in malla.get((x, y), ()):
                    if math.dist(p, v) < 0.6:
                        return v
        v = tuple(round(c*64)/64 for c in p)
        malla.setdefault((gx, gy), []).append(v)
        return v

    listas = []
    for puntos, capa in piezas:
        limpios = [vertice(p) for p in puntos]
        listas.append(([p for i, p in enumerate(limpios)
                        if p != limpios[i-1]], capa))

    salida = []
    for puntos, capa in listas:
        nuevos = []
        for a, b in bordes(puntos):
            x0, x1 = sorted((a[0], b[0]))
            y0, y1 = sorted((a[1], b[1]))
            largo, medio = math.dist(a, b), []
            for gx in range(math.floor(x0/C) - 1, math.floor(x1/C) + 2):
                for gy in range(math.floor(y0/C) - 1, math.floor(y1/C) + 2):
                    for p in malla.get((gx, gy), ()):
                        if (p not in (a, b) and abs(lejos(a, b, p)) < 0.6
                                and max(math.dist(a, p), math.dist(b, p))
                                < largo):
                            medio.append(p)
            nuevos += [a] + sorted(medio, key=lambda p: math.dist(a, p))
        salida.append((nuevos, capa))
    return salida


def capa_en(x, y):
    """Indice de la figura que se ve en un punto."""
    return max(i for i, f in enumerate(FIGURAS)
               if all(lejos(a, b, (x, y)) >= 0 for a, b in bordes(f[0])))


def cosas():
    """(x, y, angulo, tipo). 809 arbol, 807 con fruta, 805 arbusto,
    1434 tulipan y 300 anillo: todos de SRB2."""
    lista = []

    def poner(tipo, x, y, angulo=0):
        lista.append((round(x), round(y), angulo, tipo))

    # Se parte en el primer claro, mirando al cerro.
    poner(1, CENTROS[0][0], CENTROS[0][1] - 200, 90)

    for i, (cx, cy) in enumerate(CENTROS):
        ux, uy = polar(ANGULOS[i], 1)
        def local(tipo, afuera, lado):
            poner(tipo, cx + ux*afuera - uy*lado, cy + uy*afuera + ux*lado)
        arbol = 807 if CLAROS[i] == 140 else 809
        for lado in (-1, 1):
            for afuera, v in ((590, 130), (560, 330), (420, 560)):
                local(arbol, afuera, lado*v)
            for afuera, v in ((540, 230), (300, 620)):
                local(805, afuera, lado*v)
            for afuera, v in ((515, 50), (525, 100), (500, 290), (460, 350),
                              (390, 410)):
                if i or v > 200:            # nada tapa la camara al partir
                    local(1434, afuera, lado*v)
        # Una ronda de anillos por el borde, para que correr tenga gracia.
        for k in range(8):
            dx, dy = polar(ANGULOS[i] + 22.5 + 45*k, CLARO - 105)
            poner(300, cx + dx, cy + dy)

    for k in range(6):
        a = ANGULOS[k] - 30
        for giro, radio, tipo in ((-10, 2200, 809), (0, 2230, 809),
                                  (10, 2200, 809), (-5, 2120, 805),
                                  (5, 2120, 805), (-6, 1800, 1434),
                                  (0, 1770, 1434), (6, 1800, 1434),
                                  (-6, 1165, 1434), (0, 1140, 1434),
                                  (6, 1165, 1434)):
            poner(tipo, *polar(a + giro, radio))

    for (px, py), (qx, qy) in zip(CENTROS, CENTROS[1:]):
        for t in (0.34, 0.39, 0.44, 0.60, 0.65, 0.70):
            poner(300, px + t*(qx-px), py + t*(qy-py))
    for radio in (720, 830, 940, 1050):
        poner(300, *polar(ANGULOS[5], radio))
    return lista


def bloque(nombre, **campos):
    def valor(v):
        if isinstance(v, str):
            return f'"{v}"'
        if isinstance(v, bool):
            return "true"
        return f"{v:.9g}" if isinstance(v, float) else str(v)
    return nombre + "{" + "".join(
        f"{k}={valor(v)};" for k, v in campos.items()) + "}\n"


def crear_mapa():
    piezas, nodos = crear_piezas()
    vertices, sectores, lineas, hechas = {}, {}, [], {}
    segs, subsectores = [], []

    for puntos, capa in piezas:
        sector = sectores.setdefault(FIGURAS[capa][1:], len(sectores))
        subsectores.append(len(puntos))
        for a, b in bordes(puntos):
            v1 = vertices.setdefault(a, len(vertices))
            v2 = vertices.setdefault(b, len(vertices))
            lado = (sector, FIGURAS[capa])
            if (b, a) in hechas:
                linea = hechas[b, a]
                lineas[linea].append(lado)
                segs.append((v1, linea, 1))
            else:
                linea = hechas[a, b] = len(lineas)
                lineas.append([a, b, lado])
                segs.append((v1, linea, 0))

    texto, lados = ['namespace="srb2";\n'], 0
    for x, y, angulo, tipo in cosas():
        texto.append(bloque("thing", x=x, y=y, angle=angulo, type=tipo))
    for x, y in vertices:
        texto.append(bloque("vertex", x=x, y=y))
    for piso, alto, tag, giro in sectores:
        texto.append(bloque(
            # El borde llega hasta el cielo: detras del muro no se ve nada.
            "sector", heightfloor=alto,
            heightceiling=alto if tag == BORDE else TECHO,
            texturefloor=piso, textureceiling="F_SKY1", lightlevel=255,
            id=tag, **({"rotationfloor": float(giro % 360)} if giro else {})))

    for a, b, *caras in lineas:
        campos = dict(v1=vertices[a], v2=vertices[b], sidefront=lados)
        muro = {}
        if len(caras) == 1:
            campos["blocking"] = True
        else:
            campos |= dict(sideback=lados+1, twosided=True)
            tags = {cara[1][3] for cara in caras}
            # Lo que es adorno se mira, pero no se pisa ni se cae al agua.
            if len({tag in SE_PISA for tag in tags}) == 2:
                campos["blocking"] = True
            if caras[0][1][2] != caras[1][1][2]:
                muro["texturebottom"] = TRONCO if PUENTE in tags else BLOQUE
        lados += len(caras)
        texto.append(bloque("linedef", **campos))
        for cara in caras:
            texto.append(bloque("sidedef", sector=cara[0], **muro))

    znodes = [b"XGL3", struct.pack("<II", len(vertices), 0),
              struct.pack("<I", len(subsectores)),
              struct.pack(f"<{len(subsectores)}I", *subsectores),
              struct.pack("<I", len(segs))]
    znodes += [struct.pack("<IIIB", v, 0xFFFFFFFF, linea, lado)
               for v, linea, lado in segs]
    znodes.append(struct.pack("<I", len(nodos)))
    znodes += [struct.pack("<4i8h2I", *n) for n in nodos]

    partes = [("MAP01", b""), ("TEXTMAP", "".join(texto).encode("ascii")),
              ("ZNODES", b"".join(znodes)), ("ENDMAP", b"")]
    datos, indice = b"", b""
    for titulo, contenido in partes:
        indice += struct.pack("<II8s", 12+len(datos), len(contenido),
                              titulo.encode("ascii"))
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
            raise SystemExit("MAP01 falta o es distinto: vuelve a generarlo.")
        print(f"Aventura Clasica verificada: {len(mapa)} bytes")
    else:
        args.salida.write_bytes(mapa)
        print(f"Aventura Clasica generada: {len(mapa)} bytes")


if __name__ == "__main__":
    main()
