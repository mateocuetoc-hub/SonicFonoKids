-- Simula los portales de la isla (MAPA4) con Lua 5.3/5.4.
local archivo = assert(io.open("Lua/main.lua", "r"))
local src = archivo:read("*a")
archivo:close()

local function trozo(desde, hasta)
    local ini = assert(src:find(desde, 1, true), desde)
    local fin = assert(src:find(hasta, ini, true), hasta)
    return src:sub(ini, fin-1)
end

FRACUNIT, TICRATE, ONFLOORZ = 65536, 35, -1
RF_ABSOLUTEOFFSETS, ANGLE_90, ANGLE_180 = 1, 90, 180
V_YELLOWMAP, V_SNAPTOBOTTOM = 0, 0
MT_FONO_CAMPANA, MT_FONO_PALMERA = 1, 2
MT_FONO_JARDINERA, MT_FONO_ESTANTARTE, MT_FONO_TROFEO = 3, 4, 5
sfx_fndrum, sfx_fnbell = 1, 2
fonoFlujoSesion = {mapaEducativo = 100}

MT_FONO_CARPA, S_FONO_CARPA, SPR_FCRP = 6, 1, 1
MT_FONO_PLANTA, S_FONO_PLANTA, SPR_FPLA, MT_RING = 9, 3, 3, 10
MF_NOBLOCKMAP, MF_NOTHINK, MF_SOLID = 0, 0, 2
MT_FONO_ARBOL, S_FONO_ARBOL, SPR_FARB, MT_FONO_DIBUJO = 7, 2, 2, 8
fonoSpriteStates = {mano = 1, pato = 2, ballena = 3, mesa = 4}
detectives = {ordenRecorrido = {"MA", "PA", "BA", "ME"}}
MT_FONO_BANCA, S_FONO_BANCA, SPR_FBCO = 11, 11, 11
MT_FONO_FAROL, S_FONO_FAROL, SPR_FFAR = 12, 12, 12
MT_FONO_CHORRO, S_FONO_CHORRO, SPR_FFUE = 13, 13, 13
MT_SPLISH, sfx_splish, abs = 14, 3, math.abs
A, FF_FULLBRIGHT, FF_ANIMATE, MF_NOGRAVITY = 0, 0, 1, 0
states, mobjinfo = {}, {}

-- Los objetos y dibujos que trae SRB2 solo necesitan un numero propio.
local propios = 100
setmetatable(_G, {__index = function(t, nombre)
    if type(nombre) == "string" and (nombre:find("^MT_")
    or nombre:find("^SPR_") or nombre:find("^S_FONO")) then
        propios = propios + 1
        rawset(t, nombre, propios)
        return propios
    end
end})
function freeslot() end

