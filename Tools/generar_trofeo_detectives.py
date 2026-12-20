from pathlib import Path
import struct
import zlib

N, SCALE = 32, 3

C = {
    ".": (0, 0, 0, 0),
    "o": (103, 52, 22, 255),
    "g": (233, 158, 36, 255),
    "y": (255, 211, 74, 255),
    "h": (255, 244, 160, 255),
    "b": (37, 81, 106, 255),
    "d": (22, 47, 69, 255),
}

p = [["."] * N for _ in range(N)]

def rect(x1, y1, x2, y2, color):
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1):
            p[y][x] = color

# Asas
for x in (2, 21):
    rect(x, 5, x + 8, 15, "o")
    rect(x + 1, 6, x + 7, 14, "g")
    rect(x + 3, 8, x + 5, 12, ".")

# Copa dorada
for y in range(2, 21):
    inset = max(0, (y - 8) // 2)
    left, right = 5 + inset, 26 - inset
    rect(left, y, right, y, "o")
    if 2 < y < 20:
        rect(left + 1, y, right - 1, y, "g")
        rect(left + 2, y, min(left + 5, right - 1), y, "y")

rect(5, 2, 26, 3, "o")
rect(6, 3, 25, 3, "h")
rect(13, 20, 18, 25, "o")
rect(14, 20, 17, 24, "y")
rect(9, 25, 22, 26, "g")

# Base
rect(7, 27, 24, 31, "d")
rect(8, 28, 23, 29, "b")
rect(13, 29, 18, 29, "y")

# Destello
for dx, dy in [
    (0,-3),(0,-2),(0,-1),(-3,0),(-2,0),(-1,0),
    (0,0),(1,0),(2,0),(3,0),(0,1),(0,2),(0,3),
    (-1,-1),(1,-1),(-1,1),(1,1)
]:
    p[10+dy][15+dx] = "h"

def chunk(kind, data):
    return (
        struct.pack(">I", len(data)) + kind + data
        + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    )

size = N * SCALE
raw = bytearray()

for row in p:
    line = b"".join(bytes(C[c]) * SCALE for c in row)
    for _ in range(SCALE):
        raw.extend(b"\x00" + line)

png = (
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    + chunk(b"grAb", struct.pack(">ii", size//2, size))
    + chunk(b"IDAT", zlib.compress(raw, 9))
    + chunk(b"IEND", b"")
)

out = Path(__file__).resolve().parents[1] / "Sprites/FTRPA0.png"
out.parent.mkdir(exist_ok=True)
out.write_bytes(png)

print(f"Trofeo generado: {out.name} ({size}x{size})")
