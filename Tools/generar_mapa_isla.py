#!/usr/bin/env python3
"""Genera MAPA4, la isla que une las actividades, para SRB2 2.2.

El terreno es una cuadricula de 64 unidades. Cada esquina tiene una altura
y cada cuadro un piso; los cuadros iguales y del mismo plano se juntan.
Usa el formato UDMF, donde cada sector puede guardar su propia pendiente.
"""
import argparse
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Maps/MAPA4.wad"
C = 64                                  # lado de un cuadro
X0, Y0, X1, Y1 = -5120, -4608, 5120, 4608
TECHO, MAR, HONDO = 2048, -24, 24

# Tags que leen Lua/main.lua y las pruebas.
TIERRA, PLAZA, RIO, PUENTE, CIRCUITO = 500, 510, 540, 541, 550
FERIA, BOSQUE = 520, 530
SENDA, MIRADOR, TOBOGAN, GRADA = 560, 561, 562, 563
PILAR, AGUA, BORDE = 580, 590, 599
PILETA, BROCAL, COLUMNA, JARDIN, CASA = 511, 512, 513, 514, 515

COSTA = [(-1536, -3328), (-2304, -2560), (-3072, -2560), (-3840, -1792),
         (-3840, -512), (-3584, -256), (-3584, 512), (-3840, 768),
         (-3840, 1536), (-3072, 2304), (-2304, 2304), (-1280, 3328),
         (1280, 3328), (2304, 2304), (3072, 2304), (3840, 1536),
         (3840, 768), (3584, 512), (3584, -256), (3840, -512),
         (3840, -1792), (3072, -2560), (2304, -2560), (1536, -3328)]

# Lomas y mesetas: x, y, altura, radio plano, radio total.
RELIEVE = [
    (-1280, -768, 104, 0, 768),
    (-2816, -1024, 48, 640, 1280),      # La Feria
    (-2560, 832, 80, 960, 1408),        # Bosque de los Sonidos
    (-1280, 832, 120, 0, 512),          # loma del camino azul
    (1280, -1280, 112, 0, 768),
    (0, -2560, 24, 640, 1408),          # El Circuito
    (384, -1408, 112, 0, 640),          # loma del camino dorado
    (2560, 1280, 104, 704, 1408),       # El Rio
    (1024, 1024, 112, 0, 512),          # loma del camino calipso
    (0, 0, 48, 512, 768),               # la plaza
]

# Caminos: piso, tag y puntos por donde pasan.
CAMINOS = [
    ("DSZFLR02", RIO, [(256, 256), (1280, 1280), (3072, 1280)]),
    ("JNGFLR15", CIRCUITO, [(0, -384), (0, -768), (384, -1152), (384, -1600),
                           (0, -1984), (0, -2816)]),
    ("JNGFLR13", FERIA, [(-384, 0), (-896, 0), (-1920, -1024), (-3008, -1024)]),
    ("JNGFLR16", BOSQUE, [(-256, 256), (-832, 832), (-2432, 832)]),
    ("JNGFLR16", BOSQUE, [(-2368, 192), (-2368, 1472)]),  # frente a las puertas
    ("JNGFLR14", SENDA, [(0, 384), (0, 704)]),
    ("JNGFLR14", SENDA, [(0, 640), (384, 1024)]),        # hacia la rampa
]

# Mirador: x0, y0, x1, y1, piso, tag y plano de altura (A, B, D), donde
# z = A*x + B*y + D. Se sube por la rampa o las gradas; se baja en tobogan.
A1, B1, T1 = 280/1408, -104/512, 384/1152
CERRO = [
    (-512, 1920, 256, 2432, "GFZFLR15", MIRADOR, (0, 0, 432)),
    (-512, 2432, -256, 2688, "GFZFLR15", MIRADOR, (0, 0, 432)),
    (256, 1024, 512, 2432, "JNGFLR14", MIRADOR, (0, A1, 48 - 1024*A1)),
    (256, 2432, 512, 2688, "JNGFLR14", MIRADOR, (0, 0, 328)),
    (-256, 2432, 256, 2688, "JNGFLR14", MIRADOR, (B1, 0, 328 - 256*B1)),
    (-128, 768, 128, 1920, "FNTOBO", TOBOGAN, (0, T1, 48 - 768*T1)),
    (-192, 768, -128, 1920, "BRICK2", TOBOGAN, (0, T1, 72 - 768*T1)),
    (128, 768, 192, 1920, "BRICK2", TOBOGAN, (0, T1, 72 - 768*T1)),
] + [(-1024 + 128*i, 2048, -896 + 128*i, 2304, "WOODFLR4", GRADA,
      (0, 0, 125 + 77*i)) for i in range(4)]

