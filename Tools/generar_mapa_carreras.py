#!/usr/bin/env python3
"""Generate the original MAPA2 racing ring for SRB2 2.2 binary maps.

The level consists solely of disjoint rectangular convex sectors, with
exactly matching shared edges. Each sector is its own subsector. The BSP is
built by recursive axis-aligned cuts along actual sector boundaries.
No editor, external node builder, or game assets are included or required.
"""
import argparse
import math
import struct
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Maps/MAPA2.wad"
FLOOR = "FNPAVE"
SKY = "F_SKY1"

@dataclass(frozen=True)
class Room:
    x0: int
    y0: int
    x1: int
    y1: int
    tag: int
    light: int
    ceiling: int = 320
    ceiling_flat: str = SKY
    floor: int = 0
    floor_flat: str = FLOOR
    wall: str = "GFZROCK"

    @property
    def corners(self):
        # Clockwise: the interior of each edge is on the right.
        return [(self.x0, self.y0), (self.x0, self.y1),
                (self.x1, self.y1), (self.x1, self.y0)]

# Original park circuit, north is positive Y.
# Both routes meet in sector 308 before CP1.
# None denotes solid void.
X = tuple(range(-4480, 4481, 896))
Y = tuple(range(-4032, 4033, 896))
TAGS = (
    (None, 304, 305, 300, 306, 307, 309, 310, None, None),
    (None, 333, None, None, None, None, None, 312, 334, 335),
    (331, 332, None, None, None, None, None, 313, None, 336),
    (303, None, None, None, None, None, None, 315, None, 337),
    (314, None, None, None, None, None, None, 316, None, 338),
    (330, 329, None, None, None, None, None, 308, 340, 339),
    (None, 328, None, 324, 323, 322, None, 301, None, None),
    (None, 327, None, 325, None, 321, None, 317, None, None),
    (None, 326, 302, 311, None, 320, 319, 318, None, None),
)

# Perfiles de altura: {distancia recorrida en la celda: altura del piso}.
SUBE = {192: 12, 704: 108, 896: 120}
ALTO = {192: 120, 704: 120, 896: 120}
BAJA = {192: 108, 704: 12, 896: 0}

# RELIEVE_X se mide de oeste a este; RELIEVE_Y, de sur a norte.
RELIEVE_X = {
    306: SUBE, 307: ALTO, 309: BAJA,             # colina de la salida
    334: SUBE, 335: ALTO, 339: ALTO, 340: SUBE,  # ruta alternativa
}
RELIEVE_Y = {336: BAJA, 338: SUBE}               # valle en 337
RAMPAS_X = (306, 309, 334, 340)
RAMPAS_Y = (336, 338)

# Impulsores del motor (Thing 545): x, y, angulo. 90 es norte; 270, sur.
IMPULSORES = (
    (2240, -1792, 90),    # 313, recta larga hacia CP1
    (4032, -1200, 90),    # 337, valle de la ruta alternativa
    (-3136, 2976, 270),   # 327, bajada del lado oeste
)

# La vuelta viaja por cinco mundos, con texturas y objetos de SRB2.
# Tramos, pasto, pista, muro y adornos de cada pared, por numero de Thing:
# el grande va al medio; los medianos y los chicos, a los lados.
MUNDOS = (
    # Parque: de la salida a CP1. Arboles, arbustos con frutas y flores.
    ((300, 306, 307, 309, 310, 312, 313, 315, 316, 308),
     "GFZFLR02", "JNGFLR15", "GFZROCK",
     (806, 808, 807), (801, 804, 803), (800, 802)),
    # Selva: de CP1 a CP2.
    ((301, 317, 318, 319, 320, 321, 322, 323, 324, 325, 311),
     "JNGGRS05", "JNGFLR13", "JNGWL08",
     (1307, 1600), (1470, 1306), (1471, 2009)),
    # Playa: de CP2 a CP3, entre cascadas.
    ((302, 326, 327, 328, 329, 330, 314),
     "SANDFLR", "WOODFLR4", "LFALL1",
     (1473, 1475), (1405, 1404), (1435, 1434)),
    # Jardin: de CP3 a la meta.
    ((303, 331, 332, 333, 304, 305),
     "FWALL_04", "JNGFLR16", "HCOMB05",
     (808, 813), (1400, 1401, 1403), (1430, 1431, 1433)),
    # Nieve: la ruta alternativa, con mas anillos.
    (tuple(range(334, 341)),
     "ACZFLR20", "FLOWW_01", "ICEWALL9",
     (2102, 1853, 2103), (1851, 1857, 1859), (2100, 2101)),
)
MUNDO = {tag: mundo for mundo in MUNDOS for tag in mundo[0]}


def altura_piso(tag, este, norte):
    if tag in RELIEVE_Y:
        return RELIEVE_Y[tag][norte]
    return RELIEVE_X.get(tag, {}).get(este, 0)


def cortes(extra):
    return (0,192,416,480,704,896) if extra else (0,192,704,896)

