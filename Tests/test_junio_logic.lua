-- Mecanicas de Junio Sonic sobre un motor simulado.
FRACUNIT, TICRATE, ANG1, ANGLE_90 = 65536, 35, 11930465, 0x40000000
PST_LIVE, pw_carry, SF_RUNONWATER = 0, 1, 8
BT_JUMP, BT_SPIN = 1, 2
PF_SPINDOWN, PF_SPINNING, PF_SLIDING, PF_JUMPED = 1, 2, 4, 8
PF_THOKKED, PF_FULLSTASIS, PF_JUMPDOWN, PF_STARTDASH = 16, 32, 64, 128
S_PLAY_STND, S_PLAY_WALK, S_PLAY_RUN, S_PLAY_DASH = 1, 2, 3, 4
S_PLAY_SPINDASH, S_PLAY_JUMP, S_PLAY_FALL, MT_SPINDUST = 5, 6, 7, 8
S_PLAY_SPRING, S_PLAY_ROLL, MT_THOK, FF_TRANS50 = 9, 10, 11, 0
PF_SHIELDABILITY, ANGLE_180, MFE_UNDERWATER = 256, 0x80000000, 1
MF_ENEMY, MF_MONITOR = 1, 2
sfx_plchrg, sfx_plrles = 1, 2
sfx_cdfm40, sfx_s3ka2, sfx_spndsh = 6, 7, 8
function freeslot() end
sfxinfo = {{}, {}}
skins = {fonojunio = {normalspeed = 36*FRACUNIT, jumpfactor = FRACUNIT}}
min, max, abs, leveltime = math.min, math.max, math.abs, 0

local hooks, sonidos, impulso, enSuelo, dolor = {}, {}, nil, true, false
function addHook(nombre, f) hooks[nombre] = f end
function S_StartSound(_, s) sonidos[s] = (sonidos[s] or 0) + 1 end
function P_IsObjectOnGround() return enSuelo end
function P_PlayerInPain() return dolor end
function P_SpawnMobjFromMobj() return {} end
function P_SpawnGhostMobj() return {} end
function P_SpawnMobj() return {frame = 0} end
function P_MobjFlip() return 1 end
function R_PointToAngle2() return 0 end
function FixedHypot(a, b) return math.floor(math.sqrt(a*a + b*b)) end
function FixedAngle(a) return a//FRACUNIT*ANG1 end
function cos(a) return math.floor(math.cos(math.rad(a/ANG1))*FRACUNIT+.5) end
function sin(a) return math.floor(math.sin(math.rad(a/ANG1))*FRACUNIT+.5) end
function CONS_Printf() end
local comando
function COM_AddCommand(_, f) comando = f end
function P_SetObjectMomZ() end
function P_RandomKey() return 0 end
function P_RandomRange(a) return a end
function FixedMul(a, b) return a*b//FRACUNIT end
function FixedDiv(a, b) return a*FRACUNIT//b end

local mo = {valid = true, skin = "fonojunio", scale = FRACUNIT, momx = 0,
    momy = 0, momz = 0, x = 0, y = 0, z = 0, height = 0, eflags = 0,
    angle = 0, tics = 5, state = S_PLAY_STND}
local p = {mo = mo, playerstate = PST_LIVE, powers = {[pw_carry] = 0},
    pflags = 0, charflags = 0, speed = 0, cmomx = 0, cmomy = 0,
    mindash = 15*FRACUNIT, maxdash = 70*FRACUNIT, drawangle = 0,
    normalspeed = 36*FRACUNIT, jumpfactor = FRACUNIT, aiming = 0,
    actionspd = 60*FRACUNIT,
    cmd = {buttons = 0, angleturn = 0, forwardmove = 0, sidemove = 0}}
mo.player = p
players = {iterate = function(_, previo) if previo == nil then return p end end}
function P_InstaThrust(quien, _, v) if quien == mo then impulso = v end end

local f = assert(io.open("Lua/main.lua")) local src = f:read("a") f:close()
local ini = assert(src:find("-- === JUNIO SONIC ===", 1, true))
local fin = assert(src:find("-- === FIN JUNIO SONIC ===", ini, true))
-- En SRB2 la division es entera.
local codigo = src:sub(ini, fin-1):gsub("([%w%)])/(%d+)", "%1//%2")
assert(load(codigo, "JUNIO"))()

local function tics(n)
    for _ = 1, n do
        p.pflags = p.pflags & ~PF_FULLSTASIS    -- el motor lo borra al mover
        hooks.ThinkFrame()
        leveltime = leveltime + 1
    end
end
local function apretar()
    p.cmd.buttons = BT_SPIN
    local propio = hooks.SpinSpecial(p)
    p.pflags = p.pflags | PF_SPINDOWN
    return propio
end
local function soltar()
    p.cmd.buttons = 0
    p.pflags = p.pflags & ~PF_SPINDOWN
    tics(1)
end