# Casitas de la plaza: esquina, lado del frente, techo y dibujo del frente.
# Miden 256 de frente y 128 de fondo, con techo a dos aguas.
CASAS = [
    (832, -128, "oeste", "FLOWW_01", "FNCASAC"),
    (512, -768, "norte", "SNDPILRA", "FNCASAD"),
    (-768, -768, "norte", "BRICK2", "FNCASAR"),
    (-960, 256, "este", "BRICK4", "FNCASAA"),
]
ALERO = 160                             # altura donde empieza el techo


def casa(x, y, frente):
    """(x0, y0, x1, y1) del suelo que ocupa una casita."""
    return (x, y, x+256, y+128) if frente == "norte" else (x, y, x+128, y+256)


for _x, _y, _frente, _techo, _ in CASAS:
    _x0, _y0, _x1, _y1 = casa(_x, _y, _frente)
    if _frente == "norte":
        CERRO += [(_x0, _y0, _x1, _y0+C, _techo, CASA, (0, 1, ALERO-_y0)),
                  (_x0, _y0+C, _x1, _y1, _techo, CASA, (0, -1, ALERO+_y1))]
    else:
        CERRO += [(_x0, _y0, _x0+C, _y1, _techo, CASA, (1, 0, ALERO-_x0)),
                  (_x0+C, _y0, _x1, _y1, _techo, CASA, (-1, 0, ALERO+_x1))]

CAUCE = [(2048, 2176), (2560, 1664), (2560, -384), (3072, -896),
         (3072, -1664), (3712, -2304)]
PUENTE_X, PUENTE_Y = (2432, 2688), (1088, 1472)
SALIDA = 128, -2688, -2560              # franja de cuadros ante el Circuito

# Portales: centro, tag, piso, dibujo del arco y extremos de su linea.
PORTALES = [
    ((3008, 1280), 542, "FNDRUM", "FNARCO", ((2880, 1408), (2880, 1152))),
    ((0, -2816), 552, "FNMETA", "FNARCOC", ((128, -2688), (-128, -2688))),
    ((-3008, -1024), 522, "FNPODIO", "FNARCOF",
     ((-2880, -896), (-2880, -1152))),
]
# Bosque: cinco puertas en fila, que comparten pilares.
# MA, PA, recorrido completo (al centro, con otro arco), BA y ME.
PORTALES += [
    ((-2688, y), tag, "FNPODIO", "FNARCOR" if tag == 534 else "FNARCOB",
     ((-2560, y+128), (-2560, y-128)))
    for tag, y in ((532, 192), (533, 512), (534, 832), (535, 1152),
                   (536, 1472))]
TAGS_PORTAL = {portal[1] for portal in PORTALES}


def pilares():
    """Un pilar de 64 a cada lado de la linea del arco, hacia el portal."""
    for (cx, cy), _, _, _, ((ax, ay), (bx, by)) in PORTALES:
        for x, y in ((ax, ay), (bx, by)):
            if ax == bx:
                yield min(x, x + (C if cx > x else -C)), y if y > cy else y-C
            else:
                yield x if x > cx else x-C, min(y, y + (C if cy > y else -C))


PILARES = list(pilares())


def cruz(a, b, p):
    """Positivo si p queda a la izquierda de la linea a -> b."""
    return (b[0]-a[0])*(p[1]-a[1]) - (b[1]-a[1])*(p[0]-a[0])


def distancia(p, puntos, cerrado=False):
    """Distancia de un punto a una linea quebrada."""
    fin = puntos[1:] + (puntos[:1] if cerrado else [])
    mejor = math.inf
    for (ax, ay), (bx, by) in zip(puntos, fin):
        dx, dy = bx-ax, by-ay
        t = ((p[0]-ax)*dx + (p[1]-ay)*dy) / (dx*dx + dy*dy)
        t = max(0, min(1, t))
        mejor = min(mejor, math.hypot(p[0]-ax-t*dx, p[1]-ay-t*dy))
    return mejor


