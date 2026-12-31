# Sonic FonoKids

**Un mod educativo de Sonic Robo Blast 2 (SRB2) para jugar con los sonidos, las sílabas y las palabras.**

Sonic FonoKids es un proyecto estudiantil que une programación de videojuegos y Fonoaudiología. Está pensado para niños que juegan acompañados por una persona adulta. El juego parte en una isla, y desde ahí se entra caminando a tres actividades de lenguaje y a un circuito de carreras.

| | |
|---|---|
| Versión | `v0.0.13` experimental |
| Motor | Sonic Robo Blast 2.2.15 |
| Entorno | Linux con Flatpak |
| Estado | Prototipo educativo en desarrollo |

> [!IMPORTANT]
> Es un apoyo educativo. No diagnostica, no analiza la voz y no reemplaza a un profesional. Los reportes solo describen lo que pasó dentro del juego.

<!-- Captura pendiente: panorámica de la isla (MAPA4) -->

## Contenido

- [El juego](#el-juego)
- [Instalación](#instalación)
- [Cómo se juega](#cómo-se-juega)
- [Reportes y privacidad](#reportes-y-privacidad)
- [Cómo está hecho](#cómo-está-hecho)
- [Estado y próximos pasos](#estado-y-próximos-pasos)
- [Créditos](#créditos)

## El juego

| Lugar | Mapa | Qué se hace |
|---|---|---|
| Isla FonoKids | `MAPA4` | Pasear y elegir a qué jugar |
| Aventura Clásica | `MAPA0` | Reconocer con qué empieza una palabra y a qué categoría pertenece |
| Detectives de sonidos | `MAPA1` | Buscar los dibujos que empiezan con un sonido |
| Circuito Parque FonoKids | `MAPA2` | Correr y divertirse; también es un premio |
| El río de las sílabas | `MAPA3` | Separar palabras en sílabas saltando |

En todas las actividades vale la misma idea: **equivocarse no se castiga** y los premios no dependen de un puntaje perfecto.

### Isla FonoKids

Tiene una plaza con fuente, una feria, el Bosque de los Sonidos, animales y un mirador con tobogán. No hay reloj, puntaje ni vidas. Para entrar a una actividad hay que quedarse un segundo sobre su portal; pasar corriendo no cuenta. Al volver, el niño aparece frente al portal que usó.

### Aventura Clásica: la vuelta al cerro

Seis claros rodean una laguna y la meta espera en el cerro del centro. Las etapas son `MA`, `PA`, `BA`, animales, comidas y transportes.

En cada etapa aparecen dos dibujos y el niño toca uno. Después dice la palabra objetivo, el adulto registra cómo la dijo y aparece el siguiente par. Al completar la etapa se abre el paso a la próxima, sin importar cuántas respuestas fueron correctas. En la meta se elige un premio: juego libre, circuito de carreras o volver a la isla.

<!-- Captura pendiente: un claro con dos dibujos y el cerro al fondo (MAPA0) -->

### Detectives de sonidos

El Bosque de los Sonidos tiene una puerta para cada comienzo de palabra (`MA`, `PA`, `BA` y `ME`) y una quinta para el recorrido completo.

Hay cuatro dibujos repartidos por el jardín y se buscan los que empiezan con el sonido pedido. Aquí cuenta **el comienzo de la palabra**: por ejemplo, `BARCO` vale para `BA`. Al encontrarlos todos y registrar cómo se dijeron, se abre la puerta de la celebración y el menú final.

<!-- Captura pendiente: el jardín con los dibujos (MAPA1) -->

### Circuito Parque FonoKids

Una carrera individual de tres vueltas con cuenta regresiva, cronómetro, mejor vuelta, anillos e impulsores. La pista pasa por parque, selva, playa y jardín, y la ruta alternativa cruza la nieve. No tiene ejercicios ni registro oral: es para jugar.

<!-- Captura pendiente: la pista con el cronómetro (MAPA2) -->

### El río de las sílabas

Aparece un dibujo. El niño dice la palabra, salta sobre el tambor una vez por sílaba y toca la campana para confirmar. `PELOTA`, por ejemplo, son tres saltos: PE - LO - TA.

Si acierta, sale una piedra del puente; si no, escucha las sílabas y prueba de nuevo con la misma palabra. Con seis palabras se completa el puente y se cruza a celebrar. Las palabras salen de un banco de 24, van de una a cuatro sílabas y se ponen más largas de a poco. El juego cuenta los saltos, no evalúa la pronunciación.

<!-- Captura pendiente: tambor, campana y puente (MAPA3) -->

## Instalación

Guía para Linux Mint u otra distribución con APT.

**1. Instala las herramientas y SRB2**

```bash
sudo apt update
sudo apt install git python3 zip unzip flatpak lua5.4
flatpak install flathub org.srb2.SRB2
```

`lua5.4` solo se usa en las pruebas automáticas; el juego funciona sin él. El proyecto se desarrolla con SRB2 2.2.15.

**2. Descarga el proyecto**

```bash
git clone https://github.com/mateocuetoc-hub/SonicFonoKids.git
cd SonicFonoKids
```

**3. Prueba, compila y juega**

```bash
bash probar.sh
```

Ese comando genera los mapas, corre las pruebas, arma el PK3 y abre el juego en la isla. Para abrir otro mapa, agrega su nombre: `bash probar.sh MAPA2`.

Si solo quieres compilar y jugar, sin pruebas:

```bash
bash build.sh
bash run-opengl.sh
```

El PK3 queda junto a la carpeta del proyecto y también se copia a los addons de SRB2. No lo cargues otra vez desde el menú Addons, porque el lanzador ya lo hace.

## Cómo se juega

### Controles del niño

Se usan las teclas de movimiento, salto y giro configuradas en SRB2.

| Acción | Cómo |
|---|---|
| Elegir un dibujo | Tocarlo |
| Entrar a una actividad | Quedarse un segundo sobre el portal |
| Impulso en el aire | Saltar de nuevo durante el salto |
| Peelout | Quieto, mantener giro y soltar |
| Dash Mode | Correr rápido tres segundos seguidos |

Peelout y Dash Mode funcionan en la isla, el circuito y el juego libre. En la Aventura y Detectives el personaje se mueve como el Sonic normal, y en el Río solo corre y salta para que cada salto cuente bien.

### El papel del adulto

El adulto explica la consigna, acompaña y anota cómo se dijo cada palabra. Cuando el juego lo pide, aprieta una tecla con la consola cerrada:

| Tecla | Qué observó |
|---:|---|
| `1` | Correcta |
| `2` | Omisión: no la dijo o le faltó una parte |
| `3` | Sustitución: cambió un sonido por otro |
| `4` | Distorsión: se entiende, pero un sonido suena impreciso |
| `5` | Con ayuda: la dijo después de un modelo o apoyo |

Estos números **no son una nota**. Lo que el niño tocó y cómo lo dijo se guardan por separado.

### Comandos útiles

Se escriben en la consola de SRB2.

| Comando | Para qué sirve |
|---|---|
| `fonoisla` | Volver a la isla desde cualquier actividad |
| `fonomenu` | Abrir el menú del adulto con todas las actividades |
| `fonosesion Demo_002 5a0m` | Usar otro código y edad; escríbelo en la isla antes de entrar a Detectives |
| `fonoaventura Demo_002 5a0m` | Partir la Aventura con otro código y edad; se usa después de `fonomenu` |
| `fonotiempo 3` | Cambiar los minutos de juego libre, de 1 a 10 |
| `fonofinjuego` | Terminar antes el juego libre |

El juego libre dura cinco minutos. Una sola misión de Detectives entrega un quinto de ese tiempo; el recorrido completo lo entrega entero. La lista completa está en [Docs/comandos.md](Docs/comandos.md).

## Reportes y privacidad

La Aventura y Detectives registran intentos, aciertos, errores, ayudas y producción oral. El Río y el Circuito todavía no generan reportes.

| Comando | Qué muestra |
|---|---|
| `fonoresumen` | Resumen de la Aventura |
| `fonoreporte` | Reporte de la actividad actual |
| `fonoproducciones` | Registro oral de la actividad actual |
| `fonojson` | Datos de la actividad actual en JSON |
| `fonoultimojson` | Última misión de Detectives completada |
| `fonorecorridojson` | Todas las rondas del recorrido de Detectives |

En el menú final de Detectives, la tecla `J` también imprime los datos. Los resultados aparecen en la consola y no se guardan solos: hay que copiarlos antes de cerrar el juego.

Con el JSON de una actividad se puede crear un reporte de texto:

```bash
python3 Tools/generar_reporte.py Reports/sesion_demo.json
```

El generador todavía no desarrolla cada ronda del recorrido completo de Detectives.

**Cuidado con los datos:**

- usa códigos como `Demo_002`, nunca el nombre real de un niño;
- no anotes información sensible;
- no subas sesiones reales a este repositorio;
- el porcentaje de logro solo cuenta los dibujos tocados: no mide la pronunciación ni es un diagnóstico.

## Cómo está hecho

La lógica está en Lua, los niveles son mapas WAD con su configuración SOC, y todo se empaqueta en un PK3. Los mapas **se generan con Python**, sin editor gráfico: así cada cambio queda en el código, se puede revisar y se puede repetir.

| Ruta | Contenido |
|---|---|
| `Lua/main.lua` | Actividades, isla, carrera, HUD, reportes y personaje |
| `Maps/`, `SOC/` | Los cinco mapas y su configuración |
| `Tools/` | Generadores de mapas, recursos y reportes |
| `Tests/` | Pruebas automáticas |
| `Sprites/`, `Dibujos/` | Pictogramas y dibujos |
| `Skins/`, `Flats/`, `Textures/`, `Sounds/`, `Music/` | Personaje, pisos, muros y sonido |
| `Reports/`, `Docs/` | Sesión de ejemplo y documentación |
| `build.sh`, `probar.sh`, `run-opengl.sh` | Compilar, probar y jugar |

| Mapa | Archivo | Generador |
|---|---|---|
| `MAPA0` | `Maps/MAP01.wad` | `Tools/generar_mapa_aventura.py` |
| `MAPA1` | `Maps/MAPA1.wad` | `Tools/generar_mapa_detectives.py` |
| `MAPA2` | `Maps/MAPA2.wad` | `Tools/generar_mapa_carreras.py` |
| `MAPA3` | `Maps/MAPA3.wad` | `Tools/generar_mapa_silabas.py` |
| `MAPA4` | `Maps/MAPA4.wad` | `Tools/generar_mapa_isla.py` |

Al compilar, `MAP01` pasa a llamarse `MAPA0`. Así el primer nivel original de SRB2 queda libre para usarlo como premio. `build.sh` también revisa que cada mapa coincida con su generador, y solo reemplaza el paquete anterior si todo salió bien.

### Pruebas

```bash
python3 -m unittest discover -s Tests
```

Son 66 pruebas de mapas, recorridos, lógica, pictogramas, recursos y empaquetado. Sin Lua 5.3 o 5.4 se saltan cinco. Parte de la lógica se prueba en un motor simulado, así que **no reemplazan jugar**: el movimiento, la cámara, el sonido y los menús se revisan en SRB2.

## Estado y próximos pasos

La isla y las cuatro actividades se pueden jugar de principio a fin, con 30 pictogramas.

Lo que viene:

- Aventura: puertas que bajan al terminar cada etapa, un puente que sale del agua y animales que celebran los aciertos;
- Isla: un loro que acompaña, casitas para los portales, juguetes y misiones;
- una introducción propia del juego;
- reporte para el Río y un formato único para todas las actividades;
- La Fábrica de Palabras, una actividad para unir sílabas;
- menús y registro oral con mando;
- pruebas de uso con acompañamiento fonoaudiológico.

La documentación de mapas en `Docs/` describe versiones anteriores y se irá actualizando.

## Créditos

Proyecto de **Mateo Cueto** y **Javiera Parraguez**. El [informe inicial](main.pdf), de octubre de 2026, describe una versión anterior y se conserva como antecedente.

- **Motor y recursos originales:** [Sonic Robo Blast 2](https://www.srb2.org/), de Sonic Team Junior.
- **Personaje:** basado en [Junio Sonic 1.3](https://mb.srb2.org/threads/junio-sonic.28511/) (Open Assets).
  - Sprites de TrippleJaz, indexados, retocados e importados por MotorRoach.
  - Programación original de Lach, HellHawkX, Tatsuru y MotdSpork. El Peelout es de Lach.
  - Dash Mode de Wolfy e Iceman404, adaptado por MotdSpork.
  - Sonidos editados por TrippleJaz.

Es un proyecto sin relación oficial con SEGA ni con Sonic Team Junior. Los recursos de terceros conservan sus créditos y condiciones. El código propio todavía no tiene una licencia definida.
