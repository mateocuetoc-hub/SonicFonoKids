"""MAPA3: geometria del rio, empaquetado de recursos y conteo del tambor."""
import math
import random
import re
import shutil
import struct
import subprocess
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUA = shutil.which("lua5.4") or shutil.which("lua5.3")


def leer_mapa():
    datos = (ROOT/"Maps/MAPA3.wad").read_bytes()
    _,total,indice = struct.unpack_from("<4sII",datos)
    partes = {}
    for i in range(total):
        pos,largo,nombre = struct.unpack_from("<II8s",datos,indice+16*i)
        partes[nombre.rstrip(b"\0").decode()] = datos[pos:pos+largo]
    return partes


class RioTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        partes = leer_mapa()

        def filas(nombre,formato):
            return list(struct.iter_unpack(formato,partes[nombre]))

        cls.partes = partes
        cls.vertices = filas("VERTEXES","<hh")
        cls.lineas = filas("LINEDEFS","<7H")
        cls.lados = filas("SIDEDEFS","<hh8s8s8sH")
        cls.segs = filas("SEGS","<6H")
        cls.sub = filas("SSECTORS","<2H")
        cls.nodos = filas("NODES","<12h2H")
        cls.sectores = filas("SECTORS","<hh8s8shhh")
        cls.cosas = filas("THINGS","<5h")

    def tag_en(self,x,y):
        """Baja por el BSP igual que lo hace el motor."""
        nodo = len(self.nodos)-1
        while not nodo & 0x8000:
            n = self.nodos[nodo]
            lado = n[2]*(y-n[1]) - n[3]*(x-n[0])
            nodo = n[12] if lado <= 0 else n[13]
        return self.sectores[nodo & 0x7fff][6]

    def test_estructura(self):
        self.assertEqual(next(iter(self.partes)),"MAPA3")
        self.assertEqual(len(self.sub),len(self.sectores))
        self.assertEqual(len(self.nodos),len(self.sectores)-1)
        tags = Counter(s[6] for s in self.sectores)
        self.assertEqual((tags[400],tags[410],tags[421]),(1,2,1))
        self.assertEqual([tags[t] for t in range(411,417)],[1]*6)

        for total,primero in self.sub:
            segs = self.segs[primero:primero+total]
            puntos = [self.vertices[s[0]] for s in segs]

            # Cada sector cierra y es convexo, con el interior a la derecha.
            for seg,sig in zip(segs,segs[1:]+segs[:1]):
                self.assertEqual(seg[1],sig[0])
                a,b = self.vertices[seg[0]],self.vertices[seg[1]]
                for p in puntos:
                    self.assertLessEqual(
                        (b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0]),0
                    )

    def test_bsp_encuentra_cada_zona(self):
        azar = random.Random(3)
        for _ in range(4000):
            x,y = azar.randint(-767,767),azar.randint(-1279,1343)
            dx,dy = abs(x),min(abs(y+512),abs(y-1024))
            borde = max(dx/128,dy/128,(dx+dy)/181)
            if abs(borde-1) < .02 or dx == 128 or y % 96 == 0:
                continue
            esperado = ((400 if y<0 else 421) if borde<1 else 401 if y<0
                        else 420 if y>576
                        else 411+y//96 if dx<128 else 410)
            self.assertEqual(self.tag_en(x,y),esperado,(x,y))

    def test_rio_cerrado_y_tambor_accesible(self):
        cerradas,paso = 0,set()
        for a,b,banderas,especial,tag,frente,atras in self.lineas:
            if atras == 0xffff:
                self.assertEqual(banderas,1)
                continue
            tags = {self.sectores[self.lados[s][5]][6] for s in (frente,atras)}
            self.assertEqual(banderas & 1,410 in tags)
            cerradas += 410 in tags
            if tags & set(range(411,417)) and not banderas & 1:
                paso.add(tuple(sorted(tags)))

        # Bordes del rio: las dos orillas y los costados del puente.
        self.assertEqual(cerradas,18)
        self.assertEqual(sorted(paso),[
            (401,411),(411,412),(412,413),(413,414),
            (414,415),(415,416),(416,420)
        ])

        pisos = {s[6]:s[0] for s in self.sectores}
        self.assertEqual(pisos,{
            400:24,421:24,401:0,420:0,
            **{t:-48 for t in range(410,417)}
        })

        (x,y,angulo,tipo,_), = self.cosas       # lo demas nace en Lua
        self.assertEqual((angulo,tipo,self.tag_en(x,y)),(90,1,401))

    def test_adornos_fuera_del_camino(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        bloque = lua.split("local adornos = {",1)[1].split("\n    }\n",1)[0]
        adornos = re.findall(
            r"\{MT_(\w+), (-?\d+), (-?\d+)\}",bloque)
        self.assertEqual(len(adornos),26)

        for tipo,*datos in adornos:
            x,y = map(int,datos)
            # Los arboles miden unos 100 a cada lado; lo demas, 48 o menos.
            ancho = 100 if tipo.endswith("TREE") else 48
            for lado in (-1,1):
                self.assertIn(self.tag_en(lado*x,y),(401,420),tipo)
            self.assertLess(x+48,768)
            # Nada estorba el camino ni tapa la campana (288, -288).
            self.assertGreater(x-ancho,128,tipo)
            self.assertGreater(math.dist((x,y),(288,-288)),250,tipo)

    def test_publico_en_su_orilla(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        def lista(nombre):
            texto = lua.split(f"local {nombre} = {{",1)[1].split("}}",1)[0]
            texto = texto.split("\n    }\n",1)[0]
            return [tuple(map(int,p)) for p in
                    re.findall(r"\{(\d+), (-?\d+)",texto)]
        for x,y in lista("lugares"):
            for lado in (-1,1):
                self.assertIn(self.tag_en(lado*x,y),(401,420))
            self.assertGreater(x,192)           # al lado, nunca al medio
        self.assertEqual(len(lista("peces")),3)
        for x,y in lista("peces"):
            for lado in (-1,1):
                self.assertEqual(self.tag_en(lado*x,y),410)

    def test_todo_es_de_srb2(self):
        """Ni pisos ni muros propios: solo los que trae el juego."""
        nombres = {n.rstrip(b"\0").decode() for s in self.sectores
                   for n in s[2:4]}
        nombres |= {n.rstrip(b"\0").decode() for l in self.lados
                    for n in l[2:5]}
        self.assertEqual({n for n in nombres if n.startswith("FN")},set())
        self.assertEqual({s[1] for s in self.sectores},{256})
        # Bosque de pocos colores: tres pisos y el agua, tres muros.
        self.assertEqual({s[2].rstrip(b"\0").decode() for s in self.sectores},
                         {"GFZFLR02","DIRT","ACZFLR20","LWATER1"})
        self.assertEqual(nombres & {"JNGWL08","JNGWD8","LFALL1"},
                         {"JNGWL08","JNGWD8","LFALL1"})

    def test_palabras_y_silabas(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        bloque = lua.split("local palabras = {",1)[1].split("\n    }\n",1)[0]
        niveles = bloque.split("\n        {\n")[1:]
        self.assertEqual(len(niveles),4)

        cuadros = lua.split("local fonoSpriteFrames = {",1)[1].split("\n}",1)[0]
        con_dibujo = set(re.findall(r"^    (\w+) = ",cuadros,re.M))
        vistas = []

        for silabas,nivel in enumerate(niveles,1):
            for fila in re.findall(r"\{(\"[^{}]+)\}",nivel):
                palabra,*partes = re.findall(r'"(\w+)"',fila)
                self.assertEqual(len(partes),silabas,palabra)
                self.assertEqual("".join(partes),palabra.upper())
                self.assertIn(palabra,con_dibujo)
                vistas.append(palabra)

        self.assertEqual((len(vistas),len(set(vistas))),(24,24))

    def test_generadores(self):
        for nombre in ("mapa","recursos"):
            r = subprocess.run(
                [sys.executable,"-B",f"Tools/generar_{nombre}_silabas.py",
                 "--check"],cwd=ROOT,capture_output=True,text=True)
            self.assertEqual(r.returncode,0,r.stderr)

    @unittest.skipUnless(LUA,"Falta Lua: sudo apt install lua5.4")
    def test_conteo_del_tambor(self):
        r = subprocess.run([LUA,"Tests/test_silabas_logic.lua"],
                           cwd=ROOT,capture_output=True,text=True)
        self.assertEqual(r.returncode,0,r.stdout+r.stderr)


if __name__ == "__main__":
    unittest.main()
