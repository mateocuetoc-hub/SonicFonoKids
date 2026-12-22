"""Revisa que cada palabra tenga su dibujo y que todos midan lo mismo."""
import re
import struct
import unittest
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CUADROS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"


def tarjeta(path):
    """Bordes de la parte opaca de un PNG RGBA: izq, arriba, der, abajo."""
    data = path.read_bytes()
    ancho,alto,bits,color = struct.unpack_from(">IIBB",data,16)
    assert (ancho,alto,bits,color) == (96,96,8,6), path.name
    pos,comprimido = 8,b""

    while pos < len(data):
        largo,tipo = struct.unpack_from(">I4s",data,pos)
        if tipo == b"IDAT":
            comprimido += data[pos+8:pos+8+largo]
        pos += largo+12

    crudo,paso = zlib.decompress(comprimido),ancho*4
    previa,opacos = bytearray(paso),[]

    for y in range(alto):
        inicio = y*(paso+1)
        filtro = crudo[inicio]
        fila = bytearray(crudo[inicio+1:inicio+1+paso])

        for i in range(paso):
            a = fila[i-4] if i >= 4 else 0
            b,c = previa[i],previa[i-4] if i >= 4 else 0
            p = a+b-c
            paeth = min((abs(p-a),0,a),(abs(p-b),1,b),(abs(p-c),2,c))[2]
            fila[i] = (fila[i]+(0,a,b,(a+b)//2,paeth)[filtro]) & 255

        opacos += [(x,y) for x in range(ancho) if fila[x*4+3] > 128]
        previa = fila

    xs,ys = zip(*opacos)
    return min(xs),min(ys),max(xs)+1,max(ys)+1


class PictogramTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        lua = (ROOT/"Lua/main.lua").read_text()
        bloque = lua.split("local fonoSpriteFrames = {",1)[1].split("\n}",1)[0]
        cls.cuadros = {
            palabra: CUADROS[int(c)] if c.isdigit() else c
            for palabra,c in re.findall(
                r"^    (\w+) = ([A-Z]|\d+)\b",bloque,re.M)
        }
        estados = lua.split("\nfonoSpriteStates = {",1)[1].split("\n}",1)[0]
        cls.estados = set(re.findall(r"^    (\w+) = S_FONO_",estados,re.M))
        rondas = lua.split("detectives.rondas = {",1)[1].split("\n}",1)[0]
        cls.detectives = set(re.findall(r'palabra = "(\w+)"',rondas))

    def test_cada_palabra_tiene_dibujo(self):
        self.assertEqual(len(self.cuadros),30)
        self.assertEqual(len(set(self.cuadros.values())),30)
        self.assertEqual(set(self.cuadros),self.estados)
        self.assertLessEqual(self.detectives,set(self.cuadros))
        self.assertNotIn("bala",self.detectives)

        # SRB2 no acepta huecos entre los cuadros de un mismo sprite.
        archivos = {p.name for p in (ROOT/"Sprites").glob("FONI*.png")}
        self.assertEqual(
            archivos,{f"FONI{c}0.png" for c in CUADROS[:32]}
        )

    def test_todas_las_tarjetas_miden_igual(self):
        for path in sorted((ROOT/"Sprites").glob("FONI*.png")):
            with self.subTest(path.name):
                self.assertEqual(tarjeta(path),(4,2,92,94))


if __name__ == "__main__":
    unittest.main()
