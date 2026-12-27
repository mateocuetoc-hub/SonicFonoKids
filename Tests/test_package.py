"""Packaging integration: exact resources and preservation on failed builds."""
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[1]


class PackageTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix='fonokids-package-')
        self.folder = Path(self.temporary.name)
        self.repo = self.folder / 'repo'
        shutil.copytree(ROOT, self.repo, ignore=shutil.ignore_patterns('.git', '__pycache__'))
        self.pk3 = self.folder / 'SonicFonoKids.pk3'
        self.addons = self.folder / 'addons'
        self.addons.mkdir()
        self.env = dict(os.environ, FONO_PK3_PATH=str(self.pk3), FONO_ADDONS_DIR=str(self.addons))

    def tearDown(self):
        self.temporary.cleanup()

    def build(self):
        return subprocess.run(['bash', 'build.sh'], cwd=self.repo, env=self.env,
                              text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

    def test_resources_and_map_marker(self):
        result = self.build()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.pk3.read_bytes(), (self.addons / self.pk3.name).read_bytes())
        with zipfile.ZipFile(self.pk3) as package:
            self.assertIsNone(package.testzip())
            self.assertEqual([n for n in package.namelist() if n.endswith('.lua')], ['Lua/main.lua'])
            for directory in ['Lua', 'SOC', 'Sprites', 'Sounds', 'Music', 'Flats', 'Textures']:
                for source in (self.repo / directory).rglob('*'):
                    if source.is_file():
                        self.assertEqual(package.read(source.relative_to(self.repo).as_posix()), source.read_bytes())
            old = (self.repo / 'Maps/MAP01.wad').read_bytes()
            new = package.read('Maps/MAPA0.wad')
            count, offset = struct.unpack_from('<II', old, 4)
            expected = bytearray(old)
            changed = 0
            for index in range(count):
                position = offset + index * 16 + 8
                if old[position:position + 8] == b'MAP01\0\0\0':
                    expected[position:position + 8] = b'MAPA0\0\0\0'
                    changed += 1
            self.assertEqual(changed, 1)
            self.assertEqual(new, expected)
            self.assertNotIn('Maps/MAP01.wad', package.namelist())
            self.assertEqual(package.read('Maps/MAPA1.wad'),
                             (self.repo / 'Maps/MAPA1.wad').read_bytes())
            self.assertEqual(package.read('SOC/mapa1.soc'),
                             (self.repo / 'SOC/mapa1.soc').read_bytes())
            race = package.read('Maps/MAPA2.wad')
            self.assertEqual(race, (self.repo / 'Maps/MAPA2.wad').read_bytes())
            magic, count, offset = struct.unpack_from('<4sII', race)
            self.assertEqual(magic, b'PWAD')
            _, marker_size, marker = struct.unpack_from('<II8s', race, offset)
            self.assertEqual((marker_size, marker), (0, b'MAPA2\0\0\0'))
            self.assertEqual(count, 9)
            self.assertEqual({n for n in package.namelist() if n.startswith('Maps/') and n.endswith('.wad')},
                             {'Maps/MAPA0.wad', 'Maps/MAPA1.wad', 'Maps/MAPA2.wad',
                              'Maps/MAPA3.wad', 'Maps/MAPA4.wad'})
            race_soc = package.read('SOC/mapa2.soc')
            self.assertEqual(race_soc, (self.repo / 'SOC/mapa2.soc').read_bytes())
            self.assertIn(b'LEVEL A2\n', race_soc)
            self.assertIn(b'MUSIC = FNK01\n', race_soc)
            self.assertIn(b'TYPEOFLEVEL = SINGLEPLAYER\n', race_soc)
            self.assertIn('Music/O_FNK01.ogg', package.namelist())
            self.assertFalse(any(n.startswith('Tests/') for n in package.namelist()))
        self.assertEqual(list(self.folder.glob('.fono-build.*')), [])
        self.assertEqual(list(self.addons.glob('.SonicFonoKids.*')), [])

    def test_failed_map_build_keeps_previous_package(self):
        self.pk3.write_bytes(b'previous-pk3')
        (self.addons / self.pk3.name).write_bytes(b'previous-addon')
        (self.repo / 'Maps/MAP01.wad').write_bytes(b'invalid-wad')
        self.assertNotEqual(self.build().returncode, 0)
        self.assertEqual(self.pk3.read_bytes(), b'previous-pk3')
        self.assertEqual((self.addons / self.pk3.name).read_bytes(), b'previous-addon')
        self.assertEqual(list(self.folder.glob('.fono-build.*')), [])

    def test_failed_detectives_map_keeps_previous_package(self):
        self.pk3.write_bytes(b'previous-pk3')
        (self.addons / self.pk3.name).write_bytes(b'previous-addon')
        (self.repo / 'Maps/MAPA1.wad').write_bytes(b'invalid-wad')
        result = self.build()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.pk3.read_bytes(), b'previous-pk3')
        self.assertEqual((self.addons / self.pk3.name).read_bytes(), b'previous-addon')

    def test_failed_race_wad_generator_or_soc_keeps_previous_package(self):
        failures = {
            'Maps/MAPA2.wad': b'invalid-wad',
            'Maps/MAPA3.wad': b'invalid-wad',
            'Maps/MAPA4.wad': b'invalid-wad',
            'Tools/generar_mapa_carreras.py': b'raise SystemExit(1)\n',
            'SOC/mapa2.soc': b'',
            'Flats/FNGRASS.png': b'invalid-texture',
        }
        for rel, bad in failures.items():
            with self.subTest(resource=rel):
                path = self.repo / rel
                original = path.read_bytes()
                self.pk3.write_bytes(b'previous-pk3')
                (self.addons / self.pk3.name).write_bytes(b'previous-addon')
                try:
                    path.write_bytes(bad)
                    result = self.build()
                    self.assertNotEqual(result.returncode, 0, result.stdout)
                    self.assertEqual(self.pk3.read_bytes(), b'previous-pk3')
                    self.assertEqual((self.addons / self.pk3.name).read_bytes(), b'previous-addon')
                    self.assertEqual(list(self.folder.glob('.fono-build.*')), [])
                    self.assertEqual(list(self.addons.glob('.SonicFonoKids.*')), [])
                finally:
                    path.write_bytes(original)

    def test_reject_duplicate_lua_without_replacing_package(self):
        self.pk3.write_bytes(b'previous-pk3')
        (self.repo / 'Lua/backup.lua').write_text('print("backup")')
        result = self.build()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('solamente Lua/main.lua', result.stdout)
        self.assertEqual(self.pk3.read_bytes(), b'previous-pk3')


if __name__ == '__main__':
    unittest.main()