def crear_sectores():
    occupied = {
        (col,row)
        for row,tags in enumerate(TAGS)
        for col,tag in enumerate(tags)
        if tag is not None
    }

    # Muros mas bajos, para ver el cielo. Junto a una colina el techo sigue
    # alto: asi un salto desde arriba no choca con nada invisible.
    relieve = {
        (col,row) for col,row in occupied
        if TAGS[row][col] in RELIEVE_X or TAGS[row][col] in RELIEVE_Y
    }
    altos = relieve | {
        (col+dx,row+dy) for col,row in relieve
        for dx,dy in ((-1,0),(1,0),(0,-1),(0,1))
    }

    rooms = []

    for row,tags in enumerate(TAGS):
        for col,tag in enumerate(tags):
            if tag is None:
                continue

            xs = cortes(col in (2,3))
            ys = cortes(row in (3,6))

            for a,b in zip(xs,xs[1:]):
                for c,d in zip(ys,ys[1:]):
                    u,v = (a+b)//2,(c+d)//2

                    horizontal = u<192 or u>=704
                    vertical = v<192 or v>=704

                    dx = -1 if u<192 else 1
                    dy = -1 if v<192 else 1

                    road = (
                        (not horizontal and not vertical)
                        or (
                            horizontal and not vertical
                            and (col+dx,row) in occupied
                        )
                        or (
                            vertical and not horizontal
                            and (col,row+dy) in occupied
                        )
                    )

                    _, pasto, pista, muro, *_ = MUNDO[tag]
                    flat = pasto

                    if road:
                        flat = pista

                        if tag==300 and 416<=u<480:
                            flat = "FNMETA"

                        elif (
                            (tag==302 and 416<=u<480)
                            or (tag in (301,303) and 416<=v<480)
                        ):
                            flat = "DISCO1"

                    rooms.append(
                        Room(
                            X[col]+a,Y[row]+c,
                            X[col]+b,Y[row]+d,
                            tag,248,
                            ceiling=320 if (col,row) in altos else 224,
                            floor=altura_piso(tag,b,d),
                            floor_flat=flat,
                            wall=muro
                        )
                    )

    return rooms


ROOMS = crear_sectores()


def decoraciones():
    """Things de SRB2 junto a los muros: x, y, angulo, tipo, banderas."""
    cosas = []

    occupied = {
        (col,row)
        for row,tags in enumerate(TAGS)
        for col,tag in enumerate(tags)
        if tag is not None
    }

    for col,row in sorted(occupied, key=lambda p: TAGS[p[1]][p[0]]):
        tag = TAGS[row][col]
        cx = (X[col]+X[col+1])//2
        cy = (Y[row]+Y[row+1])//2
        *_, grandes, medianos, chicos = MUNDO[tag]

        for i,(dx,dy) in enumerate(((-1,0),(1,0),(0,-1),(0,1))):
            if (col+dx,row+dy) in occupied:
                continue

            for offset in (-208,-104,0,104,208):
                n = tag+i+offset//104

                if offset == 0:
                    # Banderas en la meta y en cada CP.
                    tipo = (1128+i%2 if tag < 304
                            else grandes[n % len(grandes)])
                elif offset in (-208,208):
                    tipo = medianos[n % len(medianos)]
                else:
                    tipo = chicos[n % len(chicos)]

                cosas.append((
                    cx+dx*320-dy*offset, cy+dy*320+dx*offset, 0, tipo,
                    # La palmera nace en la copa: 160 sobre el piso.
                    160<<4 if tipo in (1473,1475) else 0
                ))

    return cosas


def name8(name):
    raw = name.encode("ascii")
    if not 1 <= len(raw) <= 8:
        raise ValueError(name)
    return raw.ljust(8, b"\0")

def pack_records(fmt, entries):
    return b"".join(struct.pack(fmt, *entry) for entry in entries)

def boxes(indices):
    rooms = [ROOMS[i] for i in indices]
    return (max(r.y1 for r in rooms), min(r.y0 for r in rooms),
            min(r.x0 for r in rooms), max(r.x1 for r in rooms))

def build_bsp():
    nodes = []
    def split(indices):
        if len(indices) == 1:
            return 0x8000 | indices[0]
        choices = []
        for axis in ("x", "y"):
            lower = lambda r: getattr(r, axis + "0")
            upper = lambda r: getattr(r, axis + "1")
            positions = sorted({lower(ROOMS[i]) for i in indices})
            for pos in positions:
                low = [i for i in indices if upper(ROOMS[i]) <= pos]
                high = [i for i in indices if lower(ROOMS[i]) >= pos]
                if low and high and len(low) + len(high) == len(indices):
                    choices.append((abs(len(low)-len(high)), axis, pos, low, high))
        if not choices:
            raise ValueError("No valid partition: check sector boundaries")
        _, axis, pos, low, high = min(choices)
        # Upward vertical partition: east is right. Eastward horizontal:
        # south is right. The node stores right child first.
        if axis == "x":
            origin = (pos, 0, 0, 128)
            right, left = high, low
        else:
            origin = (0, pos, 128, 0)
            right, left = low, high
        rchild, lchild = split(right), split(left)
        nodes.append((*origin, *boxes(right), *boxes(left), rchild, lchild))
        return len(nodes)-1
    assert split(list(range(len(ROOMS)))) == len(nodes)-1
    return nodes

