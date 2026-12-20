from pathlib import Path
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]

def png(path,p,scale=1,sprite=False):
    def chunk(k,d):
        return (
            struct.pack(">I",len(d))+k+d
            +struct.pack(">I",zlib.crc32(k+d)&0xffffffff)
        )

    w,h = len(p[0])*scale,len(p)*scale

    raw = b"".join(
        (b"\0"+b"".join(bytes(c)*scale for c in row))*scale
        for row in p
    )

    data = (
        b"\x89PNG\r\n\x1a\n"
        +chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,6,0,0,0))
    )

    if sprite:
        data += chunk(b"grAb",struct.pack(">ii",w//2,h))

    data += chunk(b"IDAT",zlib.compress(raw,9))
    data += chunk(b"IEND",b"")

    out = ROOT/path
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_bytes(data)

    print(f"{path}: {w}x{h}")

# ==================================
# 1. MUROS DE PIEDRA
# ==================================

p = []

for y in range(128):
    row = []

    for x in range(128):
        r = y//16
        u = (x+(r%2)*16)%32
        v = y%16
        n = (x*7+y*13+x*y)%9-4
        s = ((x+(r%2)*16)//32%4+r)%3*7

        base = (178+s,155+s,115+s)

        if y%64 in (0,1,2,3):
            c = (74+n,122+n,107+n)
        elif u == 0 or v == 0:
            c = (105,96,80)
        else:
            edge = 13 if u == 1 or v == 1 else (
                -12 if u == 31 or v == 15 else 0
            )

            c = tuple(a+edge+n for a in base)

        row.append((*c,255))

    p.append(row)

png("Textures/FNWALL.png",p)

# ==================================
# 2. SUELO DE LOS RINCONES
# ==================================

p = []

for y in range(64):
    row = []

    for x in range(64):
        n = (x*11+y*17+x*y*3)%9-4
        u,v = x%32,y%32

        if u == 0 or v == 0:
            c = (122,126,109)
        else:
            s = 7*((x//32+y//32)%2)
            c = (164+s+n,177+s+n,143+s+n)

        row.append((*c,255))

    p.append(row)

png("Flats/FNCOURT.png",p)

# ==================================
# 3. CARTEL DE BIENVENIDA
# ==================================

p = [[(0,0,0,0)]*78 for _ in range(46)]

def rect(x0,y0,x1,y1,c):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            p[y][x] = (*c,255)

rect(9,22,14,45,(105,66,38))
rect(63,22,68,45,(105,66,38))
rect(0,2,77,29,(97,67,38))
rect(2,4,75,27,(29,103,106))
rect(3,5,74,6,(237,193,84))
rect(3,25,74,26,(237,193,84))

font = {
"D":["11110","10001","10001","10001","10001","10001","11110"],
"E":["11111","10000","10000","11110","10000","10000","11111"],
"T":["11111","00100","00100","00100","00100","00100","00100"],
"C":["01111","10000","10000","10000","10000","10000","01111"],
"I":["11111","00100","00100","00100","00100","00100","11111"],
"V":["10001","10001","10001","10001","10001","01010","00100"],
"S":["01111","10000","10000","01110","00001","00001","11110"],
"O":["01110","10001","10001","10001","10001","10001","01110"],
"N":["10001","11001","11001","10101","10011","10011","10001"],
" ":["00000"]*7
}

def texto(s,y):
    start = (78-(len(s)*6-1))//2

    for i,ch in enumerate(s):
        for j,line in enumerate(font[ch]):
            for k,pix in enumerate(line):
                if pix == "1":
                    p[y+j][start+i*6+k] = (255,233,173,255)

texto("DETECTIVES",9)
texto("DE SONIDOS",17)

png("Sprites/FSGNA0.png",p,2,True)
