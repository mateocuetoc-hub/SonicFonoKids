-- Simula los animales de la isla (MAPA4) con Lua 5.3/5.4.
local archivo = assert(io.open("Lua/main.lua", "r"))
local src = archivo:read("*a")
archivo:close()
local ini = assert(src:find("-- === VIDA DE LA ISLA ===", 1, true))
local fin = assert(src:find("-- === FIN VIDA DE LA ISLA ===", ini, true))

FRACUNIT, TICRATE, ANG1, ANG2 = 65536, 35, 1, 2
ANGLE_45, ANGLE_90, ANGLE_180 = 45, 90, 180
A, D, FF_FULLBRIGHT, RF_ABSOLUTEOFFSETS = 0, 3, 32768, 1
MF_NOGRAVITY, MF_NOBLOCKMAP, MF_NOCLIP, MF_NOCLIPHEIGHT = 0, 0, 0, 0
states, mobjinfo, min, max, abs = {}, {}, math.min, math.max, math.abs
function freeslot() end
local numeros = 0
setmetatable(_G, {__index = function(t, nombre)
    if nombre:find("^MT_") or nombre:find("^SPR_") or nombre:find("^S_") then
        numeros = numeros + 1
        rawset(t, nombre, numeros)
        return numeros
    end
end})

local function entero(n) return n >= 0 and math.floor(n) or math.ceil(n) end
function cos(a) return entero(math.cos(math.rad(a))*FRACUNIT) end
function sin(a) return entero(math.sin(math.rad(a))*FRACUNIT) end
function FixedMul(a, b) return entero(a*b/FRACUNIT) end
function P_AproxDistance(x, y) return entero(math.sqrt(x*x + y*y)) end
function R_PointToAngle2(x, y, u, v) return entero(math.deg(math.atan(v-y, u-x))) end
function P_FloorzAtPos() return 48*FRACUNIT end
-- Al este de x = 2000 hay agua: ningun animal del pasto debe pisarla.
function R_PointInSubsector(x)
    return {sector = {tag = x > 2000*FRACUNIT and 590 or 500}}
end

local hooks, animales, gotas = {}, {}, 0
function addHook(nombre, f) hooks[nombre] = f end
function P_SpawnMobj(x, y, z, tipo)
    local mo = {valid = true, x = x, y = y, z = z, renderflags = 0}
    if tipo == MT_FONO_GOTA then gotas = gotas + 1
    else animales[#animales+1] = mo end
    return mo
end
function P_MoveOrigin(mo, x, y, z) mo.x, mo.y, mo.z = x, y, z end

-- En SRB2 la division es entera: se cambia "/" por "//" para simularla.
local codigo = "local fonoIsla = {mapa = 104}\n"
    .. src:sub(ini, fin-1):gsub("%-%-[^\n]*", ""):gsub("/", "//")
assert(load(codigo, "VIDA"))()

local nino = {valid = true, x = 0, y = 5000*FRACUNIT}
consoleplayer = {mo = nino}
leveltime = 0
local function tics(n)
    for _ = 1, n do leveltime = leveltime + 1 hooks.ThinkFrame() end
end
local function lejos(mo)
    return P_AproxDistance(mo.x - nino.x, mo.y - nino.y)/FRACUNIT
end

-- En los demas mapas no hay nada.
gamemap = 101 hooks.MapLoad() tics(5) assert(#animales == 0 and gotas == 0)

-- 12 mariposas, 9 aves y 12 animales del pasto.
gamemap = 104 hooks.MapLoad() assert(#animales == 12 + 9 + 12)
tics(10) assert(gotas == 10)

-- Con el nino lejos se quedan cerca de su casa.
local casas = {}
for i = 22, 33 do casas[i] = {x = animales[i].x, y = animales[i].y} end
local paseo = false
for _ = 1, 3000 do
    tics(1)
    for i, casa in pairs(casas) do
        local d = P_AproxDistance(animales[i].x - casa.x,
            animales[i].y - casa.y)/FRACUNIT
        assert(d < 420, "se perdio el animal " .. i)
        if d > 60 then paseo = true end
    end
end
assert(paseo)

-- Si el nino se acerca, cada uno arranca y termina mas lejos que el susto.
for i = 13, 33 do
    tics(200)
    -- A la vaca de la orilla (29) se le aparece por el lado del pasto.
    nino.x = animales[i].x + (i == 29 and -40 or 40)*FRACUNIT
    nino.y = animales[i].y
    tics(170)
    assert(lejos(animales[i]) >= 176, "no arranco el animal " .. i)
    for j = 22, 33 do
        assert(animales[j].x <= 2000*FRACUNIT)
    end
    nino.x, nino.y = 0, 9000*FRACUNIT
end

-- Despues del susto, los del pasto vuelven cerca de su casa.
nino.x, nino.y = 0, 9000*FRACUNIT
tics(2500)
for i, casa in pairs(casas) do
    assert(P_AproxDistance(animales[i].x - casa.x,
        animales[i].y - casa.y)/FRACUNIT < 420, "no volvio " .. i)
end

-- Dos aves nunca comparten sitio.
tics(400)
for i = 13, 21 do
    for j = i+1, 21 do
        assert(animales[i].x ~= animales[j].x or animales[i].y ~= animales[j].y)
    end
end
print("Isla: animales y fuente correctos.")
