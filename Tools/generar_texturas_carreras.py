#!/usr/bin/env python3
"""Texturas originales del parque MAPA2."""
import argparse
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def ruido(x,y):
    n = (x*374761393+y*668265263)&0xffffffff
    n = ((n^(n>>13))*1274126177)&0xffffffff
    return (n^(n>>16))&255

def tono(rgb,delta):
    return tuple(max(0,min(255,c+delta)) for c in rgb)

def pasto(x,y):
    color = tono(
        (74,158,53),
        ruido(x//4,y//4)%17-8
        + ruido(x//16,y//16)%13-6
    )

    if (x%8,y%8) in (
        (2,5),(3,4),(4,3),
        (4,4),(4,5),(5,4)
    ):
        color = tono(
            color,
            20 if ruido(x//8,y//8)%3 else -18
        )

    return color

def suelo(x,y,base):
    d = ruido(x//4,y//4)%13-6
    d += ruido(x,y)%7-3

    if ruido(x//2,y//2)%23==0:
        d -= 12

    return tono(base,d)

def meta(x,y):
    return (
        (235,233,208)
        if (x//16+y//16)%2==0
        else (53,61,58)
    )

def checkpoint(x,y):
    return (
        (38,145,159)
        if ((x+y)//16)%2==0
        else (180,230,211)
    )

def muro(x,y):
    fila = y//32
    desplazamiento = 32 if fila%2 else 0
    u = (x+desplazamiento)%64
    v = y%32

    if u<2 or v<2:
        return (108,75,46)

    base = (168,115,66)

    d = ruido(x//4,y//4)%17-8
    d += ruido((x+desplazamiento)//64,fila)%15-7

    if v<5 or u<5:
        d += 19
    elif v>28 or u>60:
        d -= 15

    return tono(base,d)

def png(size,pixel):
    def chunk(name,data):
        return (
            struct.pack(">I",len(data))
            + name + data
            + struct.pack(
                ">I",
                zlib.crc32(name+data)&0xffffffff
            )
        )

    raw = b"".join(
        b"\x00"+bytes(
            c for x in range(size)
            for c in pixel(x,y)
        )
        for y in range(size)
    )

    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(
            b"IHDR",
            struct.pack(">IIBBBBB",size,size,8,2,0,0,0)
        )
        + chunk(b"IDAT",zlib.compress(raw,9))
        + chunk(b"IEND",b"")
    )

def texturas():
    return {
        "Flats/FNGRASS.png": png(64,pasto),
        "Flats/FNTRACK.png": png(
            64,lambda x,y:suelo(x,y,(201,168,94))
        ),
        "Flats/FNALT.png": png(
            64,lambda x,y:suelo(x,y,(179,110,67))
        ),
        "Flats/FNMETA.png": png(64,meta),
        "Flats/FNCPMARK.png": png(64,checkpoint),
        "Textures/FNPKWALL.png": png(128,muro),
    }

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    args = parser.parse_args()

    for name,data in texturas().items():
        p = ROOT/name

        if args.check:
            if not p.is_file() or p.read_bytes()!=data:
                raise SystemExit("Textura ausente o distinta: "+name)
        else:
            p.parent.mkdir(parents=True,exist_ok=True)
            p.write_bytes(data)

    print(
        "6 texturas MAPA2 verificadas."
        if args.check else
        "6 texturas MAPA2 generadas."
    )

if __name__=="__main__":
    main()
