# Detectives de sonidos — MAPA1 (prototipo de geometría)

Mapa independiente del circuito MAPA0. Creado desde cero con Python y
sectores rectangulares convexos, en formato binario de SRB2 2.2. El nivel
reutiliza referencias a las texturas del motor ya presentes en MAPA0;
no incorpora assets del juego. MAPA1 es el slot 101 y se usa provisionalmente
(sin otros addons que ocupen ese slot).

Este paso permite probar aparición, movimiento, cámara y puerta cerrada.
No modifica Lua, no incluye aún pictogramas, evaluación oral, HUD de
misión ni lógica de apertura. La puerta es un sector con techo y piso a
altura cero: en una fase posterior deberá elevarse su techo a 320.

## Coordenadas de integración

| Sector/tag | Centro (unidades de mapa) | Uso previsto |
| --- | --- | --- |
| 200 | (0,-768) | Inicio, mirando hacia el norte |
| 201 | (-768,-768) | MANO |
| 202 | (768,-768) | PATO |
| 203 | (-768,768) | BARCO |
| 204 | (768,768) | MAPA |
| 205 | (0,0) | Plaza |
| 210 | (0,1280) | Puerta |
| 211 | (0,1792) | Celebración |

Cada rincón mide 768 × 768. Las cuatro posiciones están a la misma
distancia de la plaza, con suelo a nivel cero. No hay enemigos ni saltos.

## Generación y comprobaciones

    python3 Tools/generar_mapa_detectives.py
    python3 Tests/test_detectives_map.py
    python3 Tests/test_package.py
    bash build.sh

El empaquetado comprueba que el WAD versionado coincide con el generado.
MAPA0 conserva su proceso de renombrado y el mapa oficial MAP01 queda libre.
El test estático comprueba las referencias y cajas BSP, la continuidad
de los segmentos, la posición de los tags y conectividad con la puerta
cerrada o hipotéticamente abierta. No simula colisiones ni renderizado
reales; probar con SRB2 2.2.15 y el OpenGL del equipo.

En la consola de SRB2, con el mod cargado: `map MAPA1`.
Probar movimiento hacia los cuatro rincones (todavía sin objetos), regreso
a la plaza, bloqueo de la puerta norte y `map MAPA0` para comprobar que
el circuito anterior sigue cargando. No usar otros addons de mapas
durante la prueba para evitar colisiones de slot.
