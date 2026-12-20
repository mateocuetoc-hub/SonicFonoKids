from pathlib import Path
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]

def chunk(tag, data):
    return (
        struct.pack(">I", len(data)) + tag + data
        + struct.pack(">I", zlib.crc32(tag+data)&0xffffffff)
    )

def guardar(path, pixels, scale=1, sprite=False):
    h, w = len(pixels), len(pixels[0])

    raw = b"".join(
        (b"\0"+b"".join(bytes(c)*scale for c in row))*scale
        for row in pixels
    )

    W, H = w*scale, h*scale

    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB",W,H,8,6,0,0,0))
    )

    if sprite:
        png += chunk(b"grAb", struct.pack(">ii",W//2,H))

    png += chunk(b"IDAT",zlib.compress(raw,9))
    png += chunk(b"IEND",b"")

    out = ROOT/path
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_bytes(png)

    print(f"{path}: {W}x{H}")

def canvas(w,h):
    return [[(0,0,0,0) for _ in range(w)] for _ in range(h)]

def rect(p,x0,y0,x1,y1,c):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            p[y][x] = (*c,255)

def poly(p,puntos,c):
    for y in range(len(p)):
        for x in range(len(p[0])):
            inside = False

            for (ax,ay),(bx,by) in zip(
                puntos,puntos[1:]+puntos[:1]
            ):
                if (ay>y)!=(by>y) and x < (bx-ax)*(y-ay)/(by-ay)+ax:
                    inside = not inside

            if inside:
                p[y][x] = (*c,255)

def circle(p,cx,cy,r,c):
    for y in range(max(0,cy-r),min(len(p),cy+r+1)):
        for x in range(max(0,cx-r),min(len(p[0]),cx+r+1)):
            if (x-cx)**2+(y-cy)**2 <= r*r:
                p[y][x] = (*c,255)

# ==================================
# 1. CAMINOS DE TERRACOTA
# ==================================

p = canvas(64,64)

for y in range(64):
    for x in range(64):
        u,v = x%32,y%32
        shade = ((x//32+y//32)%2)*7
        n = (x*11+y*19+x*y*3)%7-3

        if u == 0 or v == 0:
            c = (114,79,60)
        else:
            edge = 10 if u == 1 or v == 1 else (
                -12 if u == 31 or v == 31 else 0
            )

            c = tuple(a+shade+edge+n for a in (186,125,88))

        p[y][x] = (*c,255)

guardar("Flats/FNPATH.png",p)

# ==================================
# 2. PALMERAS
# ==================================

p = canvas(48,64)

poly(p,[(19,64),(28,64),(26,42),(25,12),(20,12),(21,41)],(101,65,47))
poly(p,[(22,64),(26,64),(24,40),(23,13),(22,13),(23,40)],(170,111,63))

for y in range(24,61,7):
    rect(p,22,y,24,y+1,(111,72,48))

for pts,c in [
    ([(24,11),(19,5),(10,4),(1,12),(11,10),(19,13),(6,19),(1,31),(12,23),(24,16)],(38,111,68)),
    ([(23,12),(28,5),(39,4),(46,13),(36,10),(29,13),(43,20),(47,29),(34,23),(23,17)],(31,95,61)),
    ([(23,13),(16,0),(9,0),(13,8),(20,14),(8,14),(0,22),(16,20),(24,17)],(64,157,83)),
    ([(23,13),(30,0),(38,1),(33,8),(26,14),(40,14),(47,23),(32,20),(24,17)],(72,171,85)),
    ([(23,12),(17,17),(15,29),(22,24),(25,17),(28,25),(35,30),(32,17),(25,12)],(48,136,67)),
]:
    poly(p,pts,c)

circle(p,22,15,3,(120,76,43))
circle(p,27,16,3,(147,94,52))

guardar("Sprites/FPLMA0.png",p,3,True)

# ==================================
# 3. JARDINERAS
# ==================================

p = canvas(48,24)

poly(p,[(3,14),(45,14),(40,23),(8,23)],(140,77,55))
rect(p,3,13,44,15,(198,128,80))
rect(p,9,20,39,21,(170,96,60))

for cx,cy,r,c in [
    (9,10,4,(52,126,67)),
    (17,10,5,(61,154,78)),
    (24,8,6,(44,118,66)),
    (32,10,5,(61,154,78)),
    (39,10,4,(52,126,67))
]:
    circle(p,cx,cy,r,c)

for cx,cy,c in [
    (12,7,(255,213,84)),
    (23,4,(254,128,113)),
    (35,7,(255,228,150))
]:
    for dx,dy in [(-2,0),(2,0),(0,-2),(0,2)]:
        circle(p,cx+dx,cy+dy,2,c)

    circle(p,cx,cy,1,(255,245,183))

guardar("Sprites/FFLRA0.png",p,2,True)
