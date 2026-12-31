"""Aventura Clasica: plano, puertas, tarjetas y partida completa simulada."""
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
sys.path.insert(0, str(ROOT/"Tools"))
import generar_mapa_aventura as gen  # noqa: E402


class AventuraTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        datos = (ROOT/"Maps/MAP01.wad").read_bytes()
        _, total, indice = struct.unpack_from("<4sII", datos)
        partes = {}
        for i in range(total):
            pos, largo, nombre = struct.unpack_from("<II8s", datos, indice+16*i)
            partes[nombre.rstrip(b"\0").decode()] = datos[pos:pos+largo]
        bloques = {k: [] for k in
                   ("thing", "vertex", "sector", "linedef", "sidedef")}
        for tipo, cuerpo in re.findall(
                r"(\w+)\{(.*?)\}", partes["TEXTMAP"].decode()):
            bloques[tipo].append({
                k: v.strip('"') if v[0] == '"' else
                True if v == "true" else float(v)
                for k, v in re.findall(r'(\w+)=("[^"]*"|[^;]+);', cuerpo)})
        for tipo, lista in bloques.items():
            setattr(cls, tipo + "s", lista)

        z, p = partes["ZNODES"], 4
        def leer(formato):
            nonlocal p
            valores = struct.unpack_from("<" + formato, z, p)
            p += struct.calcsize("<" + formato)
            return valores
        cls.firma, cls.en_nodos = z[:4], leer("II")
        subsectores = leer(f"{leer('I')[0]}I")
        segs = [leer("IIIB") for _ in range(leer("I")[0])]
        cls.nodos = [leer("4i8h2I") for _ in range(leer("I")[0])]
        cls.sobra = len(z) - p
        cls.sector_de, i = [], 0
        for n in subsectores:
            _, _, linea, lado = segs[i]
            i += n
            cara = cls.linedefs[linea][("sidefront", "sideback")[lado]]
            cls.sector_de.append(cls.sectors[int(
                cls.sidedefs[int(cara)]["sector"])])
        cls.lua = (ROOT/"Lua/main.lua").read_text()

    def sector(self, x, y):
        """Baja por el BSP igual que lo hace el motor."""
        nodo = len(self.nodos)-1
        while not nodo & 0x80000000:
            n = self.nodos[nodo]
            lado = n[2]*(y*65536-n[1]) - n[3]*(x*65536-n[0])
            nodo = n[12] if lado <= 0 else n[13]
        return self.sector_de[nodo & 0x7fffffff]

    def tag(self, x, y):
        return int(self.sector(x, y)["id"])

    def centros(self):
        """(tag, checkpoint, x, y, grados) de las seis etapas de Lua."""
        bloque = self.lua.split("local fonoActividadesAventura = {", 1)[1]
        bloque = bloque.split("\n}\n", 1)[0]
        return [(int(t), None if c == "nil" else int(c), int(x), int(y), int(g))
                for t, c, x, y, g in re.findall(
                    r"sector = (\d+),\s+checkpoint = (\d+|nil),[^{]*"
                    r"\{ x = (-?\d+)(?: \* FRACUNIT)?, y = (-?\d+) \* FRACUNIT,"
                    r"\s+z = 0, angle = (-?\d+) \* ANG1", bloque)]

    def test_nodos_y_plano(self):
        self.assertEqual((self.firma, self.sobra), (b"XGL3", 0))
        self.assertEqual(self.en_nodos, (len(self.vertexs), 0))
        azar, borde = random.Random(7), gen.LIMITE + 50
        for _ in range(800):
            x, y = gen.polar(azar.uniform(0, 360), azar.uniform(0, borde - 5))
            # Muy cerca de un borde, el redondeo puede dar cualquiera.
            cerca = {gen.FIGURAS[gen.capa_en(x+dx, y+dy)][1:4]
                     for dx, dy in ((0, 0), (2, 0), (-2, 0), (0, 2), (0, -2))
                     if math.hypot(x+dx, y+dy) < borde}
            s = self.sector(x, y)
            self.assertIn((s["texturefloor"], int(s["heightfloor"]),
                           int(s["id"])), cerca)

    def test_la_meta_no_es_salida_del_motor(self):
        # Asi el mapa no cambia solo mientras se elige el premio.
        self.assertFalse([s for s in self.sectors if "special" in s])

    def test_mapa_cerrado(self):
        for linea in self.linedefs:
            a, b = (self.vertexs[int(linea[k])] for k in ("v1", "v2"))
            if "twosided" not in linea:
                for p in (a, b):        # solo el muro de afuera es ciego
                    self.assertGreater(math.hypot(p["x"], p["y"]),
                                       gen.LIMITE + 40)
                self.assertIn("blocking", linea)
                continue
            caras = [self.sectors[int(self.sidedefs[int(linea[k])]["sector"])]
                     for k in ("sidefront", "sideback")]
            pisa = [int(s["id"]) in gen.SE_PISA for s in caras]
            # Ni a la terraza ni al agua: se mira, pero no se puede caer.
            self.assertEqual("blocking" in linea, pisa[0] != pisa[1])
            if all(pisa):               # todo se sube caminando
                alturas = [s["heightfloor"] for s in caras]
                self.assertLessEqual(abs(alturas[0]-alturas[1]), 24)

    def test_recorrido(self):
        centros = self.centros()
        self.assertEqual([c[:2] for c in centros],
                         list(zip(gen.CLAROS, gen.SALIDAS + [None])))
        for i, (tag, salida, x, y, _) in enumerate(centros):
            self.assertEqual(self.tag(x, y), tag)
            if salida is None:
                continue
            _, _, x2, y2, _ = centros[i+1]
            visto = []
            for k in range(401):
                t = self.tag(x + k*(x2-x)/400, y + k*(y2-y)/400)
                if not visto or visto[-1] != t:
                    visto.append(t)
            self.assertEqual(visto, [tag, gen.PUERTAS[i], salida,
                                     centros[i+1][0]])
        _, _, x, y, _ = centros[-1]
        visto = []
        for k in range(401):
            t = self.tag(x*(1-k/400), y*(1-k/400))
            if not visto or visto[-1] != t:
                visto.append(t)
        self.assertEqual(visto, [160, 161, 168, 170])
        for nombre, tag in (("sectorPuente", 161), ("sectorMeta", 170)):
            self.assertIn(f"{nombre} = {tag},", self.lua)

    def test_tarjetas_dentro_del_claro(self):
        """Los dos dibujos caben, tambien cuando salen al otro lado."""
        for i, (tag, salida, x, y, grados) in enumerate(self.centros()):
            for giro in (0, 180):
                a = math.radians(grados + giro)
                for lado in (-72, 72):
                    px = x + 120*math.cos(a) - lado*math.sin(a)
                    py = y + 120*math.sin(a) + lado*math.cos(a)
                    for dx, dy in ((40, 0), (-40, 0), (0, 40), (0, -40)):
                        self.assertEqual(self.tag(px+dx, py+dy), tag)

    def test_partida_y_checkpoints(self):
        bloque = self.lua.split("local fonoMapaAventura = {", 1)[1]
        x = int(re.search(r"inicioX = (-?\d+)", bloque)[1])
        y = int(re.search(r"inicioY = (-?\d+)", bloque)[1])
        inicio = [t for t in self.things if t["type"] == 1]
        self.assertEqual([(t["x"], t["y"], t["angle"]) for t in inicio],
                         [(x, y, 90)])
        self.assertEqual(self.tag(x, y), 100)

        bloque = self.lua.split("local fonoCheckpointsMapa = {", 1)[1]
        puntos = re.findall(r"\sx = (-?\d+) \* FRACUNIT,\s+y = (-?\d+)",
                            bloque.split("\n}\n", 1)[0])
        self.assertEqual([self.tag(int(a), int(b)) for a, b in puntos],
                         gen.SALIDAS)

    def test_adornos_fuera_del_camino(self):
        for t in self.things:
            tag = self.tag(t["x"], t["y"])
            if t["type"] in (1, 300):
                self.assertIn(tag, gen.SE_PISA)
            else:
                self.assertIn(t["type"], (805, 807, 809, 1434))
                self.assertEqual(tag, gen.TERRAZA)

    def test_todo_es_de_srb2(self):
        nombres = {s["texturefloor"] for s in self.sectors}
        nombres |= {s["texturebottom"] for s in self.sidedefs
                    if "texturebottom" in s}
        self.assertEqual(nombres, {"OLDGFZF2", "GFZFLR01", "LWATER1",
                                   "WOODFLR4", "GFZBLOCK", "WOODWLL3"})

    def test_generador_al_dia(self):
        self.assertEqual(gen.crear_mapa(),
                         (ROOT/"Maps/MAP01.wad").read_bytes())

    @unittest.skipUnless(LUA, "Se necesita Lua 5.3 o 5.4")
    def test_partida_simulada(self):
        r = subprocess.run([LUA, "Tests/test_aventura_logic.lua"], cwd=ROOT,
                           text=True, capture_output=True)
        self.assertEqual(r.returncode, 0, r.stdout[-500:] + r.stderr)
        self.assertIn("OK aventura clasica", r.stdout)


if __name__ == "__main__":
    unittest.main()
