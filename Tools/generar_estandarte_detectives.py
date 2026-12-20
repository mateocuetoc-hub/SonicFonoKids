from pathlib import Path
import struct
import zlib

W, H, S = 48, 64, 2

colors = {
    ".": (0,0,0,0),
    "D": (39,45,65,255),
    "G": (214,157,51,255),
    "Y": (255,225,115,255),
    "T": (24,105,116,255),
    "L": (38,148,154,255),
}

pixels = [["."] * W for _ in range(H)]

def rect(x1, y1, x2, y2, c):
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1):
            pixels[y][x] = c

# Soporte dorado
rect(21,3,26,61,"D")
rect(22,5,24,59,"G")
rect(8,5,39,9,"D")
rect(9,6,38,8,"G")
rect(21,1,26,4,"Y")

# Tela
for y in range(10,45):
    inset = max(0, (y-31)//2)
    left, right = 10+inset, 37-inset

    rect(left,y,right,y,"D")

    if y < 44:
        rect(left+1,y,right-1,y,"T")
        if left+3 <= right-3:
            rect(left+3,y,right-3,y,"L")

rect(11,10,36,12,"G")

# Emblema dorado
for y in range(17,31):
    for x in range(16,32):
        dx = abs(x-23.5)
        dy = abs(y-23.5)

        if dx+dy <= 5 or (dx <= 1.5 and dy <= 7) or (dy <= 1.5 and dx <= 7):
            pixels[y][x] = "Y"

# Base
rect(16,60,31,63,"D")
rect(18,60,29,61,"G")

def chunk(kind, data):
    return (
        struct.pack(">I",len(data)) + kind + data
        + struct.pack(">I",zlib.crc32(kind+data)&0xffffffff)
    )

raw = b"".join(
    (b"\0" + b"".join(bytes(colors[c])*S for c in row))*S
    for row in pixels
)

w, h = W*S, H*S

png = (
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,6,0,0,0))
    + chunk(b"grAb",struct.pack(">ii",w//2,h))
    + chunk(b"IDAT",zlib.compress(raw,9))
    + chunk(b"IEND",b"")
)

out = Path(__file__).resolve().parents[1]/"Sprites/FBNRA0.png"
out.write_bytes(png)

print(f"Estandarte generado: {out.name} ({w}x{h})")
