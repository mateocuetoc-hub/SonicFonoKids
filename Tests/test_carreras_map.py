"""Static MAPA2 checks; engine collision/rendering still require SRB2."""
from collections import Counter, defaultdict
import importlib.util
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
MAP = ROOT / "Maps/MAPA2.wad"
FORMATS = {
    "THINGS": "<hhhhh", "LINEDEFS": "<7H", "SIDEDEFS": "<hh8s8s8sH",
    "VERTEXES": "<hh", "SEGS": "<6H", "SSECTORS": "<2H",
    "NODES": "<12h2H", "SECTORS": "<hh8s8shhh",
}
COUNTS = (1, 48, 64, 32, 64, 16, 15, 16)
ORDER = (300, 306, 307, 308, 301, 309, 310, 311,
         302, 312, 313, 314, 303, 315, 304, 305)
X = (-3072, -2048, -1024, 1024, 2048, 3072)
Y = (-2560, -1536, -768, 768, 1536, 2560)
# Explicit independent route, clockwise edges, north positive.
ROWS = (
    (304, 305, 300, 306, 307),
    (315, None, None, None, 308),
    (303, None, None, None, 301),
    (314, None, None, None, 309),
    (313, 312, 302, 311, 310),
)
EXPECTED = {
    tag: (Y[row+1], Y[row], X[col], X[col+1])
    for row, tags in enumerate(ROWS) for col, tag in enumerate(tags)
    if tag is not None
}


def read_map():
    raw = MAP.read_bytes()
    magic, count, offset = struct.unpack_from("<4sII", raw)
    assert magic == b"PWAD" and count == 9
    assert offset >= 12 and offset + count * 16 == len(raw)
    expected = ["MAPA2", *FORMATS]
    lumps = {}
    cursor = 12
    for i, key in enumerate(expected):
        start, size, name = struct.unpack_from("<II8s", raw, offset+16*i)
        assert name.rstrip(b"\0").decode("ascii") == key
        assert start == cursor and start+size <= offset
        cursor += size
        if i == 0:
            assert size == 0
        else:
            fmt = FORMATS[key]
            assert size == COUNTS[i-1] * struct.calcsize(fmt)
            lumps[key] = list(struct.iter_unpack(fmt, raw[start:cursor]))
    assert cursor == offset
    return lumps


