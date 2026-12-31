"""Mecanicas de Junio Sonic: logica, sonidos y creditos."""
import re
import shutil
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUA = shutil.which("lua5.4") or shutil.which("lua5.3")


class JunioTests(unittest.TestCase):
    @unittest.skipUnless(LUA, "Se necesita Lua 5.3 o 5.4")
    def test_mecanicas(self):
        r = subprocess.run([LUA, "Tests/test_junio_logic.lua"], cwd=ROOT,
                           text=True, capture_output=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("OK junio sonic", r.stdout)

    def test_sonidos_y_personaje(self):
        lua = (ROOT/"Lua/main.lua").read_text()
        bloque = lua.split("-- === JUNIO SONIC ===", 1)[1]
        nombres = re.findall(r'"sfx_(\w+)"', bloque)
        self.assertEqual(len(nombres), 2)
        for sonido in map(str.upper, nombres):
            datos = (ROOT/f"Sounds/DS{sonido}.ogg").read_bytes()
            self.assertEqual(datos[:4], b"OggS", sonido)
        skin = (ROOT/"Skins/JunioVisual/S_SKIN").read_text()
        self.assertIn("name = fonojunio", skin)
        self.assertIn('SKIN = "fonojunio"', bloque)

    def test_creditos(self):
        creditos = (ROOT/"README.md").read_text()
        for autor in ("TrippleJaz", "MotorRoach", "Lach", "HellHawkX",
                      "Tatsuru", "MotdSpork"):
            self.assertIn(autor, creditos)


if __name__ == "__main__":
    unittest.main()
