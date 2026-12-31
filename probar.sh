#!/usr/bin/env bash
# Prueba, compila y abre el juego en la isla (MAPA4).
# Para abrir otro mapa: bash probar.sh [MAPA0 a MAPA3]
set -euo pipefail

cd "$(dirname "$0")"

python3 Tools/generar_mapa_aventura.py
python3 Tools/generar_mapa_carreras.py
python3 Tools/generar_mapa_silabas.py
python3 Tools/generar_mapa_isla.py
python3 -m unittest discover -s Tests
bash build.sh

exec flatpak run org.srb2.SRB2 \
    -opengl \
    -file "$HOME/.var/app/org.srb2.SRB2/.srb2/addons/SonicFonoKids.pk3" \
    -warp "${1:-MAPA4}" \
    +skin fonojunio
