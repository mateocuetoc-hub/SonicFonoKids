-- Simula el conteo del tambor de MAPA3 con Lua 5.3/5.4.
local archivo = assert(io.open("Lua/main.lua", "r"))
local src = archivo:read("*a")
archivo:close()

local ini = assert(src:find("-- === MAPA3: TAMBOR DE SILABAS ===", 1, true))
local fin = assert(src:find("-- === FIN TAMBOR DE SILABAS ===", ini, true))

FRACUNIT, PF_JUMPED, BT_SPIN, BT_JUMP = 65536, 1, 2, 4
V_YELLOWMAP, V_SNAPTOBOTTOM = 0, 0
sfx_fndrum = 1

local hooks, sonidos, enSuelo = {}, 0, true
function freeslot() end
function COM_AddCommand() end
function addHook(nombre, f) hooks[nombre] = f end
function P_IsObjectOnGround() return enSuelo end
function P_AproxDistance(x, y) return math.abs(x) + math.abs(y) end
function S_StartSoundAtVolume() sonidos = sonidos + 1 end

local mo = {valid=true, x=0, y=0, floorz=0}
consoleplayer = {mo=mo, pflags=0}
gamemap = 103

assert(load(src:sub(ini, fin-1), "TAMBOR"))()
hooks.MapLoad()

local function suelo(x, y, piso)
    enSuelo, consoleplayer.pflags = true, 0
    mo.x, mo.y, mo.floorz = x*FRACUNIT, y*FRACUNIT, piso*FRACUNIT
    hooks.ThinkFrame()
end

local function aire(saltando)
    enSuelo, consoleplayer.pflags = false, saltando and PF_JUMPED or 0
    for i = 1, 5 do hooks.ThinkFrame() end
end

local function arriba() suelo(20, -500, 24) end
local function pasto() suelo(0, -800, 0) end
local function saltar() aire(true) arriba() end

local function hud(texto)
    local hay = false
    hooks.HUD({
        drawFill=function() end,
        drawString=function(_, _, t) hay = hay or t == texto end
    }, consoleplayer)
    return hay
end

pasto()
assert(hud("SUBETE AL TAMBOR"))

-- Subir caminando o de un salto no cuenta como golpe.
arriba()
assert(hud("AHORA SALTA!") and sonidos == 0)
pasto() aire(true) arriba()
assert(hud("AHORA SALTA!") and sonidos == 0)

-- Cada salto cuenta una vez, aunque se quede parado despues.
saltar() saltar() saltar()
for i = 1, 20 do arriba() end
assert(hud("GOLPES: 3") and sonidos == 3)

-- Un salto que cae afuera no cuenta, y la cuenta queda a la vista.
aire(true) pasto()
assert(hud("GOLPES: 3") and sonidos == 3)

-- Al volver a subir se parte de cero.
arriba()
assert(hud("AHORA SALTA!"))

-- Quedar en el aire sin saltar no es un golpe.
aire(false) arriba()
assert(hud("AHORA SALTA!"))
for i = 1, 10 do saltar() end
assert(hud("GOLPES: 10"))

-- Sin poderes ni giro en MAPA3; normales en los demas mapas.
local cmd = {buttons=BT_SPIN|BT_JUMP}
hooks.PlayerCmd(consoleplayer, cmd)
assert(cmd.buttons == BT_JUMP and hooks.AbilitySpecial() == true)

hooks.MapLoad()
assert(hud("SUBETE AL TAMBOR"))

gamemap = 102
cmd.buttons = BT_SPIN
hooks.PlayerCmd(consoleplayer, cmd)
assert(cmd.buttons == BT_SPIN and hooks.AbilitySpecial() == nil)
assert(not hud("EL RIO DE LAS SILABAS"))
print("OK tambor")
