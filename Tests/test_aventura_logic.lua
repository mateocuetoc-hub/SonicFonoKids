-- La Aventura Clasica completa sobre un motor simulado, con todo main.lua.
-- Uso: lua5.4 Tests/test_aventura_logic.lua (desde la raiz del proyecto)
dofile("Tests/engine_stub.lua")

-- Lo que el simulador comun no trae. Los nombres del motor reciben un numero.
local propios = 5000
setmetatable(_G, {__index = function(t, nombre)
    if type(nombre) == "string" and nombre:find("^[A-Z][A-Z0-9]*_") then
        propios = propios + 1
        rawset(t, nombre, propios)
        return propios
    end
end})
ANG1 = 11930465
local function grados(a) return math.rad(a/ANG1) end
function cos(a) return math.floor(math.cos(grados(a))*FRACUNIT + 0.5) end
function sin(a) return math.floor(math.sin(grados(a))*FRACUNIT + 0.5) end
function FixedMul(a, b) return math.floor(a*b/FRACUNIT) end
function R_PointToDist2(x1, y1, x2, y2)
    return math.floor(math.sqrt((x2-x1)^2 + (y2-y1)^2))
end
hud = {enable = function() end, disable = function() end,
    enabled = function() return true end}
ease = setmetatable({}, {__index = function()
    return function(_, _, fin) return fin end
end})
sectors = {iterate = function() end}
sfxinfo = setmetatable({}, {__index = function() return {} end})
abs, max, min = math.abs, math.max, math.min
function COM_AddCommand(nombre, accion) commands[nombre] = accion end

dofile("Lua/main.lua")

local function lejos(a, b)
    return R_PointToDist2(a.x, a.y, b.x, b.y)/FRACUNIT
end

newMap(100, false)
command("fonoaventura")
local nino = consoleplayer.mo
assert(#visibleWords() == 2)

-- Sin terminar no se pasa al camino ni al puente, y no se pierde el par.
moveToSector(100)
local partida = {nino.x, nino.y}
nino.x = nino.x + 500*FRACUNIT
moveToSector(101)
assert(nino.x == partida[1] and nino.y == partida[2])
assert(#visibleWords() == 2)
moveToSector(100)

local etapas = {
    {100, 101, 2}, {110, 111, 3}, {120, 121, 3},
    {130, 131, 3}, {140, 150, 3}, {160, nil, 3}
}

for i, etapa in ipairs(etapas) do
    for par = 1, etapa[3] do
        local palabras = visibleWords()
        assert(#palabras == 2, "etapa " .. i .. " par " .. par)
        for _, objeto in ipairs(palabras) do
            -- Los dibujos nunca aparecen encima del nino.
            assert(lejos(objeto, nino) > 80, "etapa " .. i)
        end

        if i == 6 and par == 1 then     -- el puente tambien espera
            local x = nino.x
            moveToSector(160)
            nino.x = x + 500*FRACUNIT
            moveToSector(161)
            assert(nino.x == x and #visibleWords() == 2)
            moveToSector(160)
        end

        -- El nino elige uno (a veces mal) y se queda parado ahi mismo.
        local elegido = palabras[par % 2 + 1]
        nino.x, nino.y = elegido.x, elegido.y
        event("TouchSpecial", elegido, nino)
        assert(#visibleWords() == 0)
        command("fono5")
        tick(TICRATE + 2)
    end

    assert(#visibleWords() == 0)
    if etapa[2] then
        moveToSector(etapa[2])
        nino.x, nino.y = nino.x + 2000*FRACUNIT, nino.y
        moveToSector(etapas[i+1][1])
    end
end

-- La meta es la cima: ni el puente ni la falda abren el menu de premios.
local function premio()
    local esta = false
    local pantalla = setmetatable({drawString = function(_, _, texto)
        if texto == "ELIGE TU PREMIO" then esta = true end
    end}, {__index = function() return function() return 0 end end})
    event("HUD", pantalla, consoleplayer)
    return esta
end
moveToSector(161)
assert(not premio())
moveToSector(168)
assert(not premio())
moveToSector(170)
assert(premio())
print("OK aventura clasica")
