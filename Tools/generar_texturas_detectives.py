from pathlib import Path
import struct
import zlib

OUT = Path(__file__).resolve().parents[1] / "Flats/FNPAVE.png"
SIZE = 64

def chunk(kind, data):
    return (
        struct.pack(">I", len(data)) + kind + data
        + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    )

rows = bytearray()

tones = [
    (172, 151, 115),
    (185, 162, 124),
    (163, 141, 108)
]

for y in range(SIZE):
    rows.append(0)

    for x in range(SIZE):
        row = y // 16
        shift = (row % 2) * 16
        u = (x + shift) % 32
        v = y % 16
        tile = ((x + shift) // 32) % 2
        noise = ((x * 17 + y * 31 + x*y*7) % 9) - 4

        if u == 0 or v == 0:
            color = (104, 92, 75)
        else:
            color = tones[(row + tile) % len(tones)]
            edge = 13 if u == 1 or v == 1 else (
                -14 if u == 31 or v == 15 else 0
            )
            color = tuple(
                max(0, min(255, c+edge+noise))
                for c in color
            )

        rows.extend(color)

png = (
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(rows, 9))
    + chunk(b"IEND", b"")
)

OUT.parent.mkdir(exist_ok=True)
OUT.write_bytes(png)

print(f"Textura generada: {OUT.name} ({SIZE}x{SIZE})")
