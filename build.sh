#!/bin/bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
PK3_PATH="${FONO_PK3_PATH:-$(dirname "$ROOT_DIR")/SonicFonoKids.pk3}"
ADDONS_DIR="${FONO_ADDONS_DIR:-$HOME/.var/app/org.srb2.SRB2/.srb2/addons}"
BUILD_DIR=""
ADDON_TEMP=""

cleanup() {
    if [[ -n "$BUILD_DIR" ]]; then rm -rf -- "$BUILD_DIR"; fi
    if [[ -n "$ADDON_TEMP" ]]; then rm -f -- "$ADDON_TEMP"; fi
}
trap cleanup EXIT

cd "$ROOT_DIR"

for tool in python3 zip; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Error: falta $tool para compilar el addon." >&2
        exit 1
    fi
done

mapfile -t LUA_FILES < <(find Lua -type f -name '*.lua' -print)

if [[ "${#LUA_FILES[@]}" -ne 1 || "${LUA_FILES[0]}" != "Lua/main.lua" ]]; then
    echo "Error: Lua/ debe contener solamente Lua/main.lua."
    echo "Mueve los respaldos a Backups/ antes de compilar."
    printf 'Archivo detectado: %s\n' "${LUA_FILES[@]:-ninguno}"
    exit 1
fi

echo "Generando SonicFonoKids.pk3..."
# Preparar todo antes de reemplazar el ultimo paquete que funcionaba.
mkdir -p "$(dirname "$PK3_PATH")"
BUILD_DIR="$(mktemp -d "$(dirname "$PK3_PATH")/.fono-build.XXXXXX")"
mkdir -p "$BUILD_DIR/Maps"
BUILD_PK3="$BUILD_DIR/SonicFonoKids.pk3"

# La Aventura Clasica se genera con el marcador MAP01. Durante la
# compilacion se cambia solo ese marcador a MAPA0 para dejar libre
# Greenflower Zone Act 1, que se usa como premio de juego libre.
python3 Tools/generar_mapa_aventura.py --check Maps/MAP01.wad
python3 Tools/renombrar_mapa_wad.py \
    Maps/MAP01.wad \
    "$BUILD_DIR/Maps/MAPA0.wad" \
    MAP01 \
    MAPA0

# Add the original Detectives prototype without changing MAPA0.
python3 Tools/generar_mapa_detectives.py --check Maps/MAPA1.wad
cp -- Maps/MAPA1.wad "$BUILD_DIR/Maps/MAPA1.wad"

# Check the racing prototype before replacing any previously valid package.
python3 Tools/generar_mapa_carreras.py --check Maps/MAPA2.wad
python3 Tools/generar_texturas_carreras.py --check
cp -- Maps/MAPA2.wad "$BUILD_DIR/Maps/MAPA2.wad"
test -s SOC/mapa2.soc

# MAPA3: El Rio de las Silabas.
python3 Tools/generar_mapa_silabas.py --check Maps/MAPA3.wad
python3 Tools/generar_recursos_silabas.py --check
cp -- Maps/MAPA3.wad "$BUILD_DIR/Maps/MAPA3.wad"
test -s SOC/mapa3.soc

# MAPA4: la isla que une las actividades.
python3 Tools/generar_mapa_isla.py --check Maps/MAPA4.wad
python3 Tools/generar_recursos_isla.py --check
cp -- Maps/MAPA4.wad "$BUILD_DIR/Maps/MAPA4.wad"
test -s SOC/mapa4.soc
test -s Music/O_FNK01.ogg

test -f Flats/FNPAVE.png
test -f Flats/FNPATH.png
test -f Flats/FNCOURT.png
test -f Textures/FNWALL.png
zip -qr "$BUILD_PK3" Lua SOC Sprites Sounds Music Flats Textures

python3 - "$BUILD_PK3" <<'PY'
import sys
import zipfile
from pathlib import Path

carpeta = Path("Skins/JunioVisual")
if not (carpeta / "S_SKIN").is_file():
    raise SystemExit("Error: falta Skins/JunioVisual/S_SKIN.")

archivos = sorted(
    (p for p in carpeta.rglob("*") if p.is_file()),
    key=lambda p: (
        p.parent.as_posix(),
        p.name not in ("S_SKIN", "S_SUPER"),
        p.name,
    ),
)

with zipfile.ZipFile(sys.argv[1], "a", zipfile.ZIP_DEFLATED) as paquete:
    for archivo in archivos:
        paquete.write(archivo, archivo.as_posix())

print(f"Junio visual: {len(archivos)} archivos incluidos.")
PY

(
    cd "$BUILD_DIR"
    zip -qr "$BUILD_PK3" Maps/MAPA0.wad Maps/MAPA1.wad Maps/MAPA2.wad Maps/MAPA3.wad \
        Maps/MAPA4.wad
)

python3 - "$BUILD_PK3" <<'PY'
import sys
import zipfile
with zipfile.ZipFile(sys.argv[1]) as package:
    corrupt = package.testzip()
    if corrupt is not None:
        raise SystemExit("Error: archivo corrupto en el PK3: " + corrupt)
PY
mv -f -- "$BUILD_PK3" "$PK3_PATH"

mkdir -p "$ADDONS_DIR"
ADDON_TEMP="$(mktemp "$ADDONS_DIR/.SonicFonoKids.XXXXXX")"
cp -- "$PK3_PATH" "$ADDON_TEMP"
chmod 644 "$ADDON_TEMP"
mv -f -- "$ADDON_TEMP" "$ADDONS_DIR/SonicFonoKids.pk3"
ADDON_TEMP=""

echo "Listo."
echo "PK3 creado en: $PK3_PATH"
echo "Copiado a: $ADDONS_DIR/SonicFonoKids.pk3"
