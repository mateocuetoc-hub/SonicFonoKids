-- Simula El Rio de las Silabas (MAPA3) con Lua 5.3/5.4.
local archivo = assert(io.open("Lua/main.lua", "r"))
local src = archivo:read("*a")
archivo:close()

local ini = assert(src:find("-- === MAPA3: RIO DE LAS SILABAS ===", 1, true))
local fin = assert(src:find("-- === FIN RIO DE LAS SILABAS ===", ini, true))

FRACUNIT, TICRATE, ONFLOORZ = 65536, 35, -1
PF_JUMPED, BT_SPIN, BT_JUMP = 1, 2, 4
A, FF_FULLBRIGHT, RF_ABSOLUTEOFFSETS = 0, 0, 1
MF_NOGRAVITY, MF_NOBLOCKMAP, MF_SOLID, MF2_DONTDRAW = 1, 2, 4, 1
V_YELLOWMAP, V_SNAPTOBOTTOM, V_SNAPTOTOP, V_SNAPTORIGHT = 0, 0, 0, 0
SPR_FCAM, S_FONO_CAMPANA, S_FONO_PAN = 1, 1, 2
MT_FONO_CAMPANA, MT_FONO_DIBUJO, MT_FONO_BARRERA = 1, 2, 3
sfx_fndrum, sfx_fnbell, sfx_itemup, sfx_fnvict, sfx_splish = 1, 2, 3, 4, 5
S_INVISIBLE, S_NULL, S_FONO_CHISPA, MT_FONO_CHISPA = 3, 0, 4, 4
MT_FONO_ANIMAL, ANG1, abs = 5, 1, math.abs
-- Los objetos y dibujos que trae SRB2 solo necesitan un numero propio.
local propios = 100
setmetatable(_G, {__index = function(t, nombre)
    if nombre:find("^MT_") or nombre:find("^SPR_") then
        propios = propios + 1
        rawset(t, nombre, propios)
        return propios
    end
end})
SPR_THOK, MF_NOCLIP, MF_NOCLIPHEIGHT = 2, 8, 16
ANGLE_22h, sfx_pop = 1, 6
SKINCOLOR_RED, SKINCOLOR_YELLOW, SKINCOLOR_GREEN = 1, 2, 3
SKINCOLOR_CYAN, SKINCOLOR_MAGENTA, SKINCOLOR_ORANGE = 4, 5, 6
states, mobjinfo = {}, {}
fonoTeclasProduccion = {["1"]="1", ["2"]="2", ["3"]="3"}
fonoIsla = {viaje = false}
function fonoIsla.regreso() return fonoIsla.viaje and "MAPA4" or "MAPA0" end
leveltime = 0

