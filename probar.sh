#!/usr/bin/env bash
# Prueba, compila y abre el juego. Uso: bash probar.sh [MAPA0 a MAPA4]
set -euo pipefail

cd "$(dirname "$0")"

python3 Tools/generar_mapa_carreras.py
python3 Tools/generar_mapa_silabas.py
python3 Tools/generar_mapa_isla.py
python3 -m unittest discover -s Tests
bash build.sh

exec flatpak run org.srb2.SRB2 \
    -opengl \
    -file "$HOME/.var/app/org.srb2.SRB2/.srb2/addons/SonicFonoKids.pk3" \
    -warp "${1:-MAPA0}" \
    +skin fonojunio
