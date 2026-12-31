#!/usr/bin/env python3
"""Generate the original MAPA1 prototype for SRB2 2.2 binary maps.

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
OUTPUT = ROOT / "Maps/MAPA1.wad"
WALL = "WOODLEAF"                       # seto alto: el claro de un bosque
STEP, GATE = "GFZBLOCK", "WOODWLL3"     # escalones y puerta cerrada
FLOOR = "GFZFLR02"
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

    @property
    def corners(self):
        # Clockwise: the interior of each edge is on the right.
        return [(self.x0, self.y0), (self.x0, self.y1),
                (self.x1, self.y1), (self.x1, self.y0)]

# The four corner areas are identical in size and have the same brightness.
# Coordinates and tags are stable integration points for the next Lua phase.
ROOMS = [
    Room(-1152, -1152, -384, -384, 201, 255, floor_flat="GFZFLR10"), # mano
    Room(-384, -1152, 384, -384, 200, 240),   # start
    Room(384, -1152, 1152, -384, 202, 255, floor_flat="GFZFLR10"),  # pato
    Room(-1152, -384, -384, 384, 206, 232, floor_flat="JNGFLR16"),
    Room(-384, -384, 384, 384, 205, 248, floor_flat="GFZFLR15"), # plaza
    Room(384, -384, 1152, 384, 207, 232, floor_flat="JNGFLR16"),
    Room(-1152, 384, -384, 1152, 203, 255, floor_flat="GFZFLR10"),  # barco
    Room(-384, 384, 384, 1152, 208, 240, floor_flat="JNGFLR16"),
    Room(384, 384, 1152, 1152, 204, 255, floor_flat="GFZFLR10"),    # mapa
    Room(-384, 1152, 384, 1408, 210, 224, 0, FLOOR), # closed gate
    Room(-384, 1408, 384, 1920, 211, 255, floor_flat="GFZFLR10"),   # plaza final
    Room(-384, 1920, 384, 1984, 212, 232, floor=16, floor_flat="GFZFLR15"), # escalon
    Room(-384, 1984, 384, 2176, 213, 255, floor=32, floor_flat="GFZFLR15"), # escenario
]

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
                sides[line[5]] = (0, 0, name8(GATE), name8(STEP), name8("-"), front)
                line[2] = 4 # two-sided, no blocking flag
                line[6] = side(sector, upper=GATE, lower=STEP)
                direction = 1
            else:
                assert (start, end) not in edge_ids
                line_id = len(lines)
                edge_ids[(start, end)] = line_id
                lines.append([start, end, 1, 0, 0, side(sector, middle=WALL), 0xFFFF])
                direction = 0
            angle = {(1,0):0, (0,1):16384, (-1,0):32768, (0,-1):49152}[
                (int(math.copysign(1,b[0]-a[0])) if b[0]!=a[0] else 0,
                 int(math.copysign(1,b[1]-a[1])) if b[1]!=a[1] else 0)]
            segs.append((start, end, angle, line_id, direction, 0))
    sectors = [(r.floor, r.ceiling, name8(r.floor_flat), name8(r.ceiling_flat),
                r.light, 0, r.tag) for r in ROOMS]
    # A single Player 1 spawn, looking north towards the plaza.
    things = [(0, -768, 90, 1, 0)]

    # Decoraciones animadas nativas de SRB2.
    # GFZ Flower = 800, Sunflower = 801.

    for sx in (-1, 1):
        for sy in (-1, 1):
            things.extend([
                (sx*1024, sy*1024, 0, 801, 0),
                (sx*896, sy*1040, 0, 800, 0),
                (sx*1040, sy*896, 0, 800, 0),
            ])

    # Entrada y plaza de celebracion.
    for sx in (-1, 1):
        things.extend([
            (sx*300, -1024, 0, 800, 0),
            (sx*280, 1520, 0, 800, 0),
            (sx*280, 1810, 0, 801, 0),
        ])
    lumps = [
        ("MAPA1", b""),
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
            raise SystemExit(f"MAPA1 missing or different: regenerate {args.output}")
        print(f"MAPA1 verified: {len(expected)} bytes")
    else:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_bytes(expected)
        print(f"Generated {args.output}: {len(expected)} bytes")
if __name__ == "__main__":
    main()
