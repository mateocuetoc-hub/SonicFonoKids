"""MAPA4: terreno, agua, portal y viaje de ida y vuelta de la isla."""
import math
import random
import re
import shutil
import struct
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUA = shutil.which("lua5.4") or shutil.which("lua5.3")
MAR, TIERRA, PILAR, AGUA, BORDE = -24, 500, 580, 590, 599
MIRADOR, TOBOGAN, GRADA = 561, 562, 563
PILETA, BROCAL, COLUMNA, JARDIN, CASA = 511, 512, 513, 514, 515


class IslaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        datos = (ROOT/"Maps/MAPA4.wad").read_bytes()
        _, total, indice = struct.unpack_from("<4sII", datos)
        cls.partes = {}
        for i in range(total):
            pos, largo, nombre = struct.unpack_from("<II8s", datos, indice+16*i)
            cls.partes[nombre.rstrip(b"\0").decode()] = datos[pos:pos+largo]

        bloques = {k: [] for k in
                   ("thing", "vertex", "sector", "linedef", "sidedef")}
        for tipo, cuerpo in re.findall(
                r"(\w+)\{(.*?)\}", cls.partes["TEXTMAP"].decode()):
            bloques[tipo].append({
                k: v.strip('"') if v[0] == '"' else
                True if v == "true" else float(v)
                for k, v in re.findall(r'(\w+)=("[^"]*"|[^;]+);', cuerpo)})
        for tipo, lista in bloques.items():
            setattr(cls, tipo + "s", lista)

        z, p = cls.partes["ZNODES"], 4
        def leer(formato):
            nonlocal p
            valores = struct.unpack_from("<" + formato, z, p)
            p += struct.calcsize("<" + formato)
            return valores
        cls.firma, cls.en_nodos = z[:4], leer("II")
        cls.sub = leer(f"{leer('I')[0]}I")
        cls.segs = [leer("IIIB") for _ in range(leer("I")[0])]
        cls.nodos = [leer("12h2I") for _ in range(leer("I")[0])]
        cls.sobra = len(z) - p

        cls.sector_de, cls.forma, i = [], [], 0
        for n in cls.sub:
            grupo = cls.segs[i:i+n]
            i += n
            cls.forma.append([
                (cls.vertexs[s[0]]["x"], cls.vertexs[s[0]]["y"])
                for s in grupo])
            _, _, linea, lado = grupo[0]
            cara = cls.linedefs[linea][("sidefront", "sideback")[lado]]
            cls.sector_de.append(int(cls.sidedefs[int(cara)]["sector"]))

    def pieza(self, x, y):
        """Baja por el BSP igual que lo hace el motor."""
        nodo = len(self.nodos)-1
        while not nodo & 0x80000000:
            n = self.nodos[nodo]
            nodo = n[12] if n[2]*(y-n[1]) - n[3]*(x-n[0]) <= 0 else n[13]
        return nodo & 0x7fffffff

    def altura(self, sector, x, y):
        s = self.sectors[sector]
        if "floorplane_a" not in s:
            return s["heightfloor"]
        return -(s["floorplane_a"]*x + s["floorplane_b"]*y + s["floorplane_d"])

    def en(self, x, y):
        sector = self.sector_de[self.pieza(x, y)]
        return self.sectors[sector]["id"], self.altura(sector, x, y)

    def test_estructura(self):
        self.assertEqual(list(self.partes),
                         ["MAPA4", "TEXTMAP", "ZNODES", "ENDMAP"])
        self.assertEqual((self.firma, self.sobra), (b"XGL2", 0))
        self.assertEqual(self.en_nodos, (len(self.vertexs), 0))
        self.assertEqual(sum(self.sub), len(self.segs))
        self.assertEqual(len(self.nodos), len(self.sub)-1)

        area = 0
        for puntos in self.forma:
            for a, b in zip(puntos, puntos[1:] + puntos[:1]):
                area += (b[0]-a[0])*(a[1]+b[1])/2
                for p in puntos:       # convexo, con el interior a la derecha
                    self.assertLessEqual((b[0]-a[0])*(p[1]-a[1])
                                         - (b[1]-a[1])*(p[0]-a[0]), 0)
        self.assertEqual(area, 10240*9216)      # sin huecos ni traslapes

    def test_bsp_llega_a_la_pieza_correcta(self):
        azar = random.Random(4)
        for _ in range(3000):
            x, y = azar.uniform(-5119, 5119), azar.uniform(-4607, 4607)
            puntos = self.forma[self.pieza(x, y)]
            for a, b in zip(puntos, puntos[1:] + puntos[:1]):
                self.assertLess((b[0]-a[0])*(y-a[1])
                                - (b[1]-a[1])*(x-a[0]), 1, (x, y))

    def test_pendientes_no_resbalan(self):
        for s in self.sectors:
            pendiente = math.hypot(s.get("floorplane_a", 0),
                                   s.get("floorplane_b", 0))
            if s["id"] == TOBOGAN:      # aqui si queremos resbalar
                self.assertAlmostEqual(pendiente, 1/3, places=5)
            elif s["id"] == CASA:       # el techo
                self.assertEqual(pendiente, 1)
            else:
                self.assertLess(pendiente, 0.25)

    def test_escalones_se_suben_caminando(self):
        """Sin grietas, y todo desnivel mide 24 o menos, salvo lo que se salta."""
        for linea in self.linedefs:
            if "sideback" not in linea:
                self.assertEqual((linea["special"], linea["blocking"]),
                                 (41, True))
                continue
            dos = [int(self.sidedefs[int(linea[k])]["sector"])
                   for k in ("sidefront", "sideback")]
            tags = {self.sectors[s]["id"] for s in dos}
            self.assertEqual("blocking" in linea, tags == {AGUA, BORDE})
            if tags & {PILAR, MIRADOR, TOBOGAN, GRADA, COLUMNA, CASA}:
                continue
            for v in ("v1", "v2"):
                p = self.vertexs[int(linea[v])]
                a, b = (self.altura(s, p["x"], p["y"]) for s in dos)
                self.assertLess(abs(a-b), 24.01, (p, tags))
                if abs(a-b) > 0.01:
                    self.assertIn("texturebottom",
                                  self.sidedefs[int(linea["sidefront"])])

    def test_mirador(self):
        """La rampa y el tobogan calzan sin escalon; las gradas se saltan."""
        def alto(x, y):
            return self.en(x+.01, y+.01)[1]

        rampa = [(384, 1000), (384, 1030), (384, 2425), (384, 2440),
                 (250, 2560), (-250, 2560), (-260, 2560), (-260, 2400)]
        bajada = [(0, 1930), (0, 1915), (0, 775), (0, 760)]
        for (a, b) in zip(rampa[::2] + bajada[::2], rampa[1::2] + bajada[1::2]):
            if a != (250, 2560):
                self.assertLess(abs(alto(*a) - alto(*b)), 8, (a, b))
        self.assertLess(abs(alto(262, 2560) - alto(250, 2560)), 8)
        self.assertEqual((alto(384, 900), alto(0, 2000)), (48, 432))

        gradas = [alto(x, 2176) for x in (-1100, -960, -832, -704, -576, -448)]
        for a, b in zip(gradas, gradas[1:]):
            self.assertTrue(24 < b-a < 90, gradas)      # el salto llega a 95

    def test_anillos_en_tierra_firme(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        isla = lua.split("-- === MAPA4: ISLA FONOKIDS ===", 1)[1]
        bloque = isla.split("local anillos = {", 1)[1].split("\n    }\n", 1)[0]
        filas = [tuple(map(int, f)) for f in re.findall(
            r"\{(-?\d+), (-?\d+), (-?\d+), (-?\d+), (\d+)\}", bloque)]
        self.assertEqual(len(filas), 9)
        for x1, y1, x2, y2, n in filas:
            for i in range(n):
                x, y = x1+(x2-x1)*i/(n-1), y1+(y2-y1)*i/(n-1)
                self.assertIn(self.en(x+.5, y+.3)[0],
                              (530, 520, 540, 550, 561, 562, 563), (x, y))

    def test_lugares(self):
        lugares = {
            (0, 0): (COLUMNA, 104), (90, 0): (PILETA, 56),
            (0, -170): (BROCAL, 72), (0, -320): (510, 48),
            (540, 0): (JARDIN, 64), (0, -540): (550, 48),
            (890, 0): (CASA, 219), (640, -700): (CASA, 218), (1000, 1000): (540, None),
            (2304, 1280): (540, 104), (2560, 1280): (541, 104),
            (3008, 1280): (542, 120), (2912, 1120): (PILAR, 360),
            (0, -2240): (550, 24), (0, -2816): (552, 40),
            (-2432, -1024): (520, 48), (-3008, -1024): (522, 64),
            (160, -2720): (PILAR, 280), (-160, -2720): (PILAR, 280),
            (2560, 1000): (AGUA, 80), (4500, 0): (AGUA, MAR),
            (5000, 0): (BORDE, MAR), (-1500, -1800): (TIERRA, None),
            (-2304, 832): (530, 80), (-2688, 192): (532, 96),
            (-2688, 512): (533, 96), (-2688, 832): (534, 96),
            (-2688, 1152): (535, 96), (-2688, 1472): (536, 96),
            (-2592, 992): (PILAR, 336)}
        for (x, y), (tag, alto) in lugares.items():
            real = self.en(x+1, y+2)
            self.assertEqual(real[0], tag, (x, y))
            if alto is not None:
                self.assertAlmostEqual(real[1], alto, delta=0.6)

        inicio, = self.things
        self.assertEqual((inicio["x"], inicio["y"], inicio["type"]), (0, -320, 1))

        # Los tramos de cada arco completan el dibujo de 256, sin repetir.
        arcos = [("FNARCO", "y", 1280), ("FNARCOC", "x", 0),
                 ("FNARCOF", "y", -1024)]
        arcos += [("FNARCOB", "y", y) for y in (192, 512, 1152, 1472)]
        arcos += [("FNARCOR", "y", 832)]
        for dibujo, eje, centro in arcos:
            for lado in ("sidefront", "sideback"):
                tramos = []
                for l in self.linedefs:
                    cara = self.sidedefs[int(l[lado])] if lado in l else {}
                    if cara.get("texturemiddle") == dibujo:
                        a, b = (self.vertexs[int(l[v])][eje]
                                for v in ("v1", "v2"))
                        if abs((a+b)/2 - centro) < 128:
                            tramos.append((cara["offsetx"], abs(a-b)))
                fin = 0
                for inicio_tramo, largo in sorted(tramos):
                    self.assertEqual(inicio_tramo, fin)
                    fin += largo
                self.assertEqual(fin, 256, dibujo)

    def test_casitas(self):
        """Cada casita muestra su frente completo, con la puerta al medio."""
        muros = {}
        for l in self.linedefs:
            a, b = ((self.vertexs[int(l[v])]["x"], self.vertexs[int(l[v])]["y"])
                    for v in ("v1", "v2"))
            for lado in ("sidefront", "sideback"):
                cara = self.sidedefs[int(l[lado])] if lado in l else {}
                dibujo = cara.get("texturebottom", "")
                tag = self.sectors[int(cara["sector"])]["id"] if cara else CASA
                if dibujo.startswith("FNCASA") and tag != CASA:
                    muros.setdefault(dibujo, []).append(
                        (cara["offsetx"], math.dist(a, b)))
        for dibujo, ancho, caras in [("FNCASAL", 128, 8)] + [
                ("FNCASA" + letra, 256, 2) for letra in "ACDR"]:
            # Por fuera, los tramos cubren el dibujo entero en cada muro.
            cubierto = sorted(x for corrido, largo in muros[dibujo]
                              for x in range(int(corrido), int(corrido+largo)))
            self.assertEqual(cubierto, sorted(list(range(ancho))*caras))
        for s in self.sectors:
            if s["id"] == CASA:
                self.assertEqual(s["heightfloor"], 160)

    def test_adornos_fuera_del_camino(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        isla = lua.split("-- === MAPA4: ISLA FONOKIDS ===", 1)[1]
        bloque = isla.split("local adornos = {", 1)[1].split("\n    }\n", 1)[0]
        adornos = re.findall(r"\{MT_\w+, (-?\d+), (-?\d+),", bloque)
        self.assertEqual(len(adornos), 88)
        for x, y in adornos:
            x, y = int(x), int(y)
            tag, _ = self.en(x+.5, y+.3)
            self.assertIn(tag, (TIERRA, 510, MIRADOR), (x, y))

        # Los puntos de regreso estan en su camino, fuera del portal.
        regresos = re.findall(r"x = (-?\d+), y = (-?\d+), angulo", isla)
        self.assertEqual(
            [self.en(int(x)+1, int(y)+1)[0] for x, y in regresos],
            [540, 550, 520])
        for y in (192, 512, 832, 1152, 1472):   # el Bosque
            self.assertEqual(self.en(-2303, y+1)[0], 530)

    def test_animales_en_su_lugar(self):
        """Los del pasto viven en el pasto; las aves nunca bajan al agua."""
        lua = (ROOT/"Lua/main.lua").read_text()
        vida = lua.split("-- === VIDA DE LA ISLA ===", 1)[1]
        def lista(nombre):
            bloque = vida.split(f"local {nombre} = {{", 1)[1]
            return [(int(x), int(y)) for x, y in re.findall(
                r"(-?\d+), (-?\d+)\}", bloque.split("\n    }\n", 1)[0])]
        casas, sitios = lista("casas"), lista("sitios")
        self.assertEqual((len(casas), len(sitios)), (12, 22))
        for x, y in casas:
            self.assertEqual(self.en(x+.5, y+.3)[0], TIERRA, (x, y))
        for x, y in sitios:
            self.assertIn(self.en(x+.5, y+.3)[0],
                          (TIERRA, BROCAL, CASA, MIRADOR, 520, 530, 550), (x, y))

    def test_pisos_y_muros_del_juego(self):
        """Se usa lo que trae SRB2; propio, solo lo que el juego no tiene."""
        propios = {t for s in self.sectors for t in (s["texturefloor"],)
                   if t.startswith("FN")}
        self.assertEqual(propios, {"FNTOBO", "FNDRUM", "FNMETA", "FNPODIO"})
        muros = {t for s in self.sidedefs for t in (s.get("texturebottom"),)
                 if t and t.startswith("FN")}
        self.assertEqual(muros, {"FNDRSIDE", "FNCASAL", "FNCASAA", "FNCASAC",
                                 "FNCASAD", "FNCASAR"})

    def test_generadores(self):
        for nombre in ("mapa", "recursos"):
            r = subprocess.run(
                [sys.executable, "-B", f"Tools/generar_{nombre}_isla.py",
                 "--check"], cwd=ROOT, capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stderr)

    @unittest.skipUnless(LUA, "Falta Lua: sudo apt install lua5.4")
    def test_viaje_de_ida_y_vuelta(self):
        for nombre in ("isla", "vida"):
            r = subprocess.run([LUA, f"Tests/test_{nombre}_logic.lua"],
                               cwd=ROOT, capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_el_juego_parte_en_la_isla(self):
        for archivo in ("probar.sh", "run-opengl.sh"):
            orden = (ROOT/archivo).read_text()
            self.assertRegex(orden, r"-warp \"?(\$\{1:-)?MAPA4", archivo)


if __name__ == "__main__":
    unittest.main()