class RacingMapTests(unittest.TestCase):
    def setUp(self):
        data = read_map()
        self.things, self.lines, self.sides, self.v, self.segs, self.ss, self.nodes, self.sectors = data.values()
        self.tags = {s[-1]: i for i,s in enumerate(self.sectors)}
        self.bounds, self.ss_sector = [], []
        for n, first in self.ss:
            self.assertEqual(n, 4)
            self.assertLessEqual(first+n, len(self.segs))
            points = [self.v[seg[0]] for seg in self.segs[first:first+n]]
            top, bottom = max(y for x,y in points), min(y for x,y in points)
            left, right = min(x for x,y in points), max(x for x,y in points)
            self.bounds.append((top,bottom,left,right))
            seg = self.segs[first]
            self.ss_sector.append(self.sides[self.lines[seg[3]][5+seg[4]]][-1])

    def test_grid_tags_and_surfaces(self):
        self.assertEqual(len(self.tags), 16)
        self.assertEqual(set(self.tags), set(range(300, 316)))
        self.assertEqual(sorted(self.ss_sector), list(range(16)))
        self.assertEqual({self.sectors[sec][-1]: b for sec,b in zip(self.ss_sector,self.bounds)}, EXPECTED)
        self.assertEqual(len(set(self.v)), len(self.v))
        for sector in self.sectors:
            floor, ceiling, flat, sky, light, special, tag = sector
            self.assertEqual((floor, ceiling, special), (0, 320, 0))
            self.assertEqual(sky, b"F_SKY1\0\0")
            self.assertEqual(flat.rstrip(b"\0"), b"FNCOURT" if tag == 300 else
                             b"FNPATH" if tag in (301,302,303) else b"FNPAVE")
            self.assertGreaterEqual(light, 224)
        # Rectangles exactly cover the ring and none overlap the central void.
        area = sum((top-bottom)*(right-left) for top,bottom,left,right in self.bounds)
        self.assertEqual(area, 6144*5120 - 4096*3072)
        for i,(t,b,l,r) in enumerate(self.bounds):
            for T,B,L,R in self.bounds[i+1:]:
                self.assertFalse(max(l,L)<min(r,R) and max(b,B)<min(t,T))

    def test_exact_edges_and_sides(self):
        edges = {}
        sides_seen = Counter()
        boundary = Counter()
        used_vertices = set()
        for a,b,flags,special,tag,front,back in self.lines:
            self.assertLess(a,len(self.v))
            self.assertLess(b,len(self.v))
            self.assertNotEqual(a,b)
            used_vertices.update((a,b))
            self.assertEqual((special,tag),(0,0))
            p,q = self.v[a],self.v[b]
            self.assertTrue((p[0]==q[0]) != (p[1]==q[1]))
            edge = tuple(sorted((p,q)))
            self.assertNotIn(edge, edges)
            edges[edge] = (front,back)
            self.assertLess(front,len(self.sides))
            sides_seen[front] += 1
            # No intermediate vertex strictly within any edge (T junction).
            for x,y in self.v:
                if p[0]==q[0]==x:
                    self.assertFalse(min(p[1],q[1])<y<max(p[1],q[1]))
                if p[1]==q[1]==y:
                    self.assertFalse(min(p[0],q[0])<x<max(p[0],q[0]))
            if back == 0xffff:
                self.assertEqual(flags,1)
                self.assertEqual(self.sides[front][4], b"FNWALL\0\0")
                outer = (p[0]==q[0] and p[0] in (X[0],X[-1])) or (p[1]==q[1] and p[1] in (Y[0],Y[-1]))
                inner = (p[0]==q[0] and p[0] in (X[1],X[-2]) and all(Y[1]<=y<=Y[-2] for _,y in (p,q))) or (p[1]==q[1] and p[1] in (Y[1],Y[-2]) and all(X[1]<=x<=X[-2] for x,_ in (p,q)))
                self.assertTrue(outer != inner)
                boundary["outer" if outer else "inner"] += 1
            else:
                self.assertEqual(flags,4)
                self.assertLess(back,len(self.sides))
                self.assertNotEqual(self.sides[front][-1],self.sides[back][-1])
                self.assertEqual(self.sides[front][4],b"-\0\0\0\0\0\0\0")
                self.assertEqual(self.sides[back][4],b"-\0\0\0\0\0\0\0")
                sides_seen[back] += 1
        self.assertEqual(boundary, {"outer":20,"inner":12})
        self.assertEqual(sides_seen, Counter(range(len(self.sides))))
        self.assertEqual(used_vertices, set(range(len(self.v))))
        for side in self.sides:
            self.assertLess(side[-1],len(self.sectors))

        # Expected edges are derived from the intended grid, not the generator.
        expected = defaultdict(list)
        for tag,(top,bottom,left,right) in EXPECTED.items():
            corners = [(left,bottom),(left,top),(right,top),(right,bottom)]
            for a,b in zip(corners,corners[1:]+corners[:1]):
                expected[tuple(sorted((a,b)))].append(tag)
        self.assertEqual(set(edges),set(expected))
        for edge,(front,back) in edges.items():
            actual = [self.sectors[self.sides[front][-1]][-1]]
            if back != 0xffff:
                actual.append(self.sectors[self.sides[back][-1]][-1])
            self.assertCountEqual(actual,expected[edge])

    def test_closed_segs_with_correct_orientation(self):
        used = Counter()
        used_indices = Counter()
        for i,(count,first) in enumerate(self.ss):
            loop = self.segs[first:first+count]
            area = 0
            for j,(a,b,angle,line_id,direction,offset) in enumerate(loop):
                used_indices[first+j] += 1
                self.assertLess(a,len(self.v))
                self.assertLess(b,len(self.v))
                self.assertLess(line_id,len(self.lines))
                self.assertIn(direction,(0,1))
                self.assertEqual(offset,0)
                self.assertEqual(b,loop[(j+1)%count][0])
                line = self.lines[line_id]
                self.assertEqual((a,b), tuple(line[:2]) if direction==0 else tuple(line[:2][::-1]))
                side = line[5+direction]
                self.assertLess(side,len(self.sides))
                self.assertEqual(self.sides[side][-1],self.ss_sector[i])
                used[line_id,direction] += 1
                x,y = self.v[a]
                X2,Y2 = self.v[b]
                expected_angle = 0 if X2>x else 32768 if X2<x else 16384 if Y2>y else 49152
                self.assertEqual(angle,expected_angle)
                area += x*Y2-y*X2
            top,bottom,left,right = self.bounds[i]
            self.assertEqual(area,-2*(top-bottom)*(right-left))
            self.assertLess(area,0)
        self.assertEqual(used_indices,Counter(range(len(self.segs))))
        for i,line in enumerate(self.lines):
            self.assertEqual(used[i,0],1)
            self.assertEqual(used[i,1],int(line[6]!=0xffff))

    def tag_at(self,x,y):
        # BSP classification is meaningful only for points inside track geometry.
        child = len(self.nodes)-1
        for _ in range(len(self.nodes)+1):
            if child & 0x8000:
                return self.sectors[self.ss_sector[child & 0x7fff]][-1]
            x0,y0,dx,dy = self.nodes[child][:4]
            cross = dx*(y-y0)-dy*(x-x0)
            child = self.nodes[child][12 if cross<0 else 13]
        self.fail("BSP cycle")

    def test_bsp_children_bounds_and_partition(self):
        leaves, nodes = Counter(), Counter()
        def visit(child,parent):
            if child & 0x8000:
                leaf = child & 0x7fff
                self.assertLess(leaf,len(self.ss))
                leaves[leaf] += 1
                return self.bounds[leaf]
            self.assertLess(child,parent)
            nodes[child] += 1
            n = self.nodes[child]
            right,left = visit(n[12],child),visit(n[13],child)
            self.assertEqual(tuple(n[4:8]),right)
            self.assertEqual(tuple(n[8:12]),left)
            x,y,dx,dy = n[:4]
            self.assertIn((dx,dy),((128,0),(0,128)))
            # Entire child boxes must be on the corresponding side.
            if dx:
                self.assertLessEqual(right[0],y)
                self.assertGreaterEqual(left[1],y)
            else:
                self.assertGreaterEqual(right[2],x)
                self.assertLessEqual(left[3],x)
            return (max(right[0],left[0]),min(right[1],left[1]),
                    min(right[2],left[2]),max(right[3],left[3]))
        self.assertEqual(visit(len(self.nodes)-1,len(self.nodes)),(2560,-2560,-3072,3072))
        self.assertEqual(leaves,Counter(range(16)))
        self.assertEqual(nodes,Counter(range(15)))
        for tag,(t,b,l,r) in EXPECTED.items():
            for xf in (1,2,3):
                for yf in (1,2,3):
                    self.assertEqual(self.tag_at(l+(r-l)*xf//4,b+(t-b)*yf//4),tag)

    def test_route_checkpoints_and_spawn(self):
        graph = defaultdict(set)
        for line in self.lines:
            if line[6] == 0xffff:
                continue
            self.assertEqual(line[2],4)
            a,b = (self.sectors[self.sides[line[i]][-1]][-1] for i in (5,6))
            graph[a].add(b)
            graph[b].add(a)
        for i,tag in enumerate(ORDER):
            self.assertEqual(graph[tag], {ORDER[i-1],ORDER[(i+1)%len(ORDER)]})
        self.assertEqual(tuple(t for t in ORDER if t<304),(300,301,302,303))
        self.assertEqual({t:ORDER[ORDER.index(t)-1] for t in range(300,304)}, {300:305,301:308,302:311,303:314})
        self.assertEqual(self.things,[(-1280,-2048,0,1,0)])
        x,y,*_ = self.things[0]
        self.assertEqual(self.tag_at(x,y),305)
        top,bottom,left,right = EXPECTED[305]
        self.assertGreaterEqual(min(x-left,right-x,y-bottom,top-y),256)

    def test_deterministic_and_check_mode(self):
        name = "generar_mapa_carreras"
        generator = ROOT/"Tools"/(name+".py")
        spec = importlib.util.spec_from_file_location(name,generator)
        module = importlib.util.module_from_spec(spec)
        sys.modules[name] = module
        spec.loader.exec_module(module)
        expected = MAP.read_bytes()
        self.assertEqual(module.build_map(),expected)
        self.assertEqual(module.build_map(),expected)
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp)/"map.wad"
            subprocess.run([sys.executable,str(generator),str(p)],check=True,capture_output=True)
            self.assertEqual(p.read_bytes(),expected)
            subprocess.run([sys.executable,str(generator),"--check",str(p)],check=True,capture_output=True)
            p.write_bytes(b"invalid")
            result = subprocess.run([sys.executable,str(generator),"--check",str(p)],capture_output=True)
            self.assertNotEqual(result.returncode,0)
            self.assertEqual(p.read_bytes(),b"invalid")


if __name__ == "__main__":
    unittest.main()
