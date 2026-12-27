"""Static binary-map tests. These do not replace a live SRB2 playtest."""
import collections
import importlib.util
import math
import re
import struct
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAP = ROOT / "Maps/MAPA1.wad"
LUMP_ORDER = ["MAPA1","THINGS","LINEDEFS","SIDEDEFS","VERTEXES",
              "SEGS","SSECTORS","NODES","SECTORS"]

def parse():
    raw = MAP.read_bytes()
    kind, count, offset = struct.unpack_from("<4sII", raw)
    assert kind == b"PWAD" and offset + 16*count == len(raw)
    lumps = {}
    for i in range(count):
        start, size, name = struct.unpack_from("<II8s", raw, offset + i*16)
        assert 12 <= start <= offset and start+size <= offset
        key = name.rstrip(b"\0").decode("ascii")
        assert key not in lumps
        lumps[key] = raw[start:start+size]
    assert list(lumps) == LUMP_ORDER
    return lumps

def records(lumps, name, fmt):
    return list(struct.iter_unpack(fmt, lumps[name]))

class MapTests(unittest.TestCase):
    def setUp(self):
        self.lumps = parse()
        self.v = records(self.lumps, "VERTEXES", "<hh")
        self.lines = records(self.lumps, "LINEDEFS", "<7H")
        self.sides = records(self.lumps, "SIDEDEFS", "<hh8s8s8sH")
        self.segs = records(self.lumps, "SEGS", "<6H")
        self.ss = records(self.lumps, "SSECTORS", "<2H")
        self.nodes = records(self.lumps, "NODES", "<12h2H")
        self.sectors = records(self.lumps, "SECTORS", "<hh8s8shhh")
        self.tags = {s[-1]: i for i,s in enumerate(self.sectors)}
        self.ss_sector = []
        self.bounds = []
        for count, first in self.ss:
            seg = self.segs[first]
            line = self.lines[seg[3]]
            self.ss_sector.append(self.sides[line[5+seg[4]]][-1])
            verts = [self.v[s[0]] for s in self.segs[first:first+count]]
            self.bounds.append((max(y for x,y in verts), min(y for x,y in verts),
                                min(x for x,y in verts), max(x for x,y in verts)))

    def tag_at(self, x, y):
        child = len(self.nodes)-1
        while not child & 0x8000:
            x0,y0,dx,dy,*_ = self.nodes[child]
            cross = dx*(y-y0)-dy*(x-x0)
            child = self.nodes[child][12 if cross < 0 else 13]
        sub = child & 0x7fff
        return self.sectors[self.ss_sector[sub]][-1]

    def reachable(self, gate_open):
        graph = collections.defaultdict(set)
        for line in self.lines:
            if line[6] == 0xffff or line[2] & 1:
                continue
            left,right = [self.sides[line[i]][-1] for i in (5,6)]
            def usable(index):
                floor,ceil,*_ = self.sectors[index]
                return ceil-floor >= 64 or (gate_open and index == self.tags[210])
            if usable(left) and usable(right):
                graph[left].add(right)
                graph[right].add(left)
        stack = [self.tags[200]]
        seen = set()
        while stack:
            index = stack.pop()
            if index not in seen:
                seen.add(index)
                stack.extend(graph[index] - seen)
        return {self.sectors[i][-1] for i in seen}

    def test_unique_tags_and_spawn(self):
        self.assertEqual(len(self.tags),13)
        things = records(self.lumps,"THINGS","<hhhhh")
        self.assertEqual(things[0], (0,-768,90,1,0))
        self.assertEqual(sum(t[3] == 1 for t in things), 1)
        self.assertEqual(self.tag_at(0,-768), 200)
        for x,y,tag in [(-768,-768,201),(768,-768,202),
                        (-768,768,203),(768,768,204),(0,0,205),
                        (0,1280,210),(0,1792,211),(0,1952,212),(0,2080,213)]:
            self.assertEqual(self.tag_at(x,y),tag)

    def test_native_animated_scenery(self):
        things = records(self.lumps,"THINGS","<hhhhh")[1:]
        self.assertEqual(collections.Counter(t[3] for t in things),
                         {800: 12, 801: 6})
        self.assertEqual(len({(t[0],t[1]) for t in things}), 18)

        zones = collections.Counter()

        for x,y,angle,kind,flags in things:
            self.assertEqual(flags, 0)
            tag = self.tag_at(x,y)
            zones[tag] += 1

            top,bottom,left,right = self.bounds[
                self.ss_sector.index(self.tags[tag])
            ]

            self.assertGreaterEqual(
                min(x-left,right-x,y-bottom,top-y), 64
            )

            for tx,ty in [(0,-768),(-768,-768),(768,-768),
                          (-768,768),(768,768),(0,1792)]:
                self.assertGreaterEqual(
                    (x-tx)**2+(y-ty)**2, 192**2
                )

        self.assertEqual(zones,
            {200:2,201:3,202:3,203:3,204:3,211:4})

    def test_adornos_no_tapan_los_dibujos(self):
        """Desde la salida y la plaza se ven los cuatro dibujos."""
        lua = (ROOT / "Lua/main.lua").read_text()
        parque = lua.split("-- DECORACION_PARQUE_DETECTIVES", 1)[1]
        lista = parque.split("in ipairs({\n", 1)[1].split("    }) do", 1)[0]
        altos = [(int(x), int(y)) for x, y in re.findall(
            r"\{MT_\w+(?:TREE|BUSH), (\d+), (\d+)\}", lista)]
        self.assertEqual(len(altos), 5)
        for ox, oy in ((0, -768), (0, 0)):
            for dx in (-768, 768):
                for dy in (-768, 768):
                    largo = math.hypot(dx-ox, dy-oy)
                    ux, uy = (dx-ox)/largo, (dy-oy)/largo
                    for x, y in altos:
                        for px, py in ((x, y), (x, -y), (-x, y), (-x, -y)):
                            avance = (px-ox)*ux + (py-oy)*uy
                            lado = abs((px-ox)*uy - (py-oy)*ux)
                            if 0 < avance < largo:
                                self.assertGreater(lado, 80, (px, py))

    def test_segs_and_closed_clockwise_subsectors(self):
        self.assertEqual(len(self.ss),len(self.sectors))
        self.assertEqual(len(self.nodes),len(self.ss)-1)
        line_uses = collections.Counter()
        for count,first in self.ss:
            loop = self.segs[first:first+count]
            self.assertEqual(len(loop),count)
            self.assertEqual(count,4)
            area = 0
            sector_indices = set()
            for seg,next_seg in zip(loop,loop[1:]+loop[:1]):
                a,b,angle,line_id,direction,offset=seg
                self.assertEqual(b,next_seg[0])
                self.assertEqual(offset,0)
                self.assertIn(direction,(0,1))
                line=self.lines[line_id]
                self.assertEqual((a,b),tuple(line[:2]) if direction==0 else tuple(line[:2][::-1]))
                side=line[5+direction]
                self.assertLess(side,len(self.sides))
                sector_indices.add(self.sides[side][-1])
                line_uses[(line_id,direction)] += 1
                x0,y0=self.v[a]
                x1,y1=self.v[b]
                self.assertTrue((x0==x1) != (y0==y1))
                area += x0*y1-y0*x1
            self.assertEqual(len(sector_indices),1)
            self.assertLess(area,0)
        for i,line in enumerate(self.lines):
            self.assertEqual(line_uses[i,0],1)
            self.assertEqual(line_uses[i,1],0 if line[6]==0xffff else 1)
            self.assertEqual(line[2],1 if line[6]==0xffff else 4)

    def test_bsp_references_and_bounds(self):
        visited=[]
        def visit(child,parent):
            if child & 0x8000:
                i=child & 0x7fff
                self.assertLess(i,len(self.ss))
                visited.append(i)
                return self.bounds[i]
            self.assertLess(child,parent)
            node=self.nodes[child]
            actual=[visit(node[i],child) for i in (12,13)]
            self.assertEqual(tuple(node[4:8]),actual[0])
            self.assertEqual(tuple(node[8:12]),actual[1])
            a,b=actual
            return (max(a[0],b[0]),min(a[1],b[1]),min(a[2],b[2]),max(a[3],b[3]))
        visit(len(self.nodes)-1,len(self.nodes))
        self.assertEqual(sorted(visited),list(range(len(self.ss))))
        # Probe multiple interior locations within *every* sector.
        for i,(top,bottom,left,right) in enumerate(self.bounds):
            for xf in (1,2,3):
                for yf in (1,2,3):
                    x=left+(right-left)*xf//4
                    y=bottom+(top-bottom)*yf//4
                    self.assertEqual(self.tag_at(x,y),self.sectors[self.ss_sector[i]][-1])

    def test_closed_gate_and_open_route(self):
        self.assertEqual(self.sectors[self.tags[210]][:2],(0,0))
        self.assertTrue({201,202,203,204,205} <= self.reachable(False))
        self.assertNotIn(210,self.reachable(False))
        self.assertNotIn(211,self.reachable(False))
        self.assertEqual(self.reachable(True),set(self.tags))

    def test_plaza_floor(self):
        self.assertEqual(self.sectors[self.tags[205]][2], b"GFZFLR15")
        for tag in (201, 202, 203, 204):
            self.assertEqual(self.sectors[self.tags[tag]][2], b"GFZFLR10")

    def test_connecting_paths(self):
        for tag in (206,207,208):
            self.assertEqual(self.sectors[self.tags[tag]][2], b"JNGFLR16")

    def test_wall_style(self):
        for line in self.lines:
            front = self.sides[line[5]]
            if line[6] == 0xffff:
                self.assertEqual(front[4], b"WOODLEAF")
            else:
                self.assertEqual(front[2:4], (b"WOODWLL3", b"GFZBLOCK"))
                self.assertEqual(self.sides[line[6]][2:4],
                                 (b"WOODWLL3", b"GFZBLOCK"))

    def test_celebration_stage(self):
        for tag, floor in [(211, 0), (212, 16), (213, 32)]:
            self.assertEqual(self.sectors[self.tags[tag]][:2], (floor, 320))
            self.assertNotIn(tag, self.reachable(False))
            self.assertIn(tag, self.reachable(True))

    def test_factory_reproduces_saved_map(self):
        name = "generar_mapa_detectives"
        spec=importlib.util.spec_from_file_location(name,ROOT/"Tools/generar_mapa_detectives.py")
        module=importlib.util.module_from_spec(spec)
        sys.modules[name]=module
        spec.loader.exec_module(module)
        self.assertEqual(module.build_map(),MAP.read_bytes())

if __name__ == "__main__":
    unittest.main()