local hooks, enSuelo, dibujada, chispas, adornados = {}, true, nil, 0, 0
local sonidos = {0, 0, 0, 0, 0, 0}
local barreras, ordenes, mapa, animales = {}, {}, {}, {}
function sin(a) return math.floor(math.sin(math.rad(a))*FRACUNIT) end
function R_PointToAngle2() return 0 end
function P_MoveOrigin(o, _, _, z) o.z = z end
function freeslot() end
function COM_AddCommand() end
function addHook(nombre, f) hooks[nombre] = f end
function P_RandomRange(a, b) return math.random(a, b) end
function P_IsObjectOnGround() return enSuelo end
function P_AproxDistance(x, y) return math.abs(x) + math.abs(y) end
function COM_BufInsertText(_, texto) ordenes[#ordenes+1] = texto end
function P_InstaThrust(_, angulo, fuerza) assert(angulo and fuerza) end
function P_RemoveMobj(o) o.valid = false barreras[o] = nil end
function P_SpawnMobj(_, y, _, tipo)
    local o = {valid=true, z=0, renderflags=0, flags=0, flags2=0}
    assert(tipo ~= nil)
    if tipo == MT_FONO_CHISPA then chispas = chispas + 1 end
    if tipo == MT_FONO_ANIMAL then animales[#animales+1] = o end
    if tipo == MT_FONO_CAMPANA or tipo > MT_FONO_ANIMAL then
        adornados = adornados + 1
    end
    if tipo == MT_FONO_BARRERA then
        barreras[o] = math.floor(y / FRACUNIT / 96) + 1
    end
    return o
end

-- Las seis piedras del mapa, bajo el agua.
sectors = {}
local function piedrasNuevas()
    mapa = {}
    for i = 1, 6 do
        mapa[i] = {tag=410+i, floorheight=-48*FRACUNIT, floorpic="LWATER1"}
    end
    barreras, ordenes, animales = {}, {}, {}
end
sectors.iterate = function(_, previo)
    local i = previo and previo.tag - 409 or 1
    return mapa[i]
end
function S_StartSoundAtVolume(_, s) sonidos[s] = sonidos[s] + 1 end
function fonoAplicarSpritePalabra(_, palabra) dibujada = palabra end

local mo = {valid=true, x=0, y=0, floorz=0, subsector={sector={tag=401}}}
consoleplayer = {mo=mo, pflags=0}
gamemap = 103

-- En SRB2 la division es entera.
local codigo = src:sub(ini, fin-1):gsub("leveltime/2", "leveltime//2")
assert(load(codigo, "RIO"))()
hooks.ThinkFrame()                       -- antes de cargar no hace nada

local function suelo(x, y, piso)
    enSuelo, consoleplayer.pflags = true, 0
    mo.x, mo.y, mo.floorz = x*FRACUNIT, y*FRACUNIT, piso*FRACUNIT
    mo.subsector.sector.tag = y == 1024 and 421 or y > 576 and 420 or 401
    leveltime = leveltime + 1
    hooks.ThinkFrame()
end

local function aire(saltando)
    enSuelo, consoleplayer.pflags = false, saltando and PF_JUMPED or 0
    for i = 1, 5 do hooks.ThinkFrame() end
end

local function arriba() suelo(20, -500, 24) end
local function pasto() suelo(0, -800, 0) end
local function campana() suelo(288, -288, 0) end
local function saltar(veces)
    for i = 1, veces or 1 do aire(true) arriba() end
end

local function pantalla()
    local textos, cuadros = {}, 0
    hooks.HUD({
        fadeScreen=function() end,
        levelTitleWidth=function() return 100 end,
        drawLevelTitle=function(_, _, t) textos[t] = true end,
        drawFill=function() cuadros = cuadros + 1 end,
        drawString=function(_, _, t) textos[t] = true end
    }, consoleplayer)
    return textos, cuadros // 2
end

local function hud(texto) return pantalla()[texto] == true end
local function golpes() return select(2, pantalla()) end

local function responder(veces)
    pasto() arriba() saltar(veces) campana()
end

-- El dibujo elegido dice cuantas silabas corresponden.
local silabas = {}
for linea in src:sub(ini, fin):gmatch('{("[a-z]+", [^{}]+)}') do
    local nombre, resto = linea:match('"(%l+)", (.+)')
    local lista = {}
    for s in resto:gmatch('"(%u+)"') do lista[#lista+1] = s end
    silabas[nombre] = lista
end

-- Cada piedra levantada abre el paso, y la barrera queda en la siguiente.
local function revisarPuente(listas)
    for i, piedra in ipairs(mapa) do
        local alto = i <= listas
        assert(piedra.floorheight == (alto and 0 or -48*FRACUNIT))
        assert(piedra.floorpic == (alto and "WOODFLR4" or "LWATER1"))
    end

    local bloques = 0
    for _, lugar in pairs(barreras) do
        bloques = bloques + 1
        assert(lugar == listas + 1)
    end
    assert(bloques == (listas < 6 and 3 or 0))
end

-- Cuantos animales de la orilla estan en el aire, y peces a la vista.
local function celebran()
    local saltan, peces = 0, 0
    for _, animal in ipairs(animales) do
        if animal.sprite == SPR_FL08 then
            if animal.flags2 & MF2_DONTDRAW == 0 then peces = peces + 1 end
        elseif animal.z > 0 then
            saltan = saltan + 1
        end
    end
    return saltan, peces
end

piedrasNuevas()
hooks.MapLoad()
pasto()
assert(hud("SUBETE AL TAMBOR") and hud(dibujada:upper()))
revisarPuente(0)
assert(adornados == 2*26 + 1 and #animales == 2*(7 + 3) + 1)
local saltan, peces = celebran() assert(saltan == 0 and peces == 0)

-- Subir caminando o de un salto no cuenta como golpe.
arriba()
assert(hud("DI LA PALABRA Y SALTA CADA SILABA") and sonidos[1] == 0)
pasto() aire(true) arriba()
assert(golpes() == 0 and sonidos[1] == 0)

-- Cada salto cuenta una vez; bajarse no borra la cuenta.
saltar(3)
for i = 1, 20 do arriba() end
assert(golpes() == 3 and sonidos[1] == 3)
aire(true) pasto()
assert(golpes() == 3 and hud("LISTO? TOCA LA CAMPANA"))

-- Al volver a subir se parte de cero, y caerse no es un golpe.
arriba() assert(golpes() == 0)
aire(false) arriba() assert(golpes() == 0)

-- La campana sin golpes suena, pero no evalua.
campana()
assert(sonidos[2] == 1 and hud("SUBETE AL TAMBOR"))
for i = 1, 50 do campana() end
assert(sonidos[2] == 1)

-- Una respuesta incorrecta muestra las silabas y repite la palabra.
local primera = dibujada
responder(#silabas[primera] + 1)
assert(hud("CASI! ESCUCHA:") and sonidos[3] == 0)
pasto()                                  -- nadie reacciona a un error
saltan, peces = celebran()
assert(saltan == 0 and peces == 0)
local antes = sonidos[1]
for i = 1, 400 do campana() end
assert(sonidos[1] - antes == #silabas[primera])
assert(dibujada == primera and hud("PALABRA 1/6") and golpes() == 0)
revisarPuente(0)

-- Seis palabras correctas, sin repetir y con dificultad creciente.
for ronda = 1, 40 do
    local vistas, niveles = {}, {}

    for i = 1, 6 do
        local palabra = dibujada
        assert(hud("PALABRA " .. i .. "/6") and not vistas[palabra])
        vistas[palabra] = true
        niveles[i] = #silabas[palabra]

        responder(#silabas[palabra])
        assert(hud("MUY BIEN!"))
        pasto()
        saltan, peces = celebran()
        assert(saltan >= 10 and peces == 6)

        -- La palabra completa alcanza a verse antes de seguir.
        local completa = false
        for t = 1, 400 do
            pasto()
            completa = completa
                or hud(table.concat(silabas[palabra], " - "))
        end
        assert(completa)
        saltan = celebran()              -- despues vuelve la calma
        assert(i == 6 or saltan == 0)
        revisarPuente(i)
    end

    for par = 1, 3 do
        local a, b = niveles[par*2-1], niveles[par*2]
        assert(math.min(a, b) == par and math.max(a, b) == par + 1)
    end

    -- Falta cruzar: la ronda termina en la otra orilla.
    assert(hud("PUENTE LISTO!") and sonidos[4] == ronda - 1)
    campana()
    assert(hud("PUENTE LISTO!") and hooks.KeyDown({name="1"}) == nil)

    suelo(0, 700, 0)
    assert(hud("LLEGASTE!") and hud("SUBE AL PODIO"))
    assert(sonidos[4] == ronda - 1 and chispas == 0)

    suelo(0, 1024, 24)
    assert(hud("GANASTE!") and sonidos[4] == ronda)
    assert(not hud("1 - JUGAR DE NUEVO"))
    assert(hooks.KeyDown({name="1"}) == nil and #ordenes == 0)

    -- Fuegos artificiales durante la celebracion, y despues se apagan.
    for t = 1, 6*TICRATE do suelo(0, 1024, 24) end
    assert(chispas == 16*17)
    for t = 1, 100 do suelo(0, 1024, 24) end
    assert(chispas == 16*17)
    chispas = 0
    -- Si vino desde la isla, vuelve a la isla.
    fonoIsla.viaje = ronda % 4 == 1
    assert(hud("1 - JUGAR DE NUEVO") and hud(fonoIsla.viaje
        and "2 - VOLVER A LA ISLA" or "2 - VOLVER AL INICIO"))

    local quieto = {forwardmove=50, sidemove=50, buttons=BT_JUMP}
    hooks.PlayerCmd(consoleplayer, quieto)
    assert(quieto.forwardmove == 0 and quieto.buttons == 0)

    local tecla = ronda % 2 == 0 and "1" or "2"
    assert(hooks.KeyDown({name="3"}) == nil)
    assert(hooks.KeyDown({name=tecla}) and hooks.KeyDown({name=tecla}))
    assert(#ordenes == 1)
    assert(ordenes[1] == (tecla == "1" and "map MAPA3"
        or fonoIsla.viaje and "map MAPA4" or "map MAPA0"))

    piedrasNuevas()
    hooks.MapLoad()
    pasto()
    revisarPuente(0)
end

-- Sin poderes ni giro en MAPA3; normales en los demas mapas.
local cmd = {buttons=BT_SPIN|BT_JUMP}
hooks.PlayerCmd(consoleplayer, cmd)
assert(cmd.buttons == BT_JUMP and hooks.AbilitySpecial() == true)

gamemap = 102
hooks.MapLoad()
hooks.ThinkFrame()
cmd.buttons = BT_SPIN
hooks.PlayerCmd(consoleplayer, cmd)
assert(cmd.buttons == BT_SPIN and hooks.AbilitySpecial() == nil)
assert(next((pantalla())) == nil)
print("OK rio de las silabas")