def build_map():
    verts, vertex_ids = [], {}
    lines, edge_ids, sides = [], {}, []
    segs, subsectors = [], []
    def vertex(point):
        if point not in vertex_ids:
            vertex_ids[point] = len(verts)
            verts.append(point)
        return vertex_ids[point]
    def side(sector, middle="-", upper="-", lower="-"):
        sides.append((0, 0, name8(upper), name8(lower), name8(middle), sector))
        return len(sides)-1
    for sector, room in enumerate(ROOMS):
        corners = room.corners
        subsectors.append((len(corners), len(segs)))
        for a, b in zip(corners, corners[1:] + corners[:1]):
            start, end = vertex(a), vertex(b)
            if (end, start) in edge_ids:
                line_id = edge_ids[(end, start)]
                line = lines[line_id]
                assert line[6] == 0xFFFF, "Three sectors share an edge"
                front = sides[line[5]][5]
                sides[line[5]] = (0, 0, name8(ROOMS[front].wall), name8(ROOMS[front].wall), name8("-"), front)
                line[2] = 4 # two-sided, no blocking flag
                line[6] = side(sector, upper=room.wall, lower=room.wall)
                direction = 1
            else:
                assert (start, end) not in edge_ids
                line_id = len(lines)
                edge_ids[(start, end)] = line_id
                lines.append([start, end, 1, 0, 0, side(sector, middle=room.wall), 0xFFFF])
                direction = 0
            angle = {(1,0):0, (0,1):16384, (-1,0):32768, (0,-1):49152}[
                (int(math.copysign(1,b[0]-a[0])) if b[0]!=a[0] else 0,
                 int(math.copysign(1,b[1]-a[1])) if b[1]!=a[1] else 0)]
            segs.append((start, end, angle, line_id, direction, 0))

    # Rampas: cada tramo parte a la altura del vecino en su borde oeste
    # (o sur) y llega a su propio piso en el borde este (o norte).
    # 700 inclina el sector del frente de la linea; 710, el de atras.
    for line in lines:
        if line[6] == 0xFFFF:
            continue
        (x, y), (x2, y2) = verts[line[0]], verts[line[1]]
        for special, side_id in ((700, line[5]), (710, line[6])):
            room = ROOMS[sides[side_id][5]]
            if (
                (x == x2 == room.x0 and room.tag in RAMPAS_X)
                or (y == y2 == room.y0 and room.tag in RAMPAS_Y)
            ):
                line[3] = special

    sectors = [(r.floor, r.ceiling, name8(r.floor_flat), name8(r.ceiling_flat),
                r.light, 0, r.tag) for r in ROOMS]
    # Player 1: south straight, tag 305, 448 units before the meta sector.
    # Non-blocking native scenery; no enemies or pickups.
    things = [(-2240, -3584, 0, 1, 0)] + decoraciones()
    things += [(x, y, angulo, 545, 0) for x, y, angulo in IMPULSORES]
    lumps = [
        ("MAPA2", b""),
        ("THINGS", pack_records("<hhhhh", things)),
        ("LINEDEFS", pack_records("<7H", lines)),
        ("SIDEDEFS", pack_records("<hh8s8s8sH", sides)),
        ("VERTEXES", pack_records("<hh", verts)),
        ("SEGS", pack_records("<6H", segs)),
        ("SSECTORS", pack_records("<2H", subsectors)),
        ("NODES", pack_records("<12h2H", build_bsp())),
        ("SECTORS", pack_records("<hh8s8shhh", sectors)),
    ]
    # REJECT and BLOCKMAP are optional in SRB2; the existing project map
    # also leaves them out. The engine constructs the collision blockmap.
    data = bytearray()
    directory = bytearray()
    for name, payload in lumps:
        directory.extend(struct.pack("<II8s", 12+len(data), len(payload), name8(name)))
        data.extend(payload)
    return struct.pack("<4sII", b"PWAD", len(lumps), 12+len(data)) + data + directory

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, nargs="?", default=OUTPUT)
    parser.add_argument("--check", action="store_true", help="Verify without rewriting")
    args = parser.parse_args()
    expected = build_map()
    if args.check:
        if not args.output.is_file() or args.output.read_bytes() != expected:
            raise SystemExit(f"MAPA2 missing or different: regenerate {args.output}")
        print(f"MAPA2 verified: {len(expected)} bytes")
    else:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_bytes(expected)
        print(f"Generated {args.output}: {len(expected)} bytes")
if __name__ == "__main__":
    main()
