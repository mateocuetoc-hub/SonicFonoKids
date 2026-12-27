"""Static MAPA2 checks; engine collision/rendering still require SRB2."""
from collections import Counter, defaultdict
import importlib.util
from pathlib import Path
import struct
import re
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
COUNTS = (404, 1054, 1828, 596, 1828, 457, 456, 457)
ORDER = (300, 306, 307, 309, 310, 312, 313, 315, 316, 308,
         301, 317, 318, 319, 320, 321, 322, 323, 324, 325,
         311, 302, 326, 327, 328, 329, 330, 314, 303, 331,
         332, 333, 304, 305)
FORK = (312, 334, 335, 336, 337, 338, 339, 340, 308)
ALT_ORDER = ORDER[:ORDER.index(312)+1] + FORK[1:-1] + ORDER[ORDER.index(308):]
X = tuple(range(-4480, 4481, 896))
Y = tuple(range(-4032, 4033, 896))
ROWS = (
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
EXPECTED = {
    tag: (Y[row+1], Y[row], X[col], X[col+1])
    for row, tags in enumerate(ROWS) for col, tag in enumerate(tags)
    if tag is not None
}

# Pasto, pista y muro que debe tener cada tramo.
PARQUE = (b"GFZFLR02", b"JNGFLR15", b"GFZROCK")
SELVA = (b"JNGGRS05", b"JNGFLR13", b"JNGWL08")
PLAYA = (b"SANDFLR", b"WOODFLR4", b"LFALL1")
JARDIN = (b"FWALL_04", b"JNGFLR16", b"HCOMB05")
NIEVE = (b"ACZFLR20", b"FLOWW_01", b"ICEWALL9")
MUNDO = {}
for tramo, mundo in (
    (ORDER[:ORDER.index(301)], PARQUE),
    (ORDER[ORDER.index(301):ORDER.index(302)], SELVA),
    (ORDER[ORDER.index(302):ORDER.index(303)], PLAYA),
    (ORDER[ORDER.index(303):], JARDIN), (FORK[1:-1], NIEVE)):
    MUNDO.update(dict.fromkeys(tramo, mundo))
# Con colina, o al lado de una, el techo sigue alto.
ALTOS = {306, 307, 309, 334, 335, 336, 338, 339, 340,
         300, 310, 312, 308, 337}

def subdivisiones():
    pieces = {}

    positions = {
        (col,row):tag
        for row,tags in enumerate(ROWS)
        for col,tag in enumerate(tags)
        if tag is not None
    }

    for (col,row),tag in positions.items():
        xs = (0,192,416,480,704,896) if col in (2,3) else (0,192,704,896)
        ys = (0,192,416,480,704,896) if row in (3,6) else (0,192,704,896)

        for l,r in zip(xs,xs[1:]):
            for b,t in zip(ys,ys[1:]):
                west,east = r<=192,l>=704
                south,north = t<=192,b>=704

                side_x = west or east
                side_y = south or north

                open_x = (col+(-1 if west else 1),row) in positions
                open_y = (col,row+(-1 if south else 1)) in positions

                road = (
                    (not side_x and not side_y)
                    or (side_x and not side_y and open_x)
                    or (side_y and not side_x and open_y)
                )

                flat = MUNDO[tag][0]

                if road:
                    flat = MUNDO[tag][1]

                    if tag==300 and (l,r)==(416,480):
                        flat = b"FNMETA"
                    elif (
                        (tag==302 and (l,r)==(416,480))
                        or (tag in (301,303) and (b,t)==(416,480))
                    ):
                        flat = b"DISCO1"

                pieces[
                    (tag,(Y[row]+t,Y[row]+b,X[col]+l,X[col]+r))
                ] = flat

    return pieces

SUBCELLS = subdivisiones()

# Altura esperada al final de cada tramo: X hacia el este, Y al norte.
SUBE = {192: 12, 704: 108, 896: 120}
ALTO = {192: 120, 704: 120, 896: 120}
BAJA = {192: 108, 704: 12, 896: 0}
PISOS_X = {306: SUBE, 307: ALTO, 309: BAJA,
           334: SUBE, 335: ALTO, 339: ALTO, 340: SUBE}
PISOS_Y = {336: BAJA, 338: SUBE}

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
        self.assertEqual(len(self.tags), 41)
        self.assertEqual(set(self.tags), set(range(300, 341)))
        self.assertEqual(sorted(self.ss_sector), list(range(457)))
        actual = {
            (self.sectors[sec][-1],box):
            self.sectors[sec][2].rstrip(b"\0")
            for sec,box in zip(self.ss_sector,self.bounds)
        }
        self.assertEqual(actual,SUBCELLS)
        usos = Counter(actual.values())
        self.assertEqual((usos[b"DISCO1"], usos[b"FNMETA"]), (3, 1))
        self.assertEqual(len(set(self.v)), len(self.v))
        for sec,box in zip(self.ss_sector,self.bounds):
            floor, ceiling, flat, sky, light, special, tag = self.sectors[sec]
            if tag in PISOS_Y:
                piso = PISOS_Y[tag][box[0]-EXPECTED[tag][1]]
            else:
                piso = PISOS_X.get(tag,{}).get(box[3]-EXPECTED[tag][2],0)
            self.assertEqual((floor, ceiling, special),
                             (piso, 320 if tag in ALTOS else 224, 0))
            self.assertEqual(sky, b"F_SKY1\0\0")
            self.assertGreaterEqual(light, 224)
        # Rectangles exactly cover the ring and none overlap the central void.
        area = sum((top-bottom)*(right-left) for top,bottom,left,right in self.bounds)
        self.assertEqual(area, 41*896*896)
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
            self.assertIn(special,(0,700,710))
            self.assertEqual(tag,0)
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
                self.assertEqual(
                    self.sides[front][4].rstrip(b"\0"),
                    MUNDO[self.sectors[self.sides[front][-1]][-1]][2])
                boundary["solid"] += 1
            else:
                self.assertEqual(flags,4)
                self.assertLess(back,len(self.sides))
                self.assertNotEqual(self.sides[front][-1],self.sides[back][-1])
                self.assertEqual(self.sides[front][4],b"-\0\0\0\0\0\0\0")
                self.assertEqual(self.sides[back][4],b"-\0\0\0\0\0\0\0")
                sides_seen[back] += 1
        self.assertEqual(boundary, {"solid":280})
        self.assertEqual(sides_seen, Counter(range(len(self.sides))))
        self.assertEqual(used_vertices, set(range(len(self.v))))
        for side in self.sides:
            self.assertLess(side[-1],len(self.sectors))

        # Expected edges are derived from the intended grid, not the generator.
        expected = defaultdict(list)
        for tag,(top,bottom,left,right) in SUBCELLS:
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

    def sector_at(self,x,y):
        # BSP classification is meaningful only for points inside track geometry.
        child = len(self.nodes)-1
        for _ in range(len(self.nodes)+1):
            if child & 0x8000:
                return self.ss_sector[child & 0x7fff]
            x0,y0,dx,dy = self.nodes[child][:4]
            cross = dx*(y-y0)-dy*(x-x0)
            child = self.nodes[child][12 if cross<0 else 13]
        self.fail("BSP cycle")

    def tag_at(self,x,y):
        return self.sectors[self.sector_at(x,y)][-1]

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
        self.assertEqual(visit(len(self.nodes)-1,len(self.nodes)),(4032,-4032,-4480,4480))
        self.assertEqual(leaves,Counter(range(457)))
        self.assertEqual(nodes,Counter(range(456)))
        for i,(t,b,l,r) in enumerate(self.bounds):
            for xf in (1,2,3):
                for yf in (1,2,3):
                    self.assertEqual(self.sector_at(l+(r-l)*xf//4,b+(t-b)*yf//4),self.ss_sector[i])

    def test_route_checkpoints_and_spawn(self):
        graph = defaultdict(set)
        for line in self.lines:
            if line[6] == 0xffff:
                continue
            self.assertEqual(line[2],4)
            a,b = (self.sectors[self.sides[line[i]][-1]][-1] for i in (5,6))
            if a==b: continue
            graph[a].add(b)
            graph[b].add(a)
        expected_graph = defaultdict(set)

        for route in (ORDER + ORDER[:1], FORK):
            for a,b in zip(route,route[1:]):
                expected_graph[a].add(b)
                expected_graph[b].add(a)

        self.assertEqual(dict(graph), dict(expected_graph))
        self.assertEqual(set(graph), set(range(300,341)))

        self.assertEqual(
            {tag for tag, neighbors in graph.items() if len(neighbors)==3},
            {312,308}
        )

        self.assertEqual(
            Counter(len(neighbors) for neighbors in graph.values()),
            {2:39,3:2}
        )

        for route in (ORDER, ALT_ORDER):
            self.assertEqual(
                tuple(t for t in route if t<304),
                (300,301,302,303)
            )

            self.assertEqual(
                {t:route[route.index(t)-1] for t in range(300,304)},
                {300:305,301:308,302:311,303:314}
            )

        self.assertEqual(self.things[0],(-2240,-3584,0,1,0))
        x,y,*_ = self.things[0]
        self.assertEqual(self.tag_at(x,y),305)
        top,bottom,left,right = EXPECTED[305]
        self.assertGreaterEqual(min(x-left,right-x,y-bottom,top-y),448)


    def test_margin_scenery(self):
        """Todo adorno va sobre el pasto, a 128 de un muro de verdad."""
        adornos = self.things[1:-3]
        self.assertEqual(sum(t[3]==1 for t in self.things),1)

        # Los cactus del juego (1203 a 1211, 1230 y 1231) hacen dano.
        tipos = Counter(t[3] for t in adornos)
        self.assertFalse(set(tipos) & {*range(1203,1212),1230,1231})

        banderas = Counter()
        for i,(x,y,angle,kind,flags) in enumerate(adornos):
            tag = self.tag_at(x,y)
            top,bottom,left,right = EXPECTED[tag]
            # Las palmeras nacen en la copa, a 160 del piso.
            self.assertEqual(
                (angle,flags),(0,160<<4 if kind in (1473,1475) else 0))
            self.assertEqual(
                self.sectors[self.sector_at(x,y)][2].rstrip(b"\0"),
                MUNDO[tag][0])
            self.assertEqual(min(x-left,right-x,y-bottom,top-y),128)
            for px,py,*_ in adornos[:i]:
                self.assertGreaterEqual((x-px)**2+(y-py)**2,96**2)
            if kind in (1128,1129):
                banderas[tag] += 1
        self.assertEqual(banderas,{300:2,301:2,302:2,303:2})

    def test_nada_dana_al_nino(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        bloque = lua.split("-- === MAPA2: DECORACION DEL PARQUE ===",1)[1]
        bloque = bloque.split("-- === FIN DECORACION MAPA2 ===",1)[0]
        self.assertIn("& ~(MF_SOLID|MF_PUSHABLE|MF_PAIN)",bloque)

        # El publico mira desde el pasto, nunca desde la pista.
        filas = re.findall(
            r"\{(-?\d+), (-?\d+), (\d+), (\d+)\}",bloque)
        self.assertEqual(len(filas),7)
        for fila in filas:
            x,y,dx,dy = map(int,fila)
            for i in range(6):
                sector = self.sectors[self.sector_at(x+i*dx,y+i*dy)]
                self.assertEqual(
                    (sector[0],sector[2].rstrip(b"\0")),
                    (0,MUNDO[sector[-1]][0]))

    def test_relieve_sin_escalones(self):
        limites = dict(zip(self.ss_sector,self.bounds))
        planos = {}

        for a,b,flags,special,tag,front,back in self.lines:
            if special == 0:
                continue

            frente,atras = self.sides[front][-1],self.sides[back][-1]
            sector,vecino = (
                (frente,atras) if special==700 else (atras,frente)
            )
            top,bottom,left,right = limites[sector]
            eje = 1 if self.sectors[sector][-1] in PISOS_Y else 0
            inicio,fin = (bottom,top) if eje else (left,right)

            self.assertNotIn(sector,planos)
            self.assertEqual(
                (self.v[a][eje],self.v[b][eje]),(inicio,inicio)
            )

            planos[sector] = (
                eje,inicio,fin,
                self.sectors[vecino][0],self.sectors[sector][0]
            )

        self.assertEqual(
            Counter(self.sectors[s][-1] for s in planos),
            {306:9,309:9,334:9,336:9,338:9,340:9}
        )

        def altura(sector,punto):
            if sector not in planos:
                return self.sectors[sector][0]
            eje,p0,p1,z0,z1 = planos[sector]
            return z0+(z1-z0)*(punto[eje]-p0)/(p1-p0)

        # Bajo 1/4, SRB2 no hace resbalar a quien camina o corre.
        for eje,p0,p1,z0,z1 in planos.values():
            self.assertLess(abs(z1-z0)/(p1-p0),1/4)

        # Los dos lados de cada linea deben tener la misma altura.
        for a,b,flags,special,tag,front,back in self.lines:
            if back == 0xffff:
                continue
            for punto in (self.v[a],self.v[b]):
                self.assertEqual(
                    altura(self.sides[front][-1],punto),
                    altura(self.sides[back][-1],punto)
                )

        # Altura en el centro de cada celda con relieve y sus vecinas.
        centros = {
            300:0,306:60,307:120,309:60,310:0,
            312:0,334:60,335:120,336:60,337:0,
            338:60,339:120,340:60,308:0,
            301:0,302:0,303:0
        }
        for tag,z in centros.items():
            top,bottom,left,right = EXPECTED[tag]
            punto = ((left+right)//2,(top+bottom)//2)
            self.assertEqual(altura(self.sector_at(*punto),punto),z)

    def test_anillos_e_impulsores(self):
        planos = {
            self.sides[front if special==700 else back][-1]
            for a,b,flags,special,tag,front,back in self.lines if special
        }

        def en_la_pista(x,y):
            sector = self.sectors[self.sector_at(x,y)]
            self.assertEqual(sector[2].rstrip(b"\0"),MUNDO[sector[-1]][1])
            return sector[-1]

        # Cada impulsor apunta hacia la celda siguiente y va en suelo plano.
        impulsores = self.things[-3:]
        self.assertEqual([t[3:] for t in impulsores],[(545,0)]*3)
        rumbos = {90:(0,1),270:(0,-1)}

        for x,y,angulo,kind,flags in impulsores:
            tag = en_la_pista(x,y)
            self.assertNotIn(self.sector_at(x,y),planos)
            ruta = ORDER if tag in ORDER else FORK
            dx,dy = rumbos[angulo]
            self.assertEqual(
                self.tag_at(x+dx*896,y+dy*896),ruta[ruta.index(tag)+1]
            )

        self.assertEqual(
            [self.tag_at(t[0],t[1]) for t in impulsores],[313,337,327]
        )

        lua = (ROOT/"Lua/main.lua").read_text()
        bloque = lua.split("-- === MAPA2: ANILLOS ===",1)[1]
        bloque = bloque.split("-- === FIN ANILLOS MAPA2 ===",1)[0]
        filas = re.findall(
            r"\{(-?\d+), (-?\d+), (\d+), (\d+)\},\s+-- (\d+)",bloque
        )
        self.assertEqual(len(filas),12)

        for fila in filas:
            x,y,dx,dy,tag = map(int,fila)
            for i in range(-2,3):
                self.assertEqual(en_la_pista(x+i*dx,y+i*dy),tag)

    def test_generated_art(self):
        result = subprocess.run(
            [sys.executable,
             str(ROOT/"Tools/generar_texturas_carreras.py"),
             "--check"],
            cwd=ROOT,capture_output=True,text=True
        )
        self.assertEqual(result.returncode,0,result.stdout+result.stderr)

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

        self.assertEqual(self.things[1:-3], module.decoraciones())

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
