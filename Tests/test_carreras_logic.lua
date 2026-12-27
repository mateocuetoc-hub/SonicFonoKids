-- Simulacion de MAPA2 con Lua 5.3/5.4.
local f = assert(io.open("Lua/main.lua", "r"))
local src = f:read("*a")
f:close()

local ini = assert(src:find(
    "-- === MAPA2: SALIDA Y CHECKPOINTS (ENTREGA 2) ===", 1, true))
local fin = assert(src:find(
    "-- === FIN MAPA2: ENTREGA 2 ===", ini, true))

TICRATE, PST_LIVE = 35, 0
V_YELLOWMAP, V_SNAPTOTOP, V_SNAPTORIGHT = 1, 2, 4
sfx_radio, sfx_itemup, sfx_fnvict = 1, 2, 3
gamemap, leveltime, menuactive = 102, 0, false

local hooks, commands, mensajes, dibujos = {}, {}, {}, {}

function addHook(nombre, fn) hooks[nombre] = fn end
function COM_AddCommand(nombre, fn) commands[nombre] = fn end
function CONS_Printf(_, texto) mensajes[#mensajes+1] = texto end
local sonidos, ordenes = {}, {}
fonoTeclasProduccion = {["1"]="1", ["2"]="2", KEYPAD1="1"}
fonoIsla = {viaje = false}
function fonoIsla.regreso() return fonoIsla.viaje and "MAPA4" or "MAPA0" end

function S_StartSoundAtVolume(_, sonido)
    sonidos[sonido] = (sonidos[sonido] or 0) + 1
end

function COM_BufInsertText(_, texto) ordenes[#ordenes+1] = texto end
function fonoObtenerSectorJugador(p) return p.tag end

-- Mismos calculos que G_TicsTo* en SRB2 2.2.15.
function G_TicsToMinutes(t) return t//(60*TICRATE) end
function G_TicsToSeconds(t) return t//TICRATE%60 end
function G_TicsToCentiseconds(t) return t%TICRATE*100//TICRATE end

local relojMotor = true
hud = {
    disable=function(n) if n=="time" then relojMotor=false end end,
    enable=function(n) if n=="time" then relojMotor=true end end
}

assert(load(src:sub(ini, fin-1), "MAPA2"))()

local p = {
    valid=true, playerstate=PST_LIVE, tag=305,
    mo={valid=true,momx=12,momy=12,momz=12}
}

consoleplayer = p

local confeti = 0

local v = {
    fadeScreen=function() end,
    drawFill=function() confeti = confeti + 1 end,
    drawString=function(_,_,texto)
        dibujos[#dibujos+1] = texto
    end
}

local function tick(t, tag)
    leveltime, p.tag = t, tag
    hooks.ThinkFrame()
end

local function cruzar(tag)
    tick(leveltime+1,tag)
end

local function cmd()
    local c = {forwardmove=50,sidemove=50,buttons=1}
    hooks.PlayerCmd(p,c)
    return c
end

local function hudcontiene(texto)
    dibujos = {}
    hooks.HUD(v,p)

    for _, linea in ipairs(dibujos) do
        if linea == texto then return true end
    end

    return false
end

local function estado(esperado)
    commands.fonocarreraestado(p)

    assert(
        mensajes[#mensajes]:find(esperado,1,true),
        mensajes[#mensajes]
    )
end

local function empezar()
    gamemap = 102
    hooks.MapLoad()
    hooks.PlayerSpawn(p)

    assert(cmd().forwardmove == 0)

    tick(0,305)
    assert(hudcontiene("3"))
    assert(p.mo.momx == 0)

    tick(35,305)
    assert(hudcontiene("2"))

    tick(70,305)
    assert(hudcontiene("1"))

    tick(104,305)
    assert(cmd().buttons == 0)

    tick(105,305)
    assert(cmd().forwardmove == 50)

    estado("esperando_salida | CP: 0/3")
end

local comun = {
    301,317,318,319,320,321,322,323,324,325,
    311,302,326,327,328,329,330,314,303,
    331,332,333,304,305,300
}

local principal = {313,315,316,308}
local alternativa = {334,335,336,337,338,339,340,308}

local function darVuelta(ruta)
    for _,tag in ipairs({306,307,309,310,312}) do cruzar(tag) end

    estado("CP: 0/3 | SIGUIENTE: CP1")

    for _,tag in ipairs(ruta) do cruzar(tag) end

    estado("CP: 0/3 | SIGUIENTE: CP1 | SECTOR: 308")

    for _,tag in ipairs(comun) do cruzar(tag) end
end

-- Una carrera completa: una ruta por cada vuelta.
local function correr(rutas)
    empezar()
    tick(200,305)
    cruzar(300)

    estado("VUELTA: 1/3")
    assert(hudcontiene("VUELTA 1/3"))

    darVuelta(rutas[1])
    estado("carrera | CP: 0/3 | SIGUIENTE: CP1")
    estado("VUELTA: 2/3")
    assert(hudcontiene("VUELTA 2/3"))
    assert(hudcontiene("VUELTA 2!"))

    -- Retroceder y volver a pisar la meta no suma vueltas.
    cruzar(305)
    cruzar(300)
    estado("carrera | CP: 0/3 | SIGUIENTE: CP1")
    estado("VUELTA: 2/3")

    darVuelta(rutas[2])
    estado("VUELTA: 3/3")
    assert(hudcontiene("ULTIMA VUELTA!"))
    assert(not hudcontiene("CARRERA COMPLETADA!"))

    darVuelta(rutas[3])
    estado("validada | CP: 3/3 | SIGUIENTE: COMPLETADO")
    estado("VUELTA: 3/3")
    assert(hudcontiene("CARRERA COMPLETADA!"))

    -- Seguir corriendo despues del final no cambia nada.
    cruzar(305)
    cruzar(300)
    estado("validada | CP: 3/3 | SIGUIENTE: COMPLETADO")
    estado("VUELTA: 3/3")
end

correr({principal,principal,principal})
print("OK ruta principal")

correr({alternativa,alternativa,alternativa})
correr({principal,alternativa,principal})
print("OK ruta alternativa")

-- Cronometro: vueltas de 61, 5 y 8 segundos exactos.
empezar()
assert(not relojMotor)
tick(200,305)
assert(hudcontiene("TIEMPO 0:00.00"))
cruzar(300)

local function vueltaDe(segundos)
    -- darVuelta usa un tic por cada sector; el resto es espera.
    local ruta = 5 + #principal + #comun
    leveltime = leveltime + segundos*TICRATE - ruta
    darVuelta(principal)
end

vueltaDe(61)
assert(hudcontiene("TIEMPO 1:01.00"))
assert(hudcontiene("MEJOR 1:01.00"))

vueltaDe(5)
assert(hudcontiene("TIEMPO 1:06.00"))
assert(hudcontiene("MEJOR 0:05.00"))

vueltaDe(8)
leveltime = leveltime + 500
assert(hudcontiene("TIEMPO TOTAL: 1:14.00"))
assert(hudcontiene("MEJOR VUELTA: 0:05.00"))

hooks.PlayerSpawn(p)
tick(leveltime,305)
tick(leveltime+3*TICRATE,305)
assert(hudcontiene("TIEMPO 0:00.00"))
assert(not hudcontiene("MEJOR 0:05.00"))
print("OK cronometro y mejor vuelta")

-- Celebracion, record y menu final.
-- Se vuelve a cargar el codigo para partir sin record.
assert(load(src:sub(ini, fin-1), "MAPA2"))()

local function pulsar(tecla)
    return hooks.KeyDown({name=tecla,repeated=false})
end

local function carreraDe(segundos)
    empezar()
    tick(200,305)
    cruzar(300)
    for i=1,3 do vueltaDe(segundos) end
end

carreraDe(3)
assert(hudcontiene("NUEVO RECORD!"))
assert(sonidos[sfx_fnvict] > 0)

confeti = 0
hooks.HUD(v,p)
assert(confeti == 40)

-- Durante la celebracion todavia se puede correr y no hay menu.
assert(not hudcontiene("1 - CORRER DE NUEVO"))
assert(cmd().forwardmove == 50)
assert(pulsar("1") == nil and #ordenes == 0)

leveltime = leveltime + 5*TICRATE
assert(hudcontiene("1 - CORRER DE NUEVO"))
assert(hudcontiene("2 - VOLVER AL INICIO"))
assert(hudcontiene("TIEMPO TOTAL: 0:09.00"))
assert(cmd().forwardmove == 0)

assert(pulsar("X") == nil and #ordenes == 0)
assert(pulsar("1") == true and pulsar("2") == true)
assert(#ordenes == 1 and ordenes[1] == "map MAPA2")

-- Una carrera mas lenta conserva el record anterior.
carreraDe(4)
assert(not hudcontiene("NUEVO RECORD!"))
assert(hudcontiene("RECORD: 0:09.00"))
leveltime = leveltime + 5*TICRATE
assert(pulsar("2") == true)
assert(#ordenes == 2 and ordenes[2] == "map MAPA0")

-- Si vino desde la isla, vuelve a la isla.
fonoIsla.viaje = true
carreraDe(4)
leveltime = leveltime + 5*TICRATE
assert(hudcontiene("2 - VOLVER A LA ISLA"))
assert(not hudcontiene("2 - VOLVER AL INICIO"))
assert(pulsar("2") == true and ordenes[3] == "map MAPA4")
fonoIsla.viaje = false
print("OK celebracion, record y menu")

empezar()

cruzar(306)
cruzar(300)
estado("esperando_salida | CP: 0/3")

cruzar(305)
cruzar(300)
estado("carrera | CP: 0/3 | SIGUIENTE: CP1")

cruzar(311)
cruzar(302)
estado("CP: 0/3 | SIGUIENTE: CP1")

cruzar(317)
cruzar(301)
estado("CP: 0/3 | SIGUIENTE: CP1")

cruzar(308)
cruzar(301)
estado("CP: 1/3 | SIGUIENTE: CP2")

cruzar(301)
cruzar(308)
cruzar(301)
estado("CP: 1/3 | SIGUIENTE: CP2")

print("OK cruces inversos, fuera de orden y repetidos")

hooks.PlayerSpawn(p)
assert(cmd().forwardmove == 0)

gamemap = 100
hooks.MapLoad()
assert(cmd().forwardmove == 50)

dibujos = {}
hooks.HUD(v,p)
assert(#dibujos == 0)
assert(relojMotor)
assert(pulsar("1") == nil and #ordenes == 3)

print("OK reinicio y aislamiento")

-- Anillos: aparecen 60 y vuelven a los diez segundos.
local iniA = assert(src:find("-- === MAPA2: ANILLOS ===", 1, true))
local finA = assert(src:find("-- === FIN ANILLOS MAPA2 ===", iniA, true))

FRACUNIT, ONFLOORZ, MT_RING = 65536, -2147483648, 1
local creados = {}

function P_SpawnMobj(_, _, z, tipo)
    assert(z == ONFLOORZ and tipo == MT_RING)
    local objeto = {valid=true,z=0}
    creados[#creados+1] = objeto
    return objeto
end

hooks = {}
assert(load(src:sub(iniA, finA-1), "ANILLOS"))()

gamemap, leveltime = 100, 0
hooks.MapLoad()
hooks.ThinkFrame()
assert(#creados == 0)

gamemap = 102
hooks.MapLoad()
assert(#creados == 60 and creados[1].z == 16*FRACUNIT)

creados[7].valid = false
hooks.ThinkFrame()
leveltime = 10*TICRATE - 1
hooks.ThinkFrame()
assert(#creados == 60)

leveltime = 10*TICRATE
hooks.ThinkFrame()
hooks.ThinkFrame()
assert(#creados == 61)
print("OK anillos")

-- Menu principal: cada tecla abre su modalidad.
local iniM = assert(src:find(
    'addHook%("KeyDown", function%(evento%)\n'
    .. '    if evento == nil or evento%.repeated == true\n'
    .. '    or menuactive == true or not fonoBienvenidaVisible%(%)', 1))
local finM = assert(src:find('COM_AddCommand("fonotiempo"', iniM, true))

detectives = {menuSilabas=false, ordenRecorrido={"MA","PA","BA","ME"}}
fonoTeclasProduccion = {
    ["1"]="1", ["2"]="2", ["3"]="3", ["4"]="4", ["5"]="5",
    KEYPAD3="3", NUMPAD3="3", KEYPAD4="4", NUMPAD4="4",
    KEYPAD5="5", NUMPAD5="5"
}
consoleplayer = p
fonoBienvenidaIniciada = false
function fonoBienvenidaVisible() return not fonoBienvenidaIniciada end

hooks = {}
assert(load(src:sub(iniM, finM-1), "MENU"))()

local function elegir(teclas)
    fonoBienvenidaIniciada = false
    detectives.menuSilabas = false
    ordenes = {}
    for _,tecla in ipairs(teclas) do pulsar(tecla) end
    return ordenes[1], #ordenes
end

local AVENTURA = "fonoaventura Demo_001 no_registrada"
assert(elegir({"1"}) == AVENTURA)
assert(elegir({"ENTER"}) == AVENTURA)

for _,tecla in ipairs({"3","KEYPAD3","NUMPAD3"}) do
    local orden,total = elegir({tecla,tecla})
    assert(orden == "map MAPA2" and total == 1)
end

for _,tecla in ipairs({"4","KEYPAD4","NUMPAD4"}) do
    local orden,total = elegir({tecla,tecla})
    assert(orden == "map MAPA3" and total == 1)
end

-- Dentro de Detectives, el 3 sigue siendo BA y el 4 sigue siendo ME.
assert(elegir({"2","3"}) == "map MAPA1")
assert(detectives.silabaElegida == "BA")
assert(elegir({"2","4"}) == "map MAPA1")
assert(detectives.silabaElegida == "ME")
assert(select(2, elegir({"2"})) == 0 and detectives.menuSilabas)

for _,tecla in ipairs({"5","KEYPAD5","NUMPAD5"}) do
    local orden,total = elegir({tecla,tecla})
    assert(orden == "map MAPA4" and total == 1)
end
assert(elegir({"2","5"}) == "map MAPA1")
print("OK menu principal")

-- Premios: la carrera se ofrece al terminar cada actividad.
local function cargar(desde, hasta, nombre)
    local a = assert(src:find(desde, 1, true))
    local b = assert(src:find(hasta, a, true))
    hooks, ordenes = {}, {}
    assert(load(src:sub(a, b-1), nombre))()
end

local llamadas = {}
local function anotar(nombre)
    return function() llamadas[#llamadas+1] = nombre end
end

fonoIrAlJuegoLibre = anotar("juego")
fonoRegresarAlMapaEducativo = anotar("inicio")
fonoMostrarResumenAventura = anotar("resumen")
fonoFlujoSesion = {mapaEducativo=100, duracionJuegoSegundos=300}

cargar("-- === PREMIO DE LA AVENTURA ===",
    "-- === FIN PREMIO DE LA AVENTURA ===", "PREMIO")

local function premio(tecla, fase)
    gamemap = 100
    fonoFlujoSesion.fase = fase or "eligiendo_premio"
    llamadas, ordenes = {}, {}
    local usada = pulsar(tecla)
    return usada, table.concat(llamadas, ","), ordenes[1]
end

-- La meta no puede cambiar de mapa sola mientras se elige el premio.
SSF_EXIT, fonoMapaAventura = 4, {sectorMeta=160}
local meta, otro = {tag=160, specialflags=5}, {tag=150, specialflags=4}
sectors = {iterate=function(_, previo)
    if previo == nil then return meta end
    if previo == meta then return otro end
end}
gamemap = 100
hooks.MapLoad()
assert(meta.specialflags == 1 and otro.specialflags == 4)

local usada, hizo, orden = premio("2")
assert(usada and hizo == "resumen" and orden == "map MAPA2")
assert(fonoFlujoSesion.fase == "cambiando_juego")
assert(pulsar("2") == nil and #ordenes == 1)

usada, hizo, orden = premio("1")
assert(usada and hizo == "juego" and orden == nil)
usada, hizo, orden = premio("3")
assert(usada and hizo == "inicio" and orden == nil)
usada, hizo = premio("4")
assert(usada == nil and hizo == "")
usada, hizo = premio("2", "educativa")
assert(usada == nil and hizo == "")

fonoFlujoSesion.fase = "eligiendo_premio"
assert(hudcontiene("1 - JUEGO LIBRE (5 MIN)")
    or hudcontiene("1 - JUEGO LIBRE (5.0 MIN)"))
assert(hudcontiene("2 - CIRCUITO DE CARRERAS"))
assert(cmd().forwardmove == 0)
fonoFlujoSesion.fase = "educativa"
assert(cmd().forwardmove == 50)

-- Menu final de Detectives: el 4 solo sirve si ya hay premio.
cargar("-- Gestionar seleccion.",
    "-- Recuperar el ultimo reporte completado.", "DETECTIVES")

local hayPremio = false
function detectives.menuFinalVisible() return true end
function detectives.premioDisponible() return hayPremio end

sesion = {}
assert(pulsar("4") == true and #ordenes == 0)
assert(pulsar("5") == nil and sesion.menu_accion_tic == nil)

hayPremio = true
assert(pulsar("4") == true and pulsar("4") == true)
assert(#ordenes == 1 and ordenes[1] == "map MAPA2")

-- Una silaba suelta da un quinto del juego libre; el recorrido, todo.
max = math.max
local desde = src:find("function detectives.segundosPremio()", 1, true)
local hasta = src:find("function detectives.menuFinalVisible()", desde, true)
assert(load(src:sub(desde, hasta-1)))()
for _,caso in ipairs({{nil, 300, 60}, {{indice=4}, 300, 300}, {nil, 600, 120}}) do
    sesion, llamadas = {}, {}
    detectives.recorrido = caso[1]
    fonoFlujoSesion.duracionJuegoSegundos = caso[2]
    assert(pulsar("3") == true and llamadas[1] == "juego")
    assert(fonoFlujoSesion.segundosPremio == caso[3])
end
detectives.recorrido = nil

-- El 2 vuelve al menu, o a la isla si vino desde alla.
for _,viaje in ipairs({false, true}) do
    sesion, ordenes = {}, {}
    fonoIsla.viaje = viaje
    assert(pulsar("2") == true and #ordenes == 1)
    assert(ordenes[1] == (viaje and "map MAPA4" or "map MAPA0"))
end
fonoIsla.viaje = false
print("OK premios")