def en_isla(x, y):
    y += 0.01                           # evita empates justo en la costa
    dentro = False
    for (ax, ay), (bx, by) in zip(COSTA, COSTA[1:] + COSTA[:1]):
        if (ay > y) != (by > y) and x < (bx-ax)*(y-ay)/(by-ay) + ax:
            dentro = not dentro
    return dentro


def octogonal(x, y):
    """Distancia al centro con forma de octogono."""
    x, y = abs(x), abs(y)
    return max(x, y, (x+y)*0.7071)


def altura_nodo(x, y):
    """Altura del terreno en los puntos de la malla de 256."""
    orilla = distancia((x, y), COSTA, True)
    if orilla == 0 or not en_isla(x, y):
        return MAR
    alto = 48.0
    for cx, cy, nivel, plano, total in RELIEVE:
        lejos = octogonal(x-cx, y-cy)
        peso = max(0, min(1, (total-lejos) / (total-plano)))
        alto += (nivel-alto) * peso
    # La playa baja de a poco hasta el mar.
    return min(8*round(alto/8), 8*round((MAR + orilla*3/16)/8))


NODOS = {(x, y): altura_nodo(x, y)
         for x in range(X0, X1+1, 256) for y in range(Y0, Y1+1, 256)}


def terreno(x, y):
    """Altura en cualquier esquina: cada cuadro de 256 son dos triangulos."""
    gx, gy = min((x-X0)//256, (X1-X0)//256-1), min((y-Y0)//256, (Y1-Y0)//256-1)
    ax, ay = X0 + gx*256, Y0 + gy*256
    u, v = (x-ax)/256, (y-ay)/256
    a, b = NODOS[ax, ay], NODOS[ax+256, ay]
    c, d = NODOS[ax, ay+256], NODOS[ax+256, ay+256]
    if abs(a-d) <= abs(b-c):            # corte de suroeste a noreste
        return a + (u*(b-a) + v*(d-b) if u >= v else v*(c-a) + u*(d-c))
    if u+v <= 1:                        # corte de noroeste a sureste
        return a + u*(b-a) + v*(c-a)
    return d + (1-u)*(c-d) + (1-v)*(b-d)


def piso(x, y):
    """(textura, tag, tipo de altura) de un punto de la isla."""
    if min(x-X0, X1-x, y-Y0, Y1-y) < 256:
        return "LWATER1", BORDE, "mar"
    for px, py in PILARES:
        if px < x < px+C and py < y < py+C:
            return "WOODFLR4", PILAR, "pilar"
    for i, (x0, y0, x1, y1, textura, tag, _) in enumerate(CERRO):
        if x0 < x < x1 and y0 < y < y1:
            return textura, tag, i
    for (cx, cy), tag, textura, *_ in PORTALES:
        if max(abs(x-cx), abs(y-cy)) < 128:
            return textura, tag, "portal"
    if PUENTE_X[0] < x < PUENTE_X[1] and PUENTE_Y[0] < y < PUENTE_Y[1]:
        return "WOODFLR4", PUENTE, "tierra"
    if not en_isla(x, y):
        return "LWATER1", AGUA, "mar"
    if distancia((x, y), CAUCE) < 135:
        return "LWATER1", AGUA, "cauce"
    if abs(x) + abs(y) < C:             # la fuente de la plaza
        return "LWATER1", COLUMNA, 104.0
    if octogonal(x, y) < 128:
        return "LWATER1", PILETA, 56.0
    if octogonal(x, y) < 192:
        return "BRICK3", BROCAL, 72.0
    if octogonal(x, y) < 512:
        return "GFZFLR15", PLAZA, "tierra"
    if abs(x) < SALIDA[0] and SALIDA[1] < y < SALIDA[2]:
        return "FNMETA", CIRCUITO, "tierra"
    for textura, tag, puntos in CAMINOS:
        if distancia((x, y), puntos) < 180:
            return textura, tag, "tierra"
    if octogonal(x, y) < 576:           # cantero de flores
        return "GFZFLR10", JARDIN, "cantero"
    if distancia((x, y), COSTA, True) < 270:
        return "SANDFLR", TIERRA, "tierra"
    return "GFZFLR02", TIERRA, "tierra"


def altura(x, y, tipo):
    if isinstance(tipo, int):           # pieza del Mirador
        a, b, d = CERRO[tipo][-1]
        return a*x + b*y + d
    if tipo == "mar":
        return MAR
    if tipo == "pilar":
        return terreno(x, y) + 256
    if tipo in ("portal", "cantero"):
        return terreno(x, y) + 16
    if isinstance(tipo, float):         # la fuente
        return tipo
    if tipo == "cauce":
        # El agua va siempre 24 bajo la orilla: se sale caminando.
        return max(terreno(x, y) - HONDO, MAR)
    return terreno(x, y)


def triangulos(x, y, n, corte):
    """Las dos mitades de un cuadrado, en sentido horario."""
    a, b, c, d = (x, y), (x, y+n), (x+n, y+n), (x+n, y)
    return ([a, b, c], [a, c, d]) if corte == 0 else ([a, b, d], [b, c, d])


def crear_celdas():
    """Por cada cuadro: su corte diagonal y el piso de cada mitad."""
    celdas = {}
    for x in range(X0, X1, C):
        for y in range(Y0, Y1, C):
            opciones = []
            for corte in (0, 1):
                pisos = [piso(sum(p[0] for p in t)/3, sum(p[1] for p in t)/3)
                         for t in triangulos(x, y, C, corte)]
                opciones.append((corte, *pisos))
            distintas = [o for o in opciones if o[1] != o[2]]
            celdas[x, y] = distintas[0] if distintas else opciones[0]
    return celdas


CELDAS = crear_celdas()


def plano(p, q, r):
    """z = A*x + B*y + D que pasa por tres esquinas."""
    (x1, y1, z1), (x2, y2, z2), (x3, y3, z3) = p, q, r
    det = (x2-x1)*(y3-y1) - (x3-x1)*(y2-y1)
    a = ((z2-z1)*(y3-y1) - (z3-z1)*(y2-y1)) / det
    b = ((x2-x1)*(z3-z1) - (x3-x1)*(z2-z1)) / det
    return a, b, z1 - a*x1 - b*y1


def hoja(puntos, suelo, revisar):
    """(puntos, plano, suelo) si todas las esquinas caen en un plano."""
    con_z = [(*p, altura(*p, suelo[2])) for p in puntos]
    a, b, d = plano(*con_z[:3])
    if all(abs(a*x + b*y + d - altura(x, y, suelo[2])) < 0.01
           for x, y in revisar):
        return puntos, (a, b, d), suelo
    return None


def partir(x0, y0, x1, y1, hojas, nodos):
    """Divide el terreno en piezas parejas y arma el BSP al mismo tiempo."""
    def agregar(pieza):
        hojas.append(pieza)
        return 0x80000000 | (len(hojas)-1)

    def nodo(a, b, derecha, izquierda, cajas):
        nodos.append((*a, b[0]-a[0], b[1]-a[1], *cajas[0], *cajas[1],
                      derecha, izquierda))
        return len(nodos)-1

    celdas = [CELDAS[x, y] for x in range(x0, x1, C) for y in range(y0, y1, C)]
    esquinas = [(x, y) for x in range(x0, x1+1, C) for y in range(y0, y1+1, C)]
    suelo = celdas[0][1]

    if all(c[1] == c[2] == suelo for c in celdas):
        caja = [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]
        pieza = hoja(caja, suelo, esquinas)
        if pieza:
            return agregar(pieza)

    lado = x1-x0
    if lado == y1-y0 and lado <= 256:
        cortes = (celdas[0][0], 1-celdas[0][0]) if lado > C else (celdas[0][0],)
        for corte in cortes:
            piezas = []
            for i, puntos in enumerate(triangulos(x0, y0, lado, corte)):
                def dentro(p, puntos=puntos):
                    return all(cruz(a, b, p) <= 0 for a, b in
                               zip(puntos, puntos[1:] + puntos[:1]))
                pisos = set()
                for x in range(x0, x1, C):
                    for y in range(y0, y1, C):
                        propio, *mitades = CELDAS[x, y]
                        if mitades[0] != mitades[1] and propio != corte:
                            pisos.add(None)
                        for t, m in zip(triangulos(x, y, C, corte), mitades):
                            if all(dentro(p) for p in t):
                                pisos.add(m)
                if len(pisos) != 1 or None in pisos:
                    break
                pieza = hoja(puntos, pisos.pop(),
                             [p for p in esquinas if dentro(p)])
                if not pieza:
                    break
                piezas.append(pieza)
            if len(piezas) == 2:
                caja = (y1, y0, x0, x1)
                # Visto a lo largo del corte, la primera mitad va a la izquierda.
                a, b = (((x0, y0), (x1, y1)) if corte == 0
                        else ((x1, y0), (x0, y1)))
                primera, segunda = agregar(piezas[0]), agregar(piezas[1])
                return nodo(a, b, segunda, primera, (caja, caja))

    # Corta por el medio, prefiriendo las lineas de la malla de 256.
    def medio(a, b):
        paso = 256 if b-a > 256 else C
        corte = a + (b-a)//2
        corte -= (corte - X0) % paso
        return corte if corte > a else a + paso

    if x1-x0 >= y1-y0:
        m = medio(x0, x1)
        oeste = partir(x0, y0, m, y1, hojas, nodos)
        este = partir(m, y0, x1, y1, hojas, nodos)
        return nodo((m, y0), (m, y1), este, oeste,
                    ((y1, y0, m, x1), (y1, y0, x0, m)))
    m = medio(y0, y1)
    sur = partir(x0, y0, x1, m, hojas, nodos)
    norte = partir(x0, m, x1, y1, hojas, nodos)
    return nodo((x0, m), (x1, m), sur, norte,
                ((m, y0, x0, x1), (y1, m, x0, x1)))


def con_vecinos(hojas):
    """Agrega a cada pieza los vertices vecinos que caen en sus bordes."""
    columnas, filas = {}, {}
    for x, y in sorted({p for puntos, *_ in hojas for p in puntos}):
        columnas.setdefault(x, []).append(y)
        filas.setdefault(y, []).append(x)

    salida = []
    for puntos, *resto in hojas:
        nuevos = []
        for a, b in zip(puntos, puntos[1:] + puntos[:1]):
            medio = []
            if a[0] == b[0]:
                medio = [(a[0], y) for y in columnas[a[0]]
                         if min(a[1], b[1]) < y < max(a[1], b[1])]
            elif a[1] == b[1]:
                medio = [(x, a[1]) for x in filas[a[1]]
                         if min(a[0], b[0]) < x < max(a[0], b[0])]
            nuevos += [a] + sorted(medio, key=lambda p: math.dist(a, p))
        salida.append((nuevos, *resto))
    return salida


def crear_geometria():
    hojas, nodos = [], []
    partir(X0, Y0, X1, Y1, hojas, nodos)
    return con_vecinos(hojas), nodos


def arco(a, b):
    """(dibujo, corrimiento de cada cara) si el tramo lleva un arco."""
    for _, _, _, dibujo, (p, q) in PORTALES:
        eje = 0 if p[1] == q[1] else 1          # por donde corre la linea
        otro = 1 - eje
        if (a[otro] == b[otro] == p[otro]
                and min(p[eje], q[eje]) <= min(a[eje], b[eje])
                and max(a[eje], b[eje]) <= max(p[eje], q[eje])):
            # Cada cara empieza a dibujar desde su propio extremo.
            return dibujo, [abs(u[eje] - (max if u[eje] > v[eje] else min)(
                p[eje], q[eje])) for u, v in ((a, b), (b, a))]
    return None


def fachada(a, b):
    """(dibujo, corrimiento de cada cara) del muro de una casita."""
    x, y = (a[0]+b[0])/2, (a[1]+b[1])/2
    for cx, cy, frente, _, dibujo in CASAS:
        x0, y0, x1, y1 = casa(cx, cy, frente)
        if x0 <= x <= x1 and y0 <= y <= y1:
            eje = 0 if a[1] == b[1] else 1
            p, q = ((x0, x1), (y0, y1))[eje]
            if y in (y0, y1) if frente != "norte" else x in (x0, x1):
                dibujo = "FNCASAL"
            return dibujo, [abs(u[eje] - (q if u[eje] > v[eje] else p))
                            for u, v in ((a, b), (b, a))]


def cosas():
    """Inicio del jugador, mirando hacia la fuente y el Mirador."""
    return [(0, -320, 90, 1)]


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
    hojas, nodos = crear_geometria()
    vertices, sectores, lineas, bordes = {}, {}, [], {}
    segs, subsectores = [], []

    for puntos, forma, suelo in hojas:
        clave = (tuple(round(v, 6) for v in forma), suelo)
        sector = sectores.setdefault(clave, (len(sectores), puntos[0]))[0]
        subsectores.append(len(puntos))

        for a, b in zip(puntos, puntos[1:] + puntos[:1]):
            v1 = vertices.setdefault(a, len(vertices))
            v2 = vertices.setdefault(b, len(vertices))
            lado = (sector, suelo, forma)
            if (b, a) in bordes:
                linea = bordes[b, a]
                lineas[linea].append(lado)
                segs.append((v1, linea, 1))
            else:
                linea = bordes[a, b] = len(lineas)
                lineas.append([a, b, lado])
                segs.append((v1, linea, 0))

    texto, lados = ['namespace="srb2";\n'], 0
    for x, y, angulo, tipo in cosas():
        texto.append(bloque("thing", x=x, y=y, angle=angulo, type=tipo))
    for x, y in vertices:
        texto.append(bloque("vertex", x=x, y=y))

    for (forma, suelo), (_, punto) in sectores.items():
        a, b, d = forma
        campos = {}
        if a or b:
            campos = dict(floorplane_a=-a, floorplane_b=-b,
                          floorplane_c=1.0, floorplane_d=-d)
        if suelo[2] == "portal":
            # Los dibujos miden 256: se corren hasta quedar centrados.
            cx, cy = next(p[0] for p in PORTALES if p[1] == suelo[1])
            campos |= dict(xpanningfloor=float(-cx % 256),
                           ypanningfloor=float(cy % 256))
        texto.append(bloque(
            # En las casitas, el dibujo del muro parte desde el alero.
            "sector", heightfloor=ALERO if suelo[1] == CASA
            else round(a*punto[0] + b*punto[1] + d),
            heightceiling=TECHO, texturefloor=suelo[0],
            textureceiling="F_SKY1", lightlevel=255, id=suelo[1], **campos))

    for a, b, *caras in lineas:
        ids = [lados + i for i in range(len(caras))]
        lados += len(caras)
        campos = dict(v1=vertices[a], v2=vertices[b], sidefront=ids[0])
        extra = [{}, {}]
        if len(caras) == 1:
            campos |= dict(special=41, blocking=True)   # horizonte
        else:
            campos |= dict(sideback=ids[1], twosided=True)
            tags = {cara[1][1] for cara in caras}
            if BORDE in tags and len(tags) == 2:
                campos["blocking"] = True               # fin del mar
            if any(abs(caras[0][2][0]*x + caras[0][2][1]*y + caras[0][2][2]
                       - caras[1][2][0]*x - caras[1][2][1]*y - caras[1][2][2])
                   > 0.01 for x, y in (a, b)):
                muro = ("FNDRSIDE" if tags & TAGS_PORTAL
                        and PILAR not in tags else "GFZBLOCK")
                if tags & {PILETA, BROCAL, COLUMNA}:
                    muro = "CSPECW1S"
                extra = [dict(texturebottom=muro)] * 2
                if CASA in tags:
                    muro, corridos = fachada(a, b)
                    extra = [dict(texturebottom=muro, offsetx=corrido)
                             for corrido in corridos]
            dibujo = arco(a, b)
            if dibujo:
                campos["midpeg"] = True
                extra = [dict(e, texturemiddle=dibujo[0], offsetx=corrido)
                         for e, corrido in zip(extra, dibujo[1])]
        texto.append(bloque("linedef", **campos))
        for cara, datos in zip(caras, extra):
            texto.append(bloque("sidedef", sector=cara[0], **datos))

    znodes = [b"XGL2", struct.pack("<II", len(vertices), 0),
              struct.pack("<I", len(subsectores)),
              struct.pack(f"<{len(subsectores)}I", *subsectores),
              struct.pack("<I", len(segs))]
    znodes += [struct.pack("<IIIB", v, 0xFFFFFFFF, linea, lado)
               for v, linea, lado in segs]
    znodes.append(struct.pack("<I", len(nodos)))
    znodes += [struct.pack("<12h2I", *n) for n in nodos]

    partes = [("MAPA4", b""), ("TEXTMAP", "".join(texto).encode("ascii")),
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
            raise SystemExit("MAPA4 falta o es distinto: vuelve a generarlo.")
        print(f"MAPA4 verificado: {len(mapa)} bytes")
    else:
        args.salida.write_bytes(mapa)
        print(f"MAPA4 generado: {len(mapa)} bytes")


if __name__ == "__main__":
    main()
