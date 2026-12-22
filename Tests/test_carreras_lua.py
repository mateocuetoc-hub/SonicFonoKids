"""Corre la simulacion Lua de la carrera junto a las demas pruebas."""
import shutil
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUA = shutil.which("lua5.4") or shutil.which("lua5.3")

class RaceLogicTests(unittest.TestCase):
    @unittest.skipUnless(LUA, "Falta Lua: sudo apt install lua5.4")
    def test_vueltas_y_checkpoints(self):
        result = subprocess.run(
            [LUA, "Tests/test_carreras_logic.lua"],
            cwd=ROOT, capture_output=True, text=True
        )
        self.assertEqual(
            result.returncode, 0, result.stdout+result.stderr
        )

if __name__ == "__main__":
    unittest.main()