local hooks, comandos, ordenes, enSuelo, creados = {}, {}, {}, true, 0
function addHook(nombre, f) hooks[nombre] = f end
function COM_AddCommand(nombre, f) comandos[nombre] = f end
function COM_BufInsertText(_, texto) ordenes[#ordenes+1] = texto end
function P_IsObjectOnGround() return enSuelo end
function S_StartSoundAtVolume(_, sonido) assert(sonido) end
local chapuzones, marcador = 0, {}
function S_StartSound(_, sonido)
    assert(sonido == sfx_splish)
    chapuzones = chapuzones + 1
end
hud = {disable = function(dato) marcador[dato] = false end,
    enable = function(dato) marcador[dato] = true end}
local pasto = {tag = 500, floorpic = "GFZFLR02", floorheight = 104*FRACUNIT}
function R_PointInSubsector() return {sector = pasto} end
function P_FloorzAtPos() return 104*FRACUNIT end
function P_SetOrigin(mo, x, y, z) mo.x, mo.y, mo.z = x, y, z end
function P_SpawnMobj(x, y, _, tipo)
    assert(x and y and tipo)
    creados = creados + 1
    return {valid = true, renderflags = 0, flags = 3}
end

-- fonoIsla se declara al principio de main.lua; el resto, al final.
local codigo = trozo("local function fonoMapaAparte", "local function fonoRegistrarComando")
    .. trozo("-- === MAPA4: ISLA FONOKIDS ===", "-- === FIN ISLA FONOKIDS ===")
    .. "\nreturn fonoIsla, fonoMapaAparte"
local fonoIsla, fonoMapaAparte = assert(load(codigo, "ISLA"))()

local mo = {valid = true, subsector = {sector = {tag = 510}}}
consoleplayer = {mo = mo}

local function cargar(mapa)
    gamemap = mapa
    mo.x, mo.y, mo.subsector.sector.tag, enSuelo = 0, 0, 510, true
    hooks.MapLoad()
    hooks.ThinkFrame()
end
local function tics(cuantos, tag)
    mo.subsector.sector.tag = tag
    for i = 1, cuantos do hooks.ThinkFrame() end
end
local function hud()
    local textos = {}
    hooks.HUD({drawFill = function(_, _, ancho) assert(ancho <= 120) end,
        drawString = function(_, _, t) textos[#textos+1] = t end}, consoleplayer)
    return textos[1]
end
local function ultima() return ordenes[#ordenes] end

-- Solo los mapas aparte se saltan la aventura clasica.
for mapa, aparte in pairs({[1]=false, [100]=false, [101]=false,
    [102]=true, [103]=true, [104]=true, [105]=false}) do
    gamemap = mapa
    assert(fonoMapaAparte() == aparte)
end

-- Desde el menu se llega a la plaza.
cargar(100)
cargar(104)
assert(mo.x == 0 and creados == 88 + 8 + 46 + 21*21 and hud() == nil)

-- En la isla no hay puntaje, reloj ni vidas; en los demas mapas vuelven.
assert(marcador.score == false and marcador.lives == false)
assert(marcador.time == false and marcador.rings == nil)
cargar(103) assert(marcador.score and marcador.lives)
cargar(104)

-- Los canteros (tag 514) tienen una flor por cuadro.
pasto.tag, creados = 514, 0
cargar(104) assert(creados == 88 + 8 + 46 + 18*18)
pasto.tag = 500

-- La fuente salpica una vez cada vez que se entra pisando el agua.
enSuelo = false tics(3, 511) assert(chapuzones == 0)
enSuelo = true tics(9, 511) assert(chapuzones == 1)
tics(2, 510) tics(2, 511) tics(1, 510) assert(chapuzones == 2)

-- Pasar corriendo o saltando por el portal no hace nada.
tics(20, 542) assert(hud() == "EL RIO DE LAS SILABAS")
tics(5, 540) assert(hud() == nil)
tics(34, 542) assert(#ordenes == 0)
enSuelo = false tics(3, 542)
enSuelo = true tics(34, 542) assert(#ordenes == 0)

-- Quedarse un segundo si, y una sola vez.
tics(1, 542) assert(ultima() == "map MAPA3" and #ordenes == 1)
tics(50, 542) assert(#ordenes == 1)

-- Al terminar vuelve frente al portal, tambien si repitio el rio.
cargar(103) assert(fonoIsla.regreso() == "MAPA4")
cargar(103) assert(fonoIsla.regreso() == "MAPA4")
cargar(104)
assert(mo.x == 2304*FRACUNIT and mo.z == 104*FRACUNIT and mo.angle == 180)
mo.x = 5 tics(3, 540) assert(mo.x == 5)

-- El portal del Circuito funciona igual y recuerda su propio lugar.
tics(35, 552) assert(ultima() == "map MAPA2" and #ordenes == 2)
cargar(102) assert(fonoIsla.regreso() == "MAPA4")
cargar(104)
assert(mo.x == 0 and mo.y == -2240*FRACUNIT and mo.angle == 90)

-- La Feria parte la aventura sola, una vez y sin menu.
fonoBienvenidaIniciada = false
local antes = #ordenes
tics(35, 522) assert(ultima() == "map MAPA0")
cargar(100) tics(5, 510)
assert(fonoBienvenidaIniciada and #ordenes == antes + 2)
assert(ultima() == "fonoaventura Demo_001 no_registrada")
-- El viaje sobrevive al juego libre y a la carrera de premio.
cargar(1) cargar(102) assert(fonoIsla.regreso() == "MAPA4")
cargar(104) assert(mo.x == -2432*FRACUNIT)
-- Abrir despues el menu no la parte de nuevo.
antes = #ordenes
cargar(100) assert(#ordenes == antes and not fonoIsla.viaje)
cargar(104)

-- Cada puerta del Bosque abre su silaba y se vuelve a la misma puerta.
-- La del centro (TODAS) parte el recorrido completo desde MA.
for i, silaba in ipairs({"MA", "PA", "TODAS", "BA", "ME"}) do
    detectives.recorrido = {}
    tics(35, 531 + i)
    assert(ultima() == "map MAPA1")
    if silaba == "TODAS" then
        assert(detectives.silabaElegida == "MA")
        assert(detectives.recorrido.indice == 1)
        assert(#detectives.recorrido.reportes == 0)
        detectives.silabaElegida = "ME"  -- asi queda en la ultima ronda
    else
        assert(detectives.silabaElegida == silaba)
        assert(detectives.recorrido == nil)
    end
    cargar(101) assert(fonoIsla.regreso() == "MAPA4")
    cargar(104)
    assert(mo.x == -2304*FRACUNIT and mo.y == (320*i - 128)*FRACUNIT)
end

-- Si el adulto pasa por el menu, el viaje termina y se vuelve al menu.
tics(35, 542) cargar(103) assert(fonoIsla.viaje == true)
cargar(100) cargar(103) assert(fonoIsla.regreso() == "MAPA0")

-- Comandos del adulto.
comandos.fonoisla(consoleplayer) assert(ultima() == "map MAPA4")
cargar(104) assert(mo.x == 2304*FRACUNIT)
detectives.silabaElegida = "PA"          -- entro a Detectives por el menu
cargar(101) comandos.fonoisla(consoleplayer)
cargar(104) assert(mo.y == 512*FRACUNIT)
cargar(1) comandos.fonoisla(consoleplayer)
cargar(104) assert(mo.x == 0)
comandos.fonomenu(consoleplayer) assert(ultima() == "map MAPA0")

-- El menu y el final del rio usan la isla.
assert(src:find('["5"] = "MAPA4"', 1, true))
assert(src:find('"5: ISLA FONOKIDS"', 1, true))
local _, finales = src:gsub('"map " %.%. fonoIsla%.regreso%(%)', "")
assert(finales == 4)                     -- los cuatro niveles
print("Isla: portal, regreso y comandos correctos.")