-- En Aventura, Detectives y Rio no hace nada: queda el giro de siempre.
for _, mapa in ipairs({100, 101, 103}) do
    gamemap = mapa
    assert(hooks.SpinSpecial(p) == nil and p.junio_carga == nil)
    tics(200)
    assert(p.normalspeed == 36*FRACUNIT and next(sonidos) == nil)
end

for _, mapa in ipairs({104, 102, 1}) do
    gamemap, sonidos = mapa, {}

    -- Un toque corto parte suave; la carga llena, a 60 y en Dash Mode.
    assert(apretar() == true) tics(5) soltar()
    assert(impulso == 20*FRACUNIT and (p.junio_racha or 0) == 0)
    assert(apretar() == true) tics(200)
    assert(mo.state == S_PLAY_DASH and sonidos[sfx_cdfm40] == 1)
    soltar()
    assert(impulso == 60*FRACUNIT and p.normalspeed == 60*FRACUNIT)
    p.speed = 60*FRACUNIT tics(100)
    assert(p.normalspeed == 60*FRACUNIT)            -- nunca pasa el tope
    assert(p.charflags & SF_RUNONWATER ~= 0 and mo.state == S_PLAY_DASH)

    -- Al frenar vuelve a lo normal.
    p.speed = 0 tics(40)
    assert(p.normalspeed == 36*FRACUNIT and p.charflags == 0)
    assert(p.jumpfactor == FRACUNIT and mo.state ~= S_PLAY_DASH)

    -- Corriendo rapido tres segundos tambien se enciende, una sola vez.
    sonidos, p.speed = {}, 32*FRACUNIT
    tics(3*TICRATE - 1) assert(p.normalspeed == 36*FRACUNIT)
    tics(10) assert(p.normalspeed > 36*FRACUNIT)
    assert(sonidos[sfx_s3ka2] == 1)

    -- Si cambia de mapa a toda velocidad, no llega con turbo.
    gamemap = 100 tics(1)
    assert(p.normalspeed == 36*FRACUNIT and p.charflags == 0)
    gamemap, p.speed, mo.state = mapa, 0, S_PLAY_STND
    tics(60)

    -- Con salto mientras carga, pasa al Spindash con lo que llevaba.
    apretar() tics(10)
    p.cmd.buttons = BT_SPIN|BT_JUMP tics(1)
    assert(p.junio_carga == nil and mo.state == S_PLAY_SPINDASH)
    assert(p.dashspeed == 25*FRACUNIT and p.pflags & PF_STARTDASH ~= 0)
    p.pflags, p.cmd.buttons, mo.state = 0, 0, S_PLAY_STND

    -- Un golpe corta la carga.
    apretar() tics(3) dolor = true tics(1) dolor = false
    assert(p.junio_carga == nil)
    p.pflags, p.cmd.buttons = 0, 0 tics(1)

    -- Corriendo o en el aire, el boton no carga nada.
    p.speed = 20*FRACUNIT assert(hooks.SpinSpecial(p) == nil)
    p.speed, enSuelo = 0, false assert(hooks.SpinSpecial(p) == nil)

    -- Saltar y saltar: en el aire no flota, no frena y no cambia de pose.
    for _, boton in ipairs({BT_JUMP, BT_SPIN}) do
        sonidos, impulso, mo.momz, mo.state = {}, nil, 9*FRACUNIT, S_PLAY_JUMP
        for _ = 1, 10 do
            p.pflags, p.cmd.buttons = PF_JUMPED, boton tics(3)
            p.pflags, p.cmd.buttons = PF_JUMPED|PF_THOKKED, 0 tics(3)
        end
        assert(mo.momz == 9*FRACUNIT and mo.state == S_PLAY_JUMP)
        assert(impulso == nil and next(sonidos) == nil)
    end
    enSuelo, p.pflags, mo.momz, mo.state = true, 0, 0, S_PLAY_STND
    tics(1)
end

-- El segundo salto lo maneja SRB2 (thok), no nosotros.
assert(hooks.AbilitySpecial == nil and hooks.JumpSpinSpecial == nil)

-- El adulto apaga y prende cada mecanica, y cambia el tope.
comando(p, "peelout") assert(hooks.SpinSpecial(p) == nil)
comando(p, "peelout") assert(hooks.SpinSpecial(p) == true)
p.junio_carga = nil
comando(p, "dash") p.speed = 60*FRACUNIT tics(200)
assert(p.normalspeed == 36*FRACUNIT)
comando(p, "dash") comando(p, "tope", "80") tics(400)
assert(p.normalspeed == 80*FRACUNIT)
comando(p, "tope", "500") comando(p, "tope", "x") comando(p) tics(200)
assert(p.normalspeed == 80*FRACUNIT)
p.speed = 0 tics(60)

-- Con otro personaje no se activa.
mo.skin = "sonic"
assert(hooks.SpinSpecial(p) == nil)
print("OK junio sonic")
