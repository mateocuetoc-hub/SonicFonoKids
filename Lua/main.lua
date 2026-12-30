-- Forward declarations FonoKids
local fonoLimpiarObjetosActivos
local registrarCorrecto
local registrarError
local fonoRegistrarDetallePar
local fonoEncolarProduccion
local fonoAvanzarPares
local fonoPrepararEvaluacionPar
local fonoRegistrarProduccion
local fonoEsActividadPares
local fonoPares
local fonoFlujoSesion
local fonoReiniciarFlujo
local fonoCentroActividad
local fonoLimpiarCheckpointsVisuales
local fonoLimpiarObjetosPares
local fonoSetHud
local fonoAplicarSpritePalabra
local fonoConfigurarBancoPorSilaba

local detectives = {
    mapa = 101,
    activo = false,
    objetos = {},
    ordenRecorrido = {"MA", "PA", "BA", "ME"}
}

local fonoBienvenidaIniciada = false

local function fonoBienvenidaVisible()
    return fonoBienvenidaIniciada ~= true
        and fonoFlujoSesion ~= nil
        and gamemap == fonoFlujoSesion.mapaEducativo
        and fonoFlujoSesion.activo ~= true
        and fonoFlujoSesion.fase == "inactiva"
end

-- Los comandos de actividad comparten las mismas reglas de entrada.
-- Las llamadas internas de la aventura no pasan por este registro.
local fonoComandosActividad = {
    fonoquiz = true, fonokids = true, fonoobjetosdemo = true,
    fononivel1 = true, fononivel1auto = true, fononivel1seq = true,
    fonoma = true, fonopa = true, fonoba = true, fonovocab = true,
    fonocomida = true, fonotransporte = true, fonodemo = true,
    fonodemoma = true, fonodemovocab = true, fonoma2 = true,
    fonoparesma = true, fonodemopares = true, fonovocab2 = true,
    fonocomida2 = true, fonotransporte2 = true, fonodemovocab2 = true,
    fonopa2 = true, fonoba2 = true,
    fonodemopa2 = true, fonodemoba2 = true, fonosala1 = true,
    fonosala2 = true
}
local fonoComandosMA = {
    fonoquiz = true, fonokids = true, fonoobjetosdemo = true,
    fononivel1 = true, fononivel1auto = true, fononivel1seq = true
}

-- MAPA2 (carreras), MAPA3 (silabas) y MAPA4 (isla) no usan la
-- aventura clasica.
local function fonoMapaAparte()
    return gamemap >= 102 and gamemap <= 104
end

-- La isla es el centro del juego: se parte ahi y todo vuelve ahi.
-- El menu quedo solo para el adulto, con el comando fonomenu.
-- "origen" recuerda de que nivel viene, para aparecer frente a su portal.
local fonoIsla = {mapa = 104, origen = nil}

function fonoIsla.regreso()
    return "MAPA4"
end

local function fonoRegistrarComando(nombre, accion)
    COM_AddCommand(nombre, function(player, ...)
        if fonoComandosActividad[nombre] == true then
            if fonoMapaAparte() then
                CONS_Printf(player, "Vuelve a MAPA0 para iniciar esa actividad.")
                return
            end
            if player == nil or player.mo == nil or player.mo.valid == false then
                CONS_Printf(player, "Entra a un mapa antes de iniciar una actividad.")
                return
            end
            if fonoFlujoSesion.fase == "juego"
            or fonoFlujoSesion.fase == "cambiando_juego"
            or fonoFlujoSesion.fase == "regresando"
            or fonoFlujoSesion.fase == "reiniciando_educativa" then
                CONS_Printf(player, "Espera el regreso al mapa educativo para iniciar otra actividad.")
                return
            end
            fonoBienvenidaIniciada = true
            fonoLimpiarObjetosActivos()
            fonoReiniciarFlujo()
            if fonoComandosMA[nombre] == true then
                fonoConfigurarBancoPorSilaba("MA")
            end
        end
        accion(player, ...)
    end)

    COM_AddCommand("fonopuertaestado", function(player)

        if gamemap ~= detectives.mapa then
            CONS_Printf(player, "No estas en MAPA1.")
            return
        end

        for sector in sectors.iterate do

            if sector.tag == 210 then

                CONS_Printf(player, "===== ESTADO DE LA PUERTA =====")

                CONS_Printf(player, "Piso: "
                    .. tostring(sector.floorheight / FRACUNIT))

                CONS_Printf(player, "Techo: "
                    .. tostring(sector.ceilingheight / FRACUNIT))

                CONS_Printf(player, "Abierta: "
                    .. tostring(detectives.puertaAbierta))

                CONS_Printf(player, "Busqueda completada: "
                    .. tostring(sesion.completado))

                CONS_Printf(player, "Sector del jugador: "
                    .. tostring(player.mo.subsector.sector.tag))

                return

            end

        end

        CONS_Printf(player, "No se encontro el sector 210.")

    end)
end

print("====================================")
print("Sonic FonoKids v0.0.13 cargado")
print("====================================")

local nombreProyecto = "Sonic FonoKids"
local jugadorDemo = "Nino_001"
local objetivoActual = "MA"

local sesion = {}
local fonoDatosParticipante = { codigo = jugadorDemo, edad = "no_registrada" }

local function iniciarSesion()
    sesion = {
        jugador = fonoDatosParticipante.codigo,
        edad = fonoDatosParticipante.edad,
        producciones_pendientes = {},
        producciones_detalle = {},
        nivel = gamemap,
        actividad = "conciencia_fonologica_silaba_inicial",
        objetivo = objetivoActual,
        intentos = 0,
        correctos = 0,
        errores = 0,
        ayudas = 0,
        completado = false,
        errores_detalle = {},
        tiempo_inicio = leveltime
    }
end

iniciarSesion()

local function tiempoTranscurrido()
    if sesion.tiempo_inicio == nil then
        return 0
    end

    local fin = sesion.tiempo_fin
    if fin == nil then fin = leveltime end
    if fin < sesion.tiempo_inicio then return 0 end
    return (fin - sesion.tiempo_inicio) / TICRATE
end

local function registrarAyuda(player)
    sesion.ayudas = sesion.ayudas + 1
    CONS_Printf(player, "Ayuda: escucha la silaba inicial " .. sesion.objetivo)
end

local function mostrarReporte(player)
    CONS_Printf(player, "========== REPORTE ACTUAL ==========")
    CONS_Printf(player, "Proyecto: " .. nombreProyecto)
    CONS_Printf(player, "Jugador: " .. sesion.jugador)
    CONS_Printf(player, "Nivel: " .. tostring(sesion.nivel))
    CONS_Printf(player, "Actividad: " .. sesion.actividad)
    CONS_Printf(player, "Objetivo: " .. sesion.objetivo)
    CONS_Printf(player, "Intentos: " .. tostring(sesion.intentos))
    CONS_Printf(player, "Correctos: " .. tostring(sesion.correctos))
    CONS_Printf(player, "Errores: " .. tostring(sesion.errores))
    CONS_Printf(player, "Ayudas: " .. tostring(sesion.ayudas))
    CONS_Printf(player, "Tiempo: " .. tostring(tiempoTranscurrido()) .. " segundos")
    CONS_Printf(player, "Completado: " .. tostring(sesion.completado))

    if #sesion.errores_detalle > 0 then
        CONS_Printf(player, "----- Detalle de errores -----")
        for i = 1, #sesion.errores_detalle do
            local e = sesion.errores_detalle[i]
            CONS_Printf(player, tostring(i) .. ". palabra=" .. e.palabra .. " tipo=" .. e.tipo)
        end
    end

    CONS_Printf(player, "===================================")
end

addHook("PlayerSpawn", function(player)
    if fonoMapaAparte() then return end
    if sesion.jugador == nil then
        iniciarSesion()
    end

    if fonoFlujoSesion ~= nil
    and (fonoFlujoSesion.activo == true
    or fonoFlujoSesion.fase == "cambiando_juego"
    or fonoFlujoSesion.fase == "juego"
    or fonoFlujoSesion.fase == "regresando"
    or fonoFlujoSesion.fase == "reiniciando_educativa"
    or fonoFlujoSesion.fase == "finalizada") then
        return
    end

    player.rings = 20

    CONS_Printf(player, "====================================")
    CONS_Printf(player, "Sonic FonoKids activo")
    CONS_Printf(player, "Objetivo: trabajar silaba inicial " .. sesion.objetivo)
    CONS_Printf(player, "Usa fonoaventura Demo_001 5a0m para iniciar el recorrido.")
    CONS_Printf(player, "====================================")
end)

COM_AddCommand("fonostatus", function(player)
    mostrarReporte(player)
end)

COM_AddCommand("fonocorrect", function(player, palabra)
    if palabra == nil or palabra == "" then
        palabra = "mano"
    end

    registrarCorrecto(player, palabra)
end)

COM_AddCommand("fonoerror", function(player, palabra, tipo)
    if palabra == nil or palabra == "" then
        palabra = "pato"
    end

    if tipo == nil or tipo == "" then
        tipo = "distractor_fonologico"
    end

    registrarError(player, palabra, tipo)
end)

COM_AddCommand("fonoayuda", function(player)
    registrarAyuda(player)
end)

COM_AddCommand("fonoreset", function(player)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    iniciarSesion()

    if fonoReiniciarFlujo ~= nil then
        fonoReiniciarFlujo()
    end

    if player ~= nil then player.rings = 20 end
    CONS_Printf(player, "Sesion reiniciada.")
end)

local function mostrarReporteIA(player)
    CONS_Printf(player, "========== DATOS PARA IA ==========")
    CONS_Printf(player, "Proyecto: Sonic FonoKids")
    CONS_Printf(player, "Tipo de reporte: descriptivo_no_clinico")
    CONS_Printf(player, "Jugador anonimo: " .. tostring(sesion.jugador))
    CONS_Printf(player, "Nivel: " .. tostring(sesion.nivel))
    CONS_Printf(player, "Actividad: " .. tostring(sesion.actividad))
    CONS_Printf(player, "Objetivo trabajado: silaba inicial " .. tostring(sesion.objetivo))
    CONS_Printf(player, "Intentos totales: " .. tostring(sesion.intentos))
    CONS_Printf(player, "Respuestas correctas: " .. tostring(sesion.correctos))
    CONS_Printf(player, "Errores: " .. tostring(sesion.errores))
    CONS_Printf(player, "Ayudas usadas: " .. tostring(sesion.ayudas))
    CONS_Printf(player, "Tiempo total aproximado: " .. tostring(tiempoTranscurrido()) .. " segundos")
    CONS_Printf(player, "Nivel completado: " .. tostring(sesion.completado))

    if sesion.intentos > 0 then
        local porcentaje = (sesion.correctos * 100) / sesion.intentos
        CONS_Printf(player, "Porcentaje de logro: " .. tostring(porcentaje) .. "%")
    else
        CONS_Printf(player, "Porcentaje de logro: 0%")
    end

    if #sesion.errores_detalle > 0 then
        CONS_Printf(player, "Detalle de errores:")
        for i = 1, #sesion.errores_detalle do
            local e = sesion.errores_detalle[i]
            CONS_Printf(player, tostring(i) .. ") palabra: " .. tostring(e.palabra) .. " | tipo: " .. tostring(e.tipo))
        end
    else
        CONS_Printf(player, "Detalle de errores: sin errores registrados")
    end

    CONS_Printf(player, "Advertencia: estos datos no constituyen diagnostico.")
    CONS_Printf(player, "Interpretacion: debe realizarla una persona del area fonoaudiologica.")
    CONS_Printf(player, "==================================")
end

COM_AddCommand("fonoia", function(player)
    mostrarReporteIA(player)
end)


-- ================================
-- Banco de palabras Sonic FonoKids
-- ================================

local bancoPalabras = {
    mano = {
        texto = "mano",
        silaba = "MA",
        correcto = true,
        tipo = "objetivo"
    },

    mapa = {
        texto = "mapa",
        silaba = "MA",
        correcto = true,
        tipo = "objetivo"
    },

    mama = {
        texto = "mama",
        silaba = "MA",
        correcto = true,
        tipo = "objetivo"
    },

    masa = {
        texto = "masa",
        silaba = "MA",
        correcto = true,
        tipo = "objetivo"
    },

    pato = {
        texto = "pato",
        silaba = "PA",
        correcto = false,
        tipo = "distractor_fonologico"
    },

    bala = {
        texto = "bala",
        silaba = "BA",
        correcto = false,
        tipo = "distractor_fonologico"
    },

    luna = {
        texto = "luna",
        silaba = "LU",
        correcto = false,
        tipo = "distractor_no_fonologico"
    },

    sopa = {
        texto = "sopa",
        silaba = "SO",
        correcto = false,
        tipo = "distractor_no_fonologico"
    }
}

local function limpiarPalabra(palabra)
    if palabra == nil then
        return nil
    end

    return string.lower(palabra)
end

COM_AddCommand("fonopalabra", function(player, palabra)
    local clave = limpiarPalabra(palabra)

    if clave == nil or clave == "" then
        CONS_Printf(player, "Uso: fonopalabra <palabra>")
        CONS_Printf(player, "Ejemplo: fonopalabra mano")
        return
    end

    local dato = bancoPalabras[clave]

    if dato == nil then
        CONS_Printf(player, "La palabra '" .. clave .. "' no esta registrada en el banco.")
        CONS_Printf(player, "Usa fonolista para ver palabras disponibles.")
        return
    end

    if dato.correcto == true then
        registrarCorrecto(player, dato.texto)
    else
        registrarError(player, dato.texto, dato.tipo)
    end
end)

COM_AddCommand("fonolista", function(player)
    CONS_Printf(player, "===== BANCO DE PALABRAS =====")
    CONS_Printf(player, "Objetivo actual: " .. tostring(sesion.objetivo))
    local correctas, distractores = {}, {}
    for palabra, dato in pairs(bancoPalabras) do
        if dato.correcto == true then
            table.insert(correctas, palabra)
        else
            table.insert(distractores, palabra)
        end
    end
    table.sort(correctas)
    table.sort(distractores)
    CONS_Printf(player, "Correctas: " .. table.concat(correctas, ", "))
    CONS_Printf(player, "Distractores: " .. table.concat(distractores, ", "))
    CONS_Printf(player, "=============================")
end)


-- ================================
-- Reporte descriptivo presentable
-- ================================

local function obtenerPorcentajeLogro()
    if sesion.intentos == nil or sesion.intentos == 0 then
        return 0
    end

    return (sesion.correctos * 100) / sesion.intentos
end

local function obtenerNivelDescriptivo(porcentaje)
    if porcentaje >= 80 then
        return "desempeno alto dentro de la actividad"
    elseif porcentaje >= 50 then
        return "desempeno intermedio dentro de la actividad"
    else
        return "desempeno bajo dentro de la actividad"
    end
end

local function mostrarReporteDescriptivo(player)
    local porcentaje = obtenerPorcentajeLogro()
    local nivel = obtenerNivelDescriptivo(porcentaje)

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "REPORTE DESCRIPTIVO NO CLINICO")
    CONS_Printf(player, "Sesion: " .. tostring(sesion.jugador))
    if sesion.actividad ~= nil and string.find(tostring(sesion.actividad), "vocabulario") ~= nil then
        CONS_Printf(player, "Actividad: vocabulario - categoria " .. tostring(sesion.objetivo))
    elseif sesion.actividad ~= nil and string.find(tostring(sesion.actividad), "eleccion_pares") ~= nil then
        CONS_Printf(player, "Actividad: eleccion entre 2 opciones - silaba inicial " .. tostring(sesion.objetivo))
    elseif sesion.actividad == "detectives_silaba_inicial" then
        CONS_Printf(player, "Actividad: inicio de palabra " .. tostring(sesion.objetivo))
    else
        CONS_Printf(player, "Actividad: silaba inicial " .. tostring(sesion.objetivo))
    end
    CONS_Printf(player, "Intentos: " .. tostring(sesion.intentos))
    CONS_Printf(player, "Correctos: " .. tostring(sesion.correctos))
    CONS_Printf(player, "Errores: " .. tostring(sesion.errores))
    CONS_Printf(player, "Ayudas usadas: " .. tostring(sesion.ayudas))
    CONS_Printf(player, "Logro: " .. tostring(porcentaje) .. "%")
    CONS_Printf(player, "Resultado descriptivo: " .. nivel)

    if sesion.errores > 0 then
        CONS_Printf(player, "Errores observados:")
        for i = 1, #sesion.errores_detalle do
            local e = sesion.errores_detalle[i]
            CONS_Printf(player, "- " .. tostring(e.palabra) .. " / " .. tostring(e.tipo))
        end
    else
        CONS_Printf(player, "Errores observados: no se registraron errores.")
    end

    CONS_Printf(player, "Observacion:")
    CONS_Printf(player, "Estos datos describen el rendimiento dentro del juego.")
    CONS_Printf(player, "No constituyen diagnostico fonoaudiologico.")
    CONS_Printf(player, "La interpretacion debe realizarla una persona del area.")
    CONS_Printf(player, "====================================")
end

COM_AddCommand("fonoreporte", function(player)
    mostrarReporteDescriptivo(player)
end)


-- ================================
-- Modo Quiz: silaba inicial MA
-- ================================

local quizFono = {
    activo = false,
    indice = 1,
    preguntas = {
        "mano",
        "pato",
        "mapa",
        "bala",
        "mama",
        "luna"
    }
}

local function mostrarPreguntaQuiz(player)
    if quizFono.activo == false then
        CONS_Printf(player, "No hay quiz activo. Usa fonoquiz para comenzar.")
        return
    end

    if quizFono.indice > #quizFono.preguntas then
        quizFono.activo = false
        sesion.completado = true
        sesion.tiempo_fin = leveltime
        CONS_Printf(player, "Quiz completado.")
        CONS_Printf(player, "Usa fonoreporte o fonoia para ver resultados.")
        return
    end

    local palabra = quizFono.preguntas[quizFono.indice]

    CONS_Printf(player, "========== PREGUNTA FONOKIDS ==========")
    CONS_Printf(player, "Pregunta " .. tostring(quizFono.indice) .. " de " .. tostring(#quizFono.preguntas))
    CONS_Printf(player, "La palabra '" .. palabra .. "' comienza con " .. tostring(objetivoActual) .. "?")
    CONS_Printf(player, "Responde con: fonoquizsi o fonoquizno")
    CONS_Printf(player, "=======================================")
end

local function responderQuiz(player, respuestaSi)
    if quizFono.activo == false then
        CONS_Printf(player, "No hay quiz activo. Usa fonoquiz para comenzar.")
        return
    end

    local palabra = quizFono.preguntas[quizFono.indice]
    local dato = bancoPalabras[palabra]

    if dato == nil then
        CONS_Printf(player, "Error: palabra no registrada en banco.")
        return
    end

    local respuestaCorrecta = false

    if respuestaSi == true and dato.correcto == true then
        respuestaCorrecta = true
    elseif respuestaSi == false and dato.correcto == false then
        respuestaCorrecta = true
    end

    if respuestaCorrecta == true then
        registrarCorrecto(player, dato.texto)
        CONS_Printf(player, "Respuesta correcta.")
    else
        local tipoError = dato.tipo

        if dato.correcto == true then
            tipoError = "rechazo_palabra_objetivo"
        else
            tipoError = "falso_positivo_" .. tostring(dato.tipo)
        end

        registrarError(player, dato.texto, tipoError)
        CONS_Printf(player, "Respuesta incorrecta.")
    end

    quizFono.indice = quizFono.indice + 1
    mostrarPreguntaQuiz(player)
end

fonoRegistrarComando("fonoquiz", function(player)
    iniciarSesion()
    sesion.total_esperado = #quizFono.preguntas
    sesion.reporte_auto_mostrado = false
    quizFono.activo = true
    quizFono.indice = 1

    CONS_Printf(player, "Modo quiz iniciado.")
    CONS_Printf(player, "Objetivo: identificar si la palabra comienza con " .. tostring(objetivoActual))
    mostrarPreguntaQuiz(player)
end)

COM_AddCommand("fonoquizsi", function(player)
    responderQuiz(player, true)
end)

COM_AddCommand("fonoquizno", function(player)
    responderQuiz(player, false)
end)

COM_AddCommand("fonoquizpregunta", function(player)
    mostrarPreguntaQuiz(player)
end)


-- ================================
-- Inicio rapido Sonic FonoKids
-- ================================

local function mostrarInstruccionesFonoKids(player)
    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "Actividad: conciencia fonologica")
    CONS_Printf(player, "Objetivo: identificar palabras que comienzan con MA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Comandos principales:")
    CONS_Printf(player, "fonokids       -> inicia la actividad")
    CONS_Printf(player, "fonoquiz       -> inicia el quiz")
    CONS_Printf(player, "fonoquizsi     -> responder SI")
    CONS_Printf(player, "fonoquizno     -> responder NO")
    CONS_Printf(player, "fonoreporte    -> ver reporte descriptivo")
    CONS_Printf(player, "fonoia         -> ver datos para IA")
    CONS_Printf(player, "fonolista      -> ver banco de palabras")
    CONS_Printf(player, "fonoreset      -> reiniciar sesion")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Este juego no diagnostica.")
    CONS_Printf(player, "Los datos deben ser interpretados por una persona del area fonoaudiologica.")
    CONS_Printf(player, "====================================")
end

COM_AddCommand("fonoayuda2", function(player)
    mostrarInstruccionesFonoKids(player)
end)

fonoRegistrarComando("fonokids", function(player)
    mostrarInstruccionesFonoKids(player)
    iniciarSesion()
    sesion.total_esperado = #quizFono.preguntas
    sesion.reporte_auto_mostrado = false
    quizFono.activo = true
    quizFono.indice = 1

    CONS_Printf(player, "Sesion iniciada.")
    CONS_Printf(player, "Comenzando quiz...")
    mostrarPreguntaQuiz(player)
end)


-- ================================
-- Objetos educativos tocables
-- ================================

freeslot("MT_FONO_OBJETO")

mobjinfo[MT_FONO_OBJETO] = {
    spawnstate = mobjinfo[MT_RING].spawnstate,
    radius = 16*FRACUNIT,
    height = 32*FRACUNIT,
    flags = MF_SPECIAL|MF_NOGRAVITY
}

local objetosFono = {}

local function crearObjetoFono(player, palabra, indice)
    if player == nil or player.mo == nil or player.mo.valid == false then
        CONS_Printf(player, "No se pudo crear el objeto: jugador no valido.")
        return
    end

    local clave = limpiarPalabra(palabra)

    if clave == nil or clave == "" then
        clave = "mano"
    end

    if bancoPalabras[clave] == nil then
        CONS_Printf(player, "La palabra '" .. clave .. "' no existe en el banco.")
        CONS_Printf(player, "Usa fonolista para ver palabras disponibles.")
        return
    end

    if indice == nil then
        indice = 0
    end

    local distancia = (96 + indice * 80) * FRACUNIT
    local x = player.mo.x + distancia
    local y = player.mo.y
    local z = player.mo.z + 32*FRACUNIT

    local objeto = P_SpawnMobj(x, y, z, MT_FONO_OBJETO)

    if objeto == nil then
        CONS_Printf(player, "No se pudo crear el objeto educativo.")
        return
    end

    objeto.fono_palabra = clave
    objetosFono[objeto] = clave
    fonoAplicarSpritePalabra(objeto, clave)
    fonoSetHud(player, "OBJETO: " .. string.upper(clave),
        "OBJETIVO: " .. tostring(objetivoActual), TICRATE * 8)

    CONS_Printf(player, "Objeto educativo creado: " .. clave)
    return objeto
end

local function procesarObjetoFono(special, toucher)
    if special == nil or special.valid == false
    or special.fono_consumido == true
    or toucher == nil or toucher.player == nil then
        return true
    end

    local player = toucher.player

    if special.fono_detectives == true then
        return detectives.tocar(special,player)
    end

    local palabra = special.fono_palabra

    if palabra == nil then
        palabra = objetosFono[special]
    end

    if palabra == nil then
        return true
    end

    local dato = bancoPalabras[palabra]

    if dato == nil then
        CONS_Printf(player, "Objeto con palabra no registrada: " .. tostring(palabra))
        return true
    end

    -- Marcar antes del registro: el avance puede retirar ambas tarjetas.
    special.fono_consumido = true
    objetosFono[special] = nil

    if dato.correcto == true then
        registrarCorrecto(player, dato.texto)
    else
        registrarError(player, dato.texto, dato.tipo)
    end

    if special.valid then
        P_RemoveMobj(special)
    end

    return true
end

addHook("TouchSpecial", procesarObjetoFono, MT_FONO_OBJETO)

-- Tambien liberar referencias cuando el motor retire un objeto.
addHook("MobjRemoved", function(objeto)
    objetosFono[objeto] = nil
end, MT_FONO_OBJETO)

COM_AddCommand("fonoobj", function(player, palabra)
    crearObjetoFono(player, palabra, 4)
end)

fonoRegistrarComando("fonoobjetosdemo", function(player)
    iniciarSesion()
    crearObjetoFono(player, "mano", 0)
    crearObjetoFono(player, "mapa", 1)
    crearObjetoFono(player, "pato", 2)
    crearObjetoFono(player, "bala", 3)
    CONS_Printf(player, "Demo creada: mano, mapa, pato, bala.")
end)


-- ================================
-- Nivel educativo 1: silaba MA
-- ================================

fonoRegistrarComando("fononivel1", function(player)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    iniciarSesion()

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "NIVEL 1: Bosque de la silaba MA")
    CONS_Printf(player, "Objetivo educativo:")
    CONS_Printf(player, "Toca las palabras que comienzan con MA.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Palabras objetivo:")
    CONS_Printf(player, "- mano")
    CONS_Printf(player, "- mapa")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Distractores:")
    CONS_Printf(player, "- pato")
    CONS_Printf(player, "- bala")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Al terminar, escribe fonoreporte o fonoia.")
    CONS_Printf(player, "====================================")

    crearObjetoFono(player, "mano", 0)
    crearObjetoFono(player, "mapa", 1)
    crearObjetoFono(player, "pato", 2)
    crearObjetoFono(player, "bala", 3)
end)


-- ================================
-- Nivel 1 automatico con cierre de actividad
-- ================================

local function revisarCierreActividad(player)
    if sesion.total_esperado == nil then
        return
    end

    if sesion.reporte_auto_mostrado == true then
        return
    end

    if sesion.intentos >= sesion.total_esperado then
        sesion.completado = true
        sesion.tiempo_fin = leveltime
        sesion.reporte_auto_mostrado = true

        CONS_Printf(player, "Actividad finalizada automaticamente.")
        CONS_Printf(player, "Mostrando reporte descriptivo...")

        mostrarReporteDescriptivo(player)
    end
end

fonoRegistrarComando("fononivel1auto", function(player)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    iniciarSesion()

    sesion.total_esperado = 4
    sesion.reporte_auto_mostrado = false

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "NIVEL 1 AUTO: Bosque de la silaba MA")
    CONS_Printf(player, "Objetivo: toca las palabras que comienzan con MA.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Palabras objetivo:")
    CONS_Printf(player, "- mano")
    CONS_Printf(player, "- mapa")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Distractores:")
    CONS_Printf(player, "- pato")
    CONS_Printf(player, "- bala")
    CONS_Printf(player, " ")
    CONS_Printf(player, "El reporte aparecera automaticamente al tocar los 4 objetos.")
    CONS_Printf(player, "====================================")

    crearObjetoFono(player, "mano", 0)
    crearObjetoFono(player, "mapa", 1)
    crearObjetoFono(player, "pato", 2)
    crearObjetoFono(player, "bala", 3)
end)

COM_AddCommand("fonoprogreso", function(player)
    CONS_Printf(player, "========== PROGRESO FONOKIDS ==========")
    CONS_Printf(player, "Intentos: " .. tostring(sesion.intentos))
    CONS_Printf(player, "Correctos: " .. tostring(sesion.correctos))
    CONS_Printf(player, "Errores: " .. tostring(sesion.errores))

    if sesion.total_esperado ~= nil then
        CONS_Printf(player, "Total esperado: " .. tostring(sesion.total_esperado))
    else
        CONS_Printf(player, "Total esperado: no definido")
    end

    CONS_Printf(player, "Completado: " .. tostring(sesion.completado))
    CONS_Printf(player, "=======================================")
end)


-- ================================
-- Nivel 1 secuencial: un objeto a la vez
-- ================================

local nivelSecuencial = {
    activo = false,
    indice = 1,
    palabras = {
        "mano",
        "mapa",
        "pato",
        "bala"
    }
}

local function crearSiguienteObjetoSecuencial(player)
    if nivelSecuencial.activo == false then
        return
    end

    if nivelSecuencial.indice > #nivelSecuencial.palabras then
        nivelSecuencial.activo = false
        return
    end

    local palabra = nivelSecuencial.palabras[nivelSecuencial.indice]
    local dato = bancoPalabras[palabra]

    CONS_Printf(player, "========== OBJETO FONOKIDS ==========")
    CONS_Printf(player, "Objeto " .. tostring(nivelSecuencial.indice) .. " de " .. tostring(#nivelSecuencial.palabras))
    CONS_Printf(player, "Palabra actual: " .. tostring(palabra))

    if dato ~= nil and dato.correcto == true then
        CONS_Printf(player, "Esta palabra comienza con " .. tostring(objetivoActual) .. ".")
    else
        CONS_Printf(player, "Esta palabra NO comienza con " .. tostring(objetivoActual) .. ".")
    end

    CONS_Printf(player, "Toca el objeto para responder.")
    CONS_Printf(player, "=====================================")

    crearObjetoFono(player, palabra, 4)
end

fonoRegistrarComando("fononivel1seq", function(player)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    iniciarSesion()

    nivelSecuencial.palabras = { "mano", "mapa", "pato", "bala" }
    sesion.total_esperado = 4
    sesion.reporte_auto_mostrado = false

    nivelSecuencial.activo = true
    nivelSecuencial.indice = 1

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "NIVEL 1 SECUENCIAL: silaba MA")
    CONS_Printf(player, "Aparecera un objeto a la vez.")
    CONS_Printf(player, "El sistema registrara si la palabra corresponde o no a la silaba MA.")
    CONS_Printf(player, "Al terminar, el reporte aparecera automaticamente.")
    CONS_Printf(player, "====================================")

    crearSiguienteObjetoSecuencial(player)
end)


-- ================================
-- HUD VISUAL FONOKIDS
-- ================================

fonoSetHud = function(player, linea1, linea2, tiempo)
    if player == nil then
        return
    end

    player.fono_hud_linea1 = tostring(linea1 or "")
    player.fono_hud_linea2 = tostring(linea2 or "")
    player.fono_hud_timer = tiempo or TICRATE * 5
end

local FONO_HUD_ENTRADA = 12 -- Duracion en tics: aproximadamente 0,34 s.

local function fonoTextoHud(player)
    if fonoMapaAparte() then return nil end
    if gamemap == detectives.mapa
    and detectives.activo == true then

        local progreso = tostring(sesion.correctos) .. "/" .. tostring(sesion.total_esperado)

        if detectives.recorrido ~= nil then
            progreso = progreso .. " | RONDA "
                .. tostring(detectives.recorrido.indice)
                .. "/" .. tostring(#detectives.ordenRecorrido)
        end

        if #sesion.producciones_pendientes > 0 then

            local palabra = sesion.producciones_pendientes[1]

            return "AHORA DI: " .. string.upper(palabra),
                "ADULTO: REGISTRA 1-5",
                "ENCONTRADOS: " .. progreso

        end

        if sesion.completado == true then

            if sesion.meta_alcanzada == true then

                return "FELICITACIONES, DETECTIVE!",
                    "MISION COMPLETADA",
                    "ENCONTRADOS: " .. progreso

            end

            if detectives.puertaAbierta == true then

                return "BUSQUEDA COMPLETADA",
                    "META DESBLOQUEADA",
                    "VE HACIA LA PUERTA"

            end

            return "MUY BIEN!",
                "ABRIENDO LA PUERTA...",
                "ENCONTRADOS: " .. progreso

        end

        if player.fono_hud_timer ~= nil
        and player.fono_hud_timer > 0 then
            return player.fono_hud_linea1 or "",
                player.fono_hud_linea2 or "",
                "ENCONTRADOS: " .. progreso
        end

        return "EMPIEZAN CON " .. tostring(sesion.objetivo),
            "ENCONTRADOS: " .. progreso,
            "TOCA UNA IMAGEN"

    end

    if fonoFlujoSesion ~= nil then
        local fase = fonoFlujoSesion.fase
        if fase == "juego" or fase == "cambiando_juego"
        or fase == "regresando" or fase == "reiniciando_educativa" then
            return nil
        end
    end

    if fonoPares ~= nil and fonoPares.activo == true then
        if fonoPares.esperandoEvaluacion == true then
            return "AHORA DI: "
                .. string.upper(tostring(fonoPares.palabraObjetivo or "")),
                "ADULTO: 1 OK | 2 OMISION | 3 SUST.",
                "4 DISTORSION | 5 CON AYUDA"
        elseif fonoPares.esperandoSiguiente == true then
            return "PREPARANDO SIGUIENTE...", "", ""
        end

        local objetivo = string.upper(tostring(fonoPares.objetivo or ""))
        if fonoPares.modo == "categoria" then
            return "BUSCA: " .. objetivo, "TOCA UNA IMAGEN", ""
        end
        return "EMPIEZA CON: " .. objetivo, "TOCA UNA IMAGEN", ""
    end

    if player.fono_hud_timer ~= nil and player.fono_hud_timer > 0 then
        return player.fono_hud_linea1 or "", player.fono_hud_linea2 or "", ""
    end
    return nil
end

addHook("ThinkFrame", function()
    for player in players.iterate do
        if player.fono_hud_timer ~= nil and player.fono_hud_timer > 0 then
            player.fono_hud_timer = player.fono_hud_timer - 1
        end

        local l1, l2, l3 = fonoTextoHud(player)
        local anim = player.fono_hud_anim

        if l1 == nil then
            player.fono_hud_anim = nil
        elseif anim == nil or anim.mapa ~= gamemap
        or anim.linea1 ~= l1 or anim.linea2 ~= l2 or anim.linea3 ~= l3 then
            player.fono_hud_anim = {
                linea1 = l1, linea2 = l2, linea3 = l3,
                tics = 0, mapa = gamemap
            }
        elseif anim.tics < FONO_HUD_ENTRADA then
            anim.tics = anim.tics + 1
        end
    end
end)

addHook("HUD", function(v, player)
    if player == nil then return end
    local anim = player.fono_hud_anim
    if anim == nil then return end

    local avance = anim.tics * FRACUNIT / FONO_HUD_ENTRADA
    local x = 312 * FRACUNIT + ease.outquad(avance, 8 * FRACUNIT, 0)
    local transparencia = 7 - (anim.tics * 7 / FONO_HUD_ENTRADA)
    local flags = V_SNAPTOTOP|V_SNAPTORIGHT
        |(transparencia << V_ALPHASHIFT)

    v.drawString(x, 8 * FRACUNIT, anim.linea1, flags, "thin-fixed-right")
    if anim.linea2 ~= "" then
        v.drawString(x, 20 * FRACUNIT, anim.linea2, flags, "small-fixed-right")
    end
    if anim.linea3 ~= "" then
        v.drawString(x, 28 * FRACUNIT, anim.linea3, flags, "small-fixed-right")
    end
end, "game")

COM_AddCommand("fonohudtest", function(player)
    fonoSetHud(player, "OBJETO: MANO", "OBJETIVO: MA", TICRATE * 6)
    CONS_Printf(player, "HUD FonoKids probado.")
end)


-- ================================
-- Feedback infantil FonoKids
-- ================================

local function fonoTextoPalabra(palabra)
    return string.upper(tostring(palabra or ""))
end

local function fonoMostrarFeedbackCorrecto(player, palabra)
    local p = fonoTextoPalabra(palabra)
    local objetivo = tostring(sesion.objetivo or objetivoActual)

    CONS_Printf(player, "¡Muy bien! " .. p .. " empieza con " .. objetivo .. ".")
    CONS_Printf(player, "¡Sigue asi!")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "MUY BIEN: " .. p, "EMPIEZA CON " .. objetivo, TICRATE * 4)
    end
end

local function fonoMostrarFeedbackError(player, palabra)
    local p = fonoTextoPalabra(palabra)
    local objetivo = tostring(sesion.objetivo or objetivoActual)

    CONS_Printf(player, "Buen intento. " .. p .. " no empieza con " .. objetivo .. ".")
    CONS_Printf(player, "Busquemos una palabra que suene con " .. objetivo .. ".")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "BUEN INTENTO: " .. p, "NO EMPIEZA CON " .. objetivo, TICRATE * 4)
    end
end

-- ================================
-- Niveles por silaba: MA / PA / BA
-- ================================

-- Ampliacion del banco de palabras
bancoPalabras["pala"] = {
    texto = "pala",
    silaba = "PA",
    correcto = false,
    tipo = "distractor_fonologico"
}

bancoPalabras["papa"] = {
    texto = "papa",
    silaba = "PA",
    correcto = false,
    tipo = "distractor_fonologico"
}

bancoPalabras["barco"] = {
    texto = "barco",
    silaba = "BA",
    correcto = false,
    tipo = "distractor_fonologico"
}

bancoPalabras["banco"] = {
    texto = "banco",
    silaba = "BA",
    correcto = false,
    tipo = "distractor_fonologico"
}

bancoPalabras["ballena"] = {
    texto = "ballena",
    silaba = "BA",
    correcto = false,
    tipo = "distractor_fonologico"
}

local function fonoEsSilabaCercana(silaba)
    if silaba == "MA" then
        return true
    elseif silaba == "PA" then
        return true
    elseif silaba == "BA" then
        return true
    end

    return false
end

fonoConfigurarBancoPorSilaba = function(silabaObjetivo)
    objetivoActual = silabaObjetivo

    for clave, dato in pairs(bancoPalabras) do
        if dato.silaba == silabaObjetivo then
            dato.correcto = true
            dato.tipo = "objetivo"
        else
            dato.correcto = false

            if fonoEsSilabaCercana(dato.silaba) == true then
                dato.tipo = "distractor_fonologico"
            else
                dato.tipo = "distractor_no_fonologico"
            end
        end
    end
end

local function fonoIniciarNivelSilaba(player, silabaObjetivo, palabrasNivel, nombreNivel)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    fonoConfigurarBancoPorSilaba(silabaObjetivo)
    iniciarSesion()

    sesion.objetivo = silabaObjetivo
    sesion.actividad = "conciencia_fonologica_silaba_inicial_" .. silabaObjetivo
    sesion.total_esperado = #palabrasNivel
    sesion.reporte_auto_mostrado = false

    nivelSecuencial.activo = true
    nivelSecuencial.indice = 1
    nivelSecuencial.palabras = palabrasNivel

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, nombreNivel)
    CONS_Printf(player, "Objetivo: identificar palabras con silaba inicial " .. silabaObjetivo)
    CONS_Printf(player, "Aparecera un objeto a la vez.")
    CONS_Printf(player, "Toca el objeto para registrar la respuesta.")
    CONS_Printf(player, "El reporte aparecera automaticamente al finalizar.")
    CONS_Printf(player, "====================================")

    crearSiguienteObjetoSecuencial(player)
end

fonoRegistrarComando("fonoma", function(player)
    fonoIniciarNivelSilaba(player, "MA", {
        "mano",
        "mapa",
        "pato",
        "bala"
    }, "NIVEL MA: Bosque de la silaba MA")
end)

fonoRegistrarComando("fonopa", function(player)
    fonoIniciarNivelSilaba(player, "PA", {
        "pato",
        "pala",
        "mano",
        "bala"
    }, "NIVEL PA: Camino de la silaba PA")
end)

fonoRegistrarComando("fonoba", function(player)
    fonoIniciarNivelSilaba(player, "BA", {
        "bala",
        "barco",
        "pato",
        "mano"
    }, "NIVEL BA: Puente de la silaba BA")
end)

COM_AddCommand("fononiveles", function(player)
    CONS_Printf(player, "========== NIVELES FONOKIDS ==========")
    CONS_Printf(player, "fonoma -> actividad con silaba MA")
    CONS_Printf(player, "fonopa -> actividad con silaba PA")
    CONS_Printf(player, "fonoba -> actividad con silaba BA")
    CONS_Printf(player, "fononivel1seq -> nivel secuencial original MA")
    CONS_Printf(player, "fononivel1auto -> nivel automatico original MA")
    CONS_Printf(player, "======================================")
end)


-- ================================
-- Datos estructurados para IA
-- ================================

local function fonoPorcentajeSeguro()
    return obtenerPorcentajeLogro()
end

local function fonoJSONSeguro(valor)
    local texto = tostring(valor or "")

    texto = string.gsub(texto, "\\", "\\\\")
    texto = string.gsub(texto, '"', '\\"')

    texto = string.gsub(texto, "[%z\1-\31]", function(caracter)
        return string.format("\\u%04x", string.byte(caracter))
    end)
    return texto
end

local function fonoMostrarJSON(player, datos, interno)
    local sesion = datos or sesion
    local porcentaje = 0

    if sesion.intentos ~= nil and sesion.intentos > 0 then
        porcentaje = (sesion.correctos * 100) / sesion.intentos
    end

    if interno ~= true then
        CONS_Printf(player, "========== COPIAR DESDE AQUI ==========")
    end
    CONS_Printf(player, "{")
    CONS_Printf(player, '  "proyecto": "Sonic FonoKids",')
    CONS_Printf(player, '  "tipo_reporte": "descriptivo_no_clinico",')
    CONS_Printf(player, '  "jugador_anonimo": "' .. fonoJSONSeguro(sesion.jugador) .. '",')
    CONS_Printf(player, '  "edad": "' .. fonoJSONSeguro(sesion.edad or "no_registrada") .. '",')
    CONS_Printf(player, '  "actividad": "' .. fonoJSONSeguro(sesion.actividad) .. '",')
    CONS_Printf(player, '  "objetivo": "' .. fonoJSONSeguro(sesion.objetivo) .. '",')
    CONS_Printf(player, '  "nivel": "' .. tostring(sesion.nivel) .. '",')
    CONS_Printf(player, '  "intentos_totales": ' .. tostring(sesion.intentos) .. ',')
    CONS_Printf(player, '  "respuestas_correctas": ' .. tostring(sesion.correctos) .. ',')
    CONS_Printf(player, '  "errores": ' .. tostring(sesion.errores) .. ',')
    CONS_Printf(player, '  "ayudas_usadas": ' .. tostring(sesion.ayudas) .. ',')
    CONS_Printf(player, '  "porcentaje_logro": ' .. tostring(porcentaje) .. ',')
    CONS_Printf(player, '  "completado": ' .. tostring(sesion.completado == true) .. ',')

    if sesion.actividad == "detectives_silaba_inicial" then

        CONS_Printf(player, '  "meta_alcanzada": '
            .. tostring(sesion.meta_alcanzada == true) .. ',')

    end

    CONS_Printf(player, '  "advertencia": "Este reporte no constituye diagnostico fonoaudiologico.",')
    CONS_Printf(player, '  "errores_detalle": [')

    if sesion.errores_detalle ~= nil and #sesion.errores_detalle > 0 then
        for i = 1, #sesion.errores_detalle do
            local e = sesion.errores_detalle[i]
            local coma = ","

            if i == #sesion.errores_detalle then
                coma = ""
            end

            CONS_Printf(player, '    { "palabra": "' .. fonoJSONSeguro(e.palabra) .. '", "tipo": "' .. fonoJSONSeguro(e.tipo) .. '" }' .. coma)
        end
    end

    CONS_Printf(player, "  ],")
    CONS_Printf(player, '  "pares_detalle": [')
    local detalles = sesion.pares_detalle or {}
    for i = 1, #detalles do
        local detalle = detalles[i]
        local coma = ","
        if i == #detalles then coma = "" end
        CONS_Printf(player, '    { "numero": ' .. tostring(detalle.numero)
            .. ', "izquierda": "' .. fonoJSONSeguro(detalle.izquierda)
            .. '", "derecha": "' .. fonoJSONSeguro(detalle.derecha)
            .. '", "seleccion": "' .. fonoJSONSeguro(detalle.seleccion)
            .. '", "esperado": "' .. fonoJSONSeguro(detalle.esperado)
            .. '", "resultado": "' .. fonoJSONSeguro(detalle.resultado)
            .. '", "tipo": "' .. fonoJSONSeguro(detalle.tipo) .. '" }' .. coma)
    end
    CONS_Printf(player, "  ],")
    CONS_Printf(player, '  "producciones_orales": [')

    if sesion.producciones_detalle ~= nil and #sesion.producciones_detalle > 0 then
        for i = 1, #sesion.producciones_detalle do
            local produccion = sesion.producciones_detalle[i]
            local coma = ","

            if i == #sesion.producciones_detalle then
                coma = ""
            end

            CONS_Printf(player, '    { "palabra": "' .. fonoJSONSeguro(produccion.palabra) .. '", "resultado": "' .. fonoJSONSeguro(produccion.resultado) .. '", "nota": "' .. fonoJSONSeguro(produccion.nota) .. '" }' .. coma)
        end
    end

    CONS_Printf(player, "  ]")
    CONS_Printf(player, "}")
    if interno ~= true then
        CONS_Printf(player, "========== COPIAR HASTA AQUI ==========")
    end
end

function detectives.mostrarRecorridoJSON(player, reportes)

    if reportes == nil or #reportes == 0 then
        CONS_Printf(player, "No hay rondas completadas.")
        return
    end

    local intentos, correctos, errores, ayudas = 0, 0, 0, 0

    for _, r in ipairs(reportes) do
        intentos = intentos + r.intentos
        correctos = correctos + r.correctos
        errores = errores + r.errores
        ayudas = ayudas + r.ayudas
    end

    local logro = 0
    if intentos > 0 then logro = correctos * 100 / intentos end

    CONS_Printf(player, "========== COPIAR DESDE AQUI ==========")
    CONS_Printf(player, "{")
    CONS_Printf(player, '  "proyecto": "Sonic FonoKids",')
    CONS_Printf(player, '  "actividad": "detectives_recorrido_completo",')
    CONS_Printf(player, '  "tipo_reporte": "descriptivo_no_clinico",')
    CONS_Printf(player, '  "rondas_completadas": ' .. tostring(#reportes) .. ',')
    CONS_Printf(player, '  "rondas_esperadas": ' .. tostring(#detectives.ordenRecorrido) .. ',')
    CONS_Printf(player, '  "intentos_totales": ' .. tostring(intentos) .. ',')
    CONS_Printf(player, '  "respuestas_correctas": ' .. tostring(correctos) .. ',')
    CONS_Printf(player, '  "errores": ' .. tostring(errores) .. ',')
    CONS_Printf(player, '  "ayudas_usadas": ' .. tostring(ayudas) .. ',')
    CONS_Printf(player, '  "porcentaje_logro": ' .. tostring(logro) .. ',')
    CONS_Printf(player, '  "completado": '
        .. tostring(#reportes == #detectives.ordenRecorrido) .. ',')
    CONS_Printf(player, '  "advertencia": "No constituye diagnostico fonoaudiologico.",')
    CONS_Printf(player, '  "rondas": [')

    for i, r in ipairs(reportes) do
        fonoMostrarJSON(player, r, true)
        if i < #reportes then CONS_Printf(player, ",") end
    end

    CONS_Printf(player, "  ]")
    CONS_Printf(player, "}")
    CONS_Printf(player, "========== COPIAR HASTA AQUI ==========")
end

COM_AddCommand("fonorecorridojson", function(player)
    detectives.mostrarRecorridoJSON(player, detectives.ultimasRondas)
end)

COM_AddCommand("fonojson", function(player)
    fonoMostrarJSON(player)
end)

COM_AddCommand("fonocopia", function(player)
    CONS_Printf(player, "Usa el comando fonojson y copia el bloque entre:")
    CONS_Printf(player, "COPIAR DESDE AQUI / COPIAR HASTA AQUI")
    CONS_Printf(player, "Luego pegalo en la IA junto al prompt de Reports/prompt_reporte_ia.md")
end)


-- ================================
-- Modulo de vocabulario: categorias semanticas
-- ================================

-- Agregar categoria a palabras existentes
if bancoPalabras["pato"] ~= nil then
    bancoPalabras["pato"].categoria = "animal"
end

if bancoPalabras["sopa"] ~= nil then
    bancoPalabras["sopa"].categoria = "comida"
end

if bancoPalabras["mano"] ~= nil then
    bancoPalabras["mano"].categoria = "parte_cuerpo"
end

if bancoPalabras["mapa"] ~= nil then
    bancoPalabras["mapa"].categoria = "objeto"
end

if bancoPalabras["bala"] ~= nil then
    bancoPalabras["bala"].categoria = "objeto"
end

-- Nuevas palabras para vocabulario
bancoPalabras["gato"] = {
    texto = "gato",
    silaba = "GA",
    categoria = "animal",
    correcto = false,
    tipo = "distractor_categoria"
}

bancoPalabras["perro"] = {
    texto = "perro",
    silaba = "PE",
    categoria = "animal",
    correcto = false,
    tipo = "distractor_categoria"
}

bancoPalabras["mesa"] = {
    texto = "mesa",
    silaba = "ME",
    categoria = "objeto",
    correcto = false,
    tipo = "distractor_categoria"
}

bancoPalabras["auto"] = {
    texto = "auto",
    silaba = "AU",
    categoria = "transporte",
    correcto = false,
    tipo = "distractor_categoria"
}

local vocabSecuencial = {
    activo = false,
    indice = 1,
    categoriaObjetivo = "animal",
    palabras = {
        "pato",
        "gato",
        "perro",
        "mesa",
        "auto",
        "sopa"
    }
}

local function fonoConfigurarBancoPorCategoria(categoriaObjetivo)
    for clave, dato in pairs(bancoPalabras) do
        if dato.categoria == categoriaObjetivo then
            dato.correcto = true
            dato.tipo = "objetivo_categoria"
        else
            dato.correcto = false
            dato.tipo = "distractor_categoria"
        end
    end
end

local crearSiguienteObjetoVocabulario

fonoRegistrarComando("fonovocab", function(player)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    fonoConfigurarBancoPorCategoria("animal")

    iniciarSesion()

    sesion.actividad = "vocabulario_categoria_animales"
    sesion.objetivo = "ANIMALES"
    sesion.total_esperado = 6
    sesion.reporte_auto_mostrado = false

    vocabSecuencial.activo = true
    vocabSecuencial.indice = 1
    vocabSecuencial.categoriaObjetivo = "animal"
    vocabSecuencial.palabras = { "pato", "gato", "perro", "mesa", "auto", "sopa" }

    if nivelSecuencial ~= nil then
        nivelSecuencial.activo = false
    end

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "NIVEL VOCABULARIO: Animales")
    CONS_Printf(player, "Objetivo educativo:")
    CONS_Printf(player, "Toca solo palabras que sean ANIMALES.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Animales:")
    CONS_Printf(player, "- pato")
    CONS_Printf(player, "- gato")
    CONS_Printf(player, "- perro")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Distractores:")
    CONS_Printf(player, "- mesa")
    CONS_Printf(player, "- auto")
    CONS_Printf(player, "- sopa")
    CONS_Printf(player, " ")
    CONS_Printf(player, "El reporte aparecera automaticamente al terminar.")
    CONS_Printf(player, "====================================")

    crearSiguienteObjetoVocabulario(player)
end)

COM_AddCommand("fonovocablista", function(player)
    CONS_Printf(player, "========== VOCABULARIO FONOKIDS ==========")
    CONS_Printf(player, "Categoria actual: ANIMALES")
    CONS_Printf(player, "Correctas: pato, gato, perro")
    CONS_Printf(player, "Distractores: mesa, auto, sopa")
    CONS_Printf(player, "Comando: fonovocab")
    CONS_Printf(player, "==========================================")
end)


-- ================================
-- Feedback ajustado por tipo de actividad
-- ================================

local function fonoEsActividadVocabulario()
    if sesion ~= nil and sesion.actividad ~= nil then
        return string.find(tostring(sesion.actividad), "vocabulario") ~= nil
    end

    return false
end

local function fonoRegistrarRespuesta(player, palabra, esCorrecta, tipo)
    -- Validar antes de modificar detalles o la cola de produccion oral.
    if sesion.completado == true then
        return
    end
    local actividadPares = fonoEsActividadPares() == true
    if actividadPares == true then
        if fonoPares.activo ~= true then return end
        if fonoPares.esperandoEvaluacion == true then
            CONS_Printf(player, "Primero registra la produccion oral pendiente.")
            return
        end
        if fonoPares.esperandoSiguiente == true then
            CONS_Printf(player, "Espera a que aparezca el siguiente par.")
            return
        end
    end

    local resultado = "error"
    if esCorrecta == true then resultado = "correcto" end
    local palabraProduccion = fonoRegistrarDetallePar(resultado, palabra, tipo)
    if palabraProduccion == nil or palabraProduccion == "desconocida" then
        palabraProduccion = palabra
    end
    fonoEncolarProduccion(palabraProduccion)

    sesion.intentos = sesion.intentos + 1
    if esCorrecta == true then
        sesion.correctos = sesion.correctos + 1
    else
        sesion.errores = sesion.errores + 1
        table.insert(sesion.errores_detalle, { palabra = palabra, tipo = tipo })
    end

    local p = string.upper(tostring(palabra or ""))
    if fonoEsActividadVocabulario() == true then
        if esCorrecta == true then
            CONS_Printf(player, "¡Muy bien! " .. p .. " pertenece a la categoria " .. tostring(sesion.objetivo) .. ".")
            CONS_Printf(player, "¡Sigue asi!")
            fonoSetHud(player, "MUY BIEN: " .. p, "ES DE " .. tostring(sesion.objetivo), TICRATE * 4)
        else
            CONS_Printf(player, "Buen intento. " .. p .. " no pertenece a la categoria " .. tostring(sesion.objetivo) .. ".")
            CONS_Printf(player, "Busquemos palabras que sean " .. tostring(sesion.objetivo) .. ".")
            fonoSetHud(player, "BUEN INTENTO: " .. p, "NO ES DE " .. tostring(sesion.objetivo), TICRATE * 4)
        end
    elseif esCorrecta == true then
        fonoMostrarFeedbackCorrecto(player, palabra)
    else
        fonoMostrarFeedbackError(player, palabra)
    end

    if sesion.total_esperado == nil and sesion.correctos >= 5 then
        sesion.completado = true
        sesion.tiempo_fin = leveltime
        CONS_Printf(player, "Actividad completada. Escribe fonoreporte para ver el reporte.")
    end
    if actividadPares == false then revisarCierreActividad(player) end
    if nivelSecuencial.activo == true and sesion.completado ~= true then
        nivelSecuencial.indice = nivelSecuencial.indice + 1
        crearSiguienteObjetoSecuencial(player)
    end
    if vocabSecuencial.activo == true and sesion.completado ~= true then
        vocabSecuencial.indice = vocabSecuencial.indice + 1
        crearSiguienteObjetoVocabulario(player)
    end
    if actividadPares == true then
        fonoPrepararEvaluacionPar(player, palabraProduccion)
    end
end

registrarCorrecto = function(player, palabra)
    fonoRegistrarRespuesta(player, palabra, true, "")
end

registrarError = function(player, palabra, tipo)
    fonoRegistrarRespuesta(player, palabra, false, tipo or "distractor_fonologico")
end


-- ================================
-- Nuevas categorias de vocabulario
-- ================================

-- Palabras de comida
bancoPalabras["pan"] = {
    texto = "pan",
    silaba = "PA",
    categoria = "comida",
    correcto = false,
    tipo = "distractor_categoria"
}

bancoPalabras["queso"] = {
    texto = "queso",
    silaba = "QUE",
    categoria = "comida",
    correcto = false,
    tipo = "distractor_categoria"
}

bancoPalabras["manzana"] = {
    texto = "manzana",
    silaba = "MA",
    categoria = "comida",
    correcto = false,
    tipo = "distractor_categoria"
}

-- Palabras de transporte
bancoPalabras["bus"] = {
    texto = "bus",
    silaba = "BU",
    categoria = "transporte",
    correcto = false,
    tipo = "distractor_categoria"
}

bancoPalabras["tren"] = {
    texto = "tren",
    silaba = "TRE",
    categoria = "transporte",
    correcto = false,
    tipo = "distractor_categoria"
}

-- auto ya existe, pero nos aseguramos de que tenga categoria transporte
if bancoPalabras["auto"] ~= nil then
    bancoPalabras["auto"].categoria = "transporte"
end

-- ================================
-- Vocabulario generico por categoria
-- ================================

local function fonoNombreCategoriaBonito(categoria)
    if categoria == "animal" then
        return "ANIMALES"
    elseif categoria == "comida" then
        return "COMIDAS"
    elseif categoria == "transporte" then
        return "TRANSPORTES"
    end

    return string.upper(tostring(categoria))
end

-- Reemplazamos la funcion visual de vocabulario por una version generica
crearSiguienteObjetoVocabulario = function(player)
    if vocabSecuencial.activo == false then
        return
    end

    if vocabSecuencial.indice > #vocabSecuencial.palabras then
        vocabSecuencial.activo = false
        return
    end

    local palabra = vocabSecuencial.palabras[vocabSecuencial.indice]
    local dato = bancoPalabras[palabra]
    local categoriaBonita = fonoNombreCategoriaBonito(vocabSecuencial.categoriaObjetivo)

    CONS_Printf(player, "========== VOCABULARIO FONOKIDS ==========")
    CONS_Printf(player, "Objeto " .. tostring(vocabSecuencial.indice) .. " de " .. tostring(#vocabSecuencial.palabras))
    CONS_Printf(player, "Palabra actual: " .. tostring(palabra))
    CONS_Printf(player, "Objetivo: toca solo " .. categoriaBonita .. ".")

    if dato ~= nil and dato.categoria == vocabSecuencial.categoriaObjetivo then
        CONS_Printf(player, "Esta palabra pertenece a la categoria " .. categoriaBonita .. ".")
    else
        CONS_Printf(player, "Esta palabra NO pertenece a la categoria " .. categoriaBonita .. ".")
    end

    CONS_Printf(player, "Toca el objeto para registrar la respuesta.")
    CONS_Printf(player, "==========================================")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "PALABRA: " .. string.upper(tostring(palabra)), "CATEGORIA: " .. categoriaBonita, TICRATE * 8)
    end

    crearObjetoFono(player, palabra, 4)
end

local function fonoIniciarVocabCategoria(player, categoria, palabras, nombreNivel)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
    end

    fonoConfigurarBancoPorCategoria(categoria)

    iniciarSesion()

    local categoriaBonita = fonoNombreCategoriaBonito(categoria)

    sesion.actividad = "vocabulario_categoria_" .. tostring(categoria)
    sesion.objetivo = categoriaBonita
    sesion.total_esperado = #palabras
    sesion.reporte_auto_mostrado = false

    vocabSecuencial.activo = true
    vocabSecuencial.indice = 1
    vocabSecuencial.categoriaObjetivo = categoria
    vocabSecuencial.palabras = palabras

    if nivelSecuencial ~= nil then
        nivelSecuencial.activo = false
    end

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, nombreNivel)
    CONS_Printf(player, "Objetivo educativo:")
    CONS_Printf(player, "Toca solo palabras de la categoria " .. categoriaBonita .. ".")
    CONS_Printf(player, " ")
    CONS_Printf(player, "El reporte aparecera automaticamente al terminar.")
    CONS_Printf(player, "====================================")

    crearSiguienteObjetoVocabulario(player)
end

fonoRegistrarComando("fonocomida", function(player)
    fonoIniciarVocabCategoria(player, "comida", {
        "pan",
        "queso",
        "manzana",
        "pato",
        "auto",
        "mesa"
    }, "NIVEL VOCABULARIO: Comidas")
end)

fonoRegistrarComando("fonotransporte", function(player)
    fonoIniciarVocabCategoria(player, "transporte", {
        "auto",
        "bus",
        "tren",
        "pato",
        "sopa",
        "mesa"
    }, "NIVEL VOCABULARIO: Transportes")
end)

COM_AddCommand("fonovocabniveles", function(player)
    CONS_Printf(player, "========== CATEGORIAS FONOKIDS ==========")
    CONS_Printf(player, "fonovocab      -> categoria ANIMALES")
    CONS_Printf(player, "fonocomida     -> categoria COMIDAS")
    CONS_Printf(player, "fonotransporte -> categoria TRANSPORTES")
    CONS_Printf(player, "=========================================")
end)


-- ================================
-- Demo presentable Sonic FonoKids
-- ================================

fonoRegistrarComando("fonodemo", function(player)
    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "DEMO GENERAL DEL PROYECTO")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Sonic FonoKids es un mod educativo experimental")
    CONS_Printf(player, "creado sobre Sonic Robo Blast 2.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Objetivo:")
    CONS_Printf(player, "Apoyar actividades ludicas de lenguaje,")
    CONS_Printf(player, "conciencia fonologica y vocabulario infantil.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Modo recomendado actual:")
    CONS_Printf(player, "fonoaventura Demo_001 5a0m")
    CONS_Printf(player, "Recorre seis actividades separadas por checkpoints.")
    CONS_Printf(player, "La meta final desbloquea el juego libre.")
    CONS_Printf(player, "El premio depende de completar, no de acertar todo.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "1) Conciencia fonologica en pares:")
    CONS_Printf(player, "   fonoma2 -> silaba inicial MA")
    CONS_Printf(player, "   fonopa2 -> silaba inicial PA")
    CONS_Printf(player, "   fonoba2 -> silaba inicial BA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "2) Vocabulario por categorias en pares:")
    CONS_Printf(player, "   fonovocab2      -> animales")
    CONS_Printf(player, "   fonocomida2     -> comidas")
    CONS_Printf(player, "   fonotransporte2 -> transportes")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Reportes:")
    CONS_Printf(player, "   fonoreporte      -> reporte descriptivo")
    CONS_Printf(player, "   fonoparesdetalle -> detalle de pares")
    CONS_Printf(player, "   fonojson         -> datos estructurados para IA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Comandos de ayuda:")
    CONS_Printf(player, "   fonocomandos")
    CONS_Printf(player, "   fonoparesniveles")
    CONS_Printf(player, "   fonoparesvocab")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Advertencia:")
    CONS_Printf(player, "Este proyecto no diagnostica ni reemplaza a una fonoaudiologa.")
    CONS_Printf(player, "Los datos deben ser interpretados por una persona del area.")
    CONS_Printf(player, "====================================")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "SONIC FONOKIDS", "PRUEBA: fonoaventura", TICRATE * 8)
    end
end)

fonoRegistrarComando("fonodemoma", function(player)
    CONS_Printf(player, "Iniciando demo de conciencia fonologica: silaba MA.")
    CONS_Printf(player, "Toca los objetos que aparecen.")
    CONS_Printf(player, "Al finalizar se mostrara el reporte automaticamente.")

    fonoIniciarNivelSilaba(player, "MA", {
        "mano",
        "mapa",
        "pato",
        "bala"
    }, "DEMO: Conciencia fonologica - silaba MA")
end)

fonoRegistrarComando("fonodemovocab", function(player)
    CONS_Printf(player, "Iniciando demo de vocabulario: categoria ANIMALES.")
    CONS_Printf(player, "Toca los objetos que aparecen.")
    CONS_Printf(player, "Al finalizar se mostrara el reporte automaticamente.")

    fonoIniciarVocabCategoria(player, "animal", {
        "pato",
        "gato",
        "perro",
        "mesa",
        "auto",
        "sopa"
    }, "DEMO: Vocabulario - categoria Animales")
end)

COM_AddCommand("fonocomandos", function(player)
    CONS_Printf(player, "========== COMANDOS FONOKIDS ==========")
    CONS_Printf(player, "Presentacion:")
    CONS_Printf(player, "fonodemo        -> guia general del proyecto")
    CONS_Printf(player, "fonocomandos    -> lista completa de comandos")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Aventura recomendada:")
    CONS_Printf(player, "fonoaventura     -> actividades + juego libre")
    CONS_Printf(player, "fonoaventuraayuda -> instrucciones del recorrido")
    CONS_Printf(player, "fonoetapa        -> etapa y checkpoints actuales")
    CONS_Printf(player, "fonotiempo       -> configurar 1 a 10 minutos")
    CONS_Printf(player, "fonofinjuego     -> terminar el premio antes")
    CONS_Printf(player, "fonoresumen      -> resumen de actividades")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Pares fonologicos:")
    CONS_Printf(player, "fonoma2         -> elegir palabra con MA")
    CONS_Printf(player, "fonopa2         -> elegir palabra con PA")
    CONS_Printf(player, "fonoba2         -> elegir palabra con BA")
    CONS_Printf(player, "fonoparesniveles -> ayuda de pares fonologicos")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Pares de vocabulario:")
    CONS_Printf(player, "fonovocab2       -> elegir ANIMAL")
    CONS_Printf(player, "fonocomida2      -> elegir COMIDA")
    CONS_Printf(player, "fonotransporte2  -> elegir TRANSPORTE")
    CONS_Printf(player, "fonoparesvocab   -> ayuda de pares vocabulario")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Modos secuenciales antiguos:")
    CONS_Printf(player, "fonoma          -> nivel MA secuencial")
    CONS_Printf(player, "fonopa          -> nivel PA secuencial")
    CONS_Printf(player, "fonoba          -> nivel BA secuencial")
    CONS_Printf(player, "fonovocab       -> animales secuencial")
    CONS_Printf(player, "fonocomida      -> comidas secuencial")
    CONS_Printf(player, "fonotransporte  -> transportes secuencial")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Reportes y datos:")
    CONS_Printf(player, "fonoreporte      -> reporte descriptivo")
    CONS_Printf(player, "fonoparesdetalle -> detalle de respuestas por par")
    CONS_Printf(player, "fonojson         -> datos para IA")
    CONS_Printf(player, "fonoreset        -> reiniciar sesion")
    CONS_Printf(player, "=======================================")
end)



-- ================================
-- Limpieza de objetos activos FonoKids
-- ================================

fonoLimpiarObjetosActivos = function(player)
    detectives.activo = false
    detectives.objetos = {}
    detectives.puerta = nil
    detectives.puertaAbierta = false

    if fonoPares ~= nil then
        fonoPares.activo = false
        fonoLimpiarObjetosPares()
    end
    if objetosFono ~= nil then
        for objeto, _ in pairs(objetosFono) do
            if objeto ~= nil and objeto.valid then
                P_RemoveMobj(objeto)
            end

            objetosFono[objeto] = nil
        end
    end

    if nivelSecuencial ~= nil then
        nivelSecuencial.activo = false
    end

    if vocabSecuencial ~= nil then
        vocabSecuencial.activo = false
    end

    if quizFono ~= nil then
        quizFono.activo = false
    end

    if player ~= nil then
        CONS_Printf(player, "Objetos anteriores limpiados.")
    end
end


-- ================================
-- Modo de eleccion entre 2 opciones
-- ================================

local fonoDefinicionesPares = {
    MA = {
        { izquierda = "mano", derecha = "pato" },
        { izquierda = "bala", derecha = "mapa" },
    },
    PA = {
        { izquierda = "pato", derecha = "mano" },
        { izquierda = "mapa", derecha = "pala" },
        { izquierda = "papa", derecha = "bala" },
    },
    BA = {
        { izquierda = "bala", derecha = "pato" },
        { izquierda = "mano", derecha = "barco" },
        { izquierda = "banco", derecha = "mapa" },
    },
    animal = {
        { izquierda = "gato", derecha = "mesa" },
        { izquierda = "auto", derecha = "perro" },
        { izquierda = "pato", derecha = "sopa" },
    },
    comida = {
        { izquierda = "pan", derecha = "bus" },
        { izquierda = "perro", derecha = "queso" },
        { izquierda = "manzana", derecha = "auto" },
    },
    transporte = {
        { izquierda = "auto", derecha = "sopa" },
        { izquierda = "mesa", derecha = "bus" },
        { izquierda = "tren", derecha = "gato" },
    },
}

local fonoProgramarSiguientePar
local crearSiguienteParFono

fonoPares = {
    activo = false,
    indice = 1,
    objetivo = "MA",
    pares = {},
    objetos = {},
    esperandoSiguiente = false,
    ticsEspera = 0,
    playerEspera = nil,
    esperandoEvaluacion = false,
    palabraObjetivo = nil,
}

fonoLimpiarObjetosPares = function()
    if fonoPares.objetos ~= nil then
        for i = 1, #fonoPares.objetos do
            local objeto = fonoPares.objetos[i]

            if objeto ~= nil then
                if objetosFono ~= nil then
                    objetosFono[objeto] = nil
                end

                if objeto.valid then
                    P_RemoveMobj(objeto)
                end
            end
        end
    end

    fonoPares.objetos = {}
    fonoPares.esperandoSiguiente = false
    fonoPares.ticsEspera = 0
    fonoPares.playerEspera = nil
    fonoPares.esperandoEvaluacion = false
    fonoPares.palabraObjetivo = nil
end

local function crearObjetoFonoPar(player, palabra, lado)
    if player == nil then
        return nil
    end

    if player.mo == nil or player.mo.valid == false then
        return nil
    end

    -- En la aventura, las tarjetas quedan ancladas al centro de la zona.
    -- Fuera de ella conservamos el comportamiento original frente al jugador.
    local distanciaFrente = 120 * FRACUNIT
    local separacionLateral = 72 * FRACUNIT
    local altura = 36 * FRACUNIT

    local anguloFrente = player.mo.angle
    local origenX = player.mo.x
    local origenY = player.mo.y
    local origenZ = player.mo.z

    if fonoCentroActividad ~= nil
    and fonoFlujoSesion ~= nil
    and fonoFlujoSesion.activo == true
    and gamemap == fonoFlujoSesion.mapaEducativo then
        origenX = fonoCentroActividad.x
        origenY = fonoCentroActividad.y
        origenZ = fonoCentroActividad.z
        anguloFrente = fonoCentroActividad.angle
    elseif camera ~= nil and camera.angle ~= nil then
        anguloFrente = camera.angle
    end

    local anguloLado = anguloFrente + ANGLE_90

    local xBase = origenX
        + FixedMul(cos(anguloFrente), distanciaFrente)
    local yBase = origenY
        + FixedMul(sin(anguloFrente), distanciaFrente)

    local x = xBase
        + FixedMul(cos(anguloLado), separacionLateral * lado)
    local y = yBase
        + FixedMul(sin(anguloLado), separacionLateral * lado)
    local z = origenZ + altura

    local objeto = P_SpawnMobj(x, y, z, MT_FONO_OBJETO)

    if objeto ~= nil then
        objeto.fono_palabra = palabra
        fonoAplicarSpritePalabra(objeto, palabra)

        if objetosFono ~= nil then
            objetosFono[objeto] = palabra
        end

        table.insert(fonoPares.objetos, objeto)
        CONS_Printf(player, "Objeto educativo creado: " .. tostring(palabra))
    end

    return objeto
end

-- Un solo inicio para silabas y categorias; limpia tambien las esperas.
local function fonoIniciarPares(player, modo, objetivo, pares, nombreNivel)
    fonoLimpiarObjetosActivos(player)
    local textoObjetivo = objetivo
    local instruccion
    if modo == "categoria" then
        fonoConfigurarBancoPorCategoria(objetivo)
        textoObjetivo = fonoNombreCategoriaBonito(objetivo)
        instruccion = "Escoger la palabra que pertenece a " .. textoObjetivo .. "."
    else
        fonoConfigurarBancoPorSilaba(objetivo)
        instruccion = "Escoger la palabra que empieza con " .. objetivo .. "."
    end
    iniciarSesion()
    local prefijo = "eleccion_pares_silaba_"
    if modo == "categoria" then prefijo = "eleccion_pares_vocabulario_" end
    sesion.actividad = prefijo .. objetivo
    sesion.objetivo = textoObjetivo
    sesion.total_esperado = #pares
    sesion.reporte_auto_mostrado = false

    fonoPares.activo = true
    fonoPares.indice = 1
    fonoPares.modo = modo
    fonoPares.objetivo = textoObjetivo
    fonoPares.categoriaObjetivo = nil
    if modo == "categoria" then fonoPares.categoriaObjetivo = objetivo end
    fonoPares.pares = pares

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, nombreNivel)
    CONS_Printf(player, "Objetivo educativo: " .. instruccion)
    CONS_Printf(player, "Apareceran dos opciones al mismo tiempo. Toca solo una.")
    CONS_Printf(player, "Despues de elegir, registra la produccion oral con 1-5.")
    CONS_Printf(player, "El reporte aparece tras evaluar la ultima palabra.")
    CONS_Printf(player, "====================================")
    crearSiguienteParFono(player)
end

local function fonoIniciarParesSilaba(player, objetivo, pares, nombreNivel)
    fonoIniciarPares(player, "silaba", objetivo, pares, nombreNivel)
end

local function fonoIniciarParesCategoria(player, objetivo, pares, nombreNivel)
    fonoIniciarPares(player, "categoria", objetivo, pares, nombreNivel)
end

local function fonoIniciarParesMA(player)
    fonoIniciarParesSilaba(player, "MA", fonoDefinicionesPares.MA,
        "MODO PARES: Silaba inicial MA")
end

fonoPrepararEvaluacionPar = function(player, palabraObjetivo)
    if fonoPares == nil or fonoPares.activo ~= true then
        return
    end

    if fonoPares.esperandoEvaluacion == true then
        return
    end

    fonoLimpiarObjetosPares()

    fonoPares.esperandoEvaluacion = true
    fonoPares.palabraObjetivo = tostring(palabraObjetivo or "")

    CONS_Printf(player, "Produccion pendiente: " .. string.upper(fonoPares.palabraObjetivo))
    CONS_Printf(player, "Evaluadora: presiona 1-5 o usa fonoproduccion <1-5>.")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "PRODUCCION: " .. string.upper(fonoPares.palabraObjetivo), "1-5 PARA REGISTRAR", TICRATE * 60)
    end
end

fonoAvanzarPares = function(player)
    if fonoPares == nil or fonoPares.activo ~= true then
        return
    end

    fonoLimpiarObjetosPares()

    if fonoPares.indice >= #fonoPares.pares then
        fonoPares.activo = false

        if revisarCierreActividad ~= nil then
            revisarCierreActividad(player)
        end

        return
    end

    fonoPares.indice = fonoPares.indice + 1
    fonoProgramarSiguientePar(player)
end

fonoRegistrarComando("fonoma2", function(player)
    fonoIniciarParesMA(player)
end)

fonoRegistrarComando("fonoparesma", function(player)
    fonoIniciarParesMA(player)
end)

fonoRegistrarComando("fonodemopares", function(player)
    CONS_Printf(player, "Iniciando demo de eleccion entre 2 opciones.")
    CONS_Printf(player, "Actividad: silaba inicial MA.")
    fonoIniciarParesMA(player)
end)

COM_AddCommand("fonoparesayuda", function(player)
    CONS_Printf(player, "========== PARES FONOKIDS ==========")
    CONS_Printf(player, "fonoma2        -> eleccion entre 2 opciones con silaba MA")
    CONS_Printf(player, "fonoparesma    -> lo mismo que fonoma2")
    CONS_Printf(player, "fonodemopares  -> demo presentable del modo pares")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Ejemplo:")
    CONS_Printf(player, "Izquierda: MANO")
    CONS_Printf(player, "Derecha: PATO")
    CONS_Printf(player, "El niño toca solo una opcion.")
    CONS_Printf(player, "Luego la evaluadora registra la produccion con 1-5.")
    CONS_Printf(player, "====================================")
end)



-- ================================
-- Modo pares para vocabulario/categorias
-- ================================

-- Reemplazamos la visualizacion del par por una version que sirve
-- tanto para silabas como para categorias.
crearSiguienteParFono = function(player)
    if fonoPares.activo == false then
        return
    end

    if fonoPares.indice > #fonoPares.pares then
        fonoPares.activo = false
        return
    end

    fonoLimpiarObjetosPares()

    local par = fonoPares.pares[fonoPares.indice]
    local izquierda = par.izquierda
    local derecha = par.derecha

    local textoObjetivo = ""
    local lineaHud1 = ""
    local lineaHud2 = ""

    if fonoPares.modo == "categoria" then
        local categoriaBonita = fonoNombreCategoriaBonito(fonoPares.categoriaObjetivo)

        textoObjetivo = "escoge una palabra de la categoria " .. categoriaBonita .. "."
        lineaHud1 = "BUSCA: " .. categoriaBonita
        lineaHud2 = "IZQ: " .. string.upper(tostring(izquierda)) .. " | DER: " .. string.upper(tostring(derecha))
    else
        textoObjetivo = "escoge una palabra que empiece con " .. tostring(fonoPares.objetivo) .. "."
        lineaHud1 = "BUSCA: " .. tostring(fonoPares.objetivo)
        lineaHud2 = "IZQ: " .. string.upper(tostring(izquierda)) .. " | DER: " .. string.upper(tostring(derecha))
    end

    CONS_Printf(player, "========== ELECCION FONOKIDS ==========")
    CONS_Printf(player, "Par " .. tostring(fonoPares.indice) .. " de " .. tostring(#fonoPares.pares))
    CONS_Printf(player, "Objetivo: " .. textoObjetivo)
    CONS_Printf(player, " ")
    CONS_Printf(player, "Izquierda: " .. string.upper(tostring(izquierda)))
    CONS_Printf(player, "Derecha: " .. string.upper(tostring(derecha)))
    CONS_Printf(player, " ")
    CONS_Printf(player, "Toca solo una opcion.")
    CONS_Printf(player, "=======================================")

    if fonoSetHud ~= nil then
        fonoSetHud(player, lineaHud1, lineaHud2, TICRATE * 10)
    end

    -- Si el nino se quedo donde van los dibujos, salen al otro lado del
    -- claro y queda mirandolos. Si no, tocaria uno sin querer elegirlo.
    local centro = fonoCentroActividad

    if centro ~= nil and fonoFlujoSesion.activo == true
    and gamemap == fonoFlujoSesion.mapaEducativo then
        local x = centro.x + 120*cos(centro.angle)
        local y = centro.y + 120*sin(centro.angle)

        if R_PointToDist2(player.mo.x, player.mo.y, x, y)
        < 160*FRACUNIT then
            centro.angle = centro.angle + ANGLE_180
            player.mo.angle = R_PointToAngle2(player.mo.x, player.mo.y,
                2*centro.x - x, 2*centro.y - y)
        end
    end

    -- Ojo: usamos este orden porque ya quedo probado que coincide
    -- con izquierda/derecha real dentro del juego.
    crearObjetoFonoPar(player, izquierda, 1)
    crearObjetoFonoPar(player, derecha, -1)
end

fonoRegistrarComando("fonovocab2", function(player)
    fonoIniciarParesCategoria(player, "animal", fonoDefinicionesPares.animal, "MODO PARES: Categoria ANIMALES")
end)

fonoRegistrarComando("fonocomida2", function(player)
    fonoIniciarParesCategoria(player, "comida", fonoDefinicionesPares.comida, "MODO PARES: Categoria COMIDAS")
end)

fonoRegistrarComando("fonotransporte2", function(player)
    fonoIniciarParesCategoria(player, "transporte", fonoDefinicionesPares.transporte, "MODO PARES: Categoria TRANSPORTES")
end)

fonoRegistrarComando("fonodemovocab2", function(player)
    CONS_Printf(player, "Iniciando demo de eleccion entre 2 opciones.")
    CONS_Printf(player, "Actividad: categoria ANIMALES.")
    fonoIniciarParesCategoria(player, "animal", fonoDefinicionesPares.animal, "DEMO PARES: Vocabulario - ANIMALES")
end)

COM_AddCommand("fonoparesvocab", function(player)
    CONS_Printf(player, "========== PARES VOCABULARIO ==========")
    CONS_Printf(player, "fonovocab2       -> elegir ANIMAL")
    CONS_Printf(player, "fonocomida2      -> elegir COMIDA")
    CONS_Printf(player, "fonotransporte2  -> elegir TRANSPORTE")
    CONS_Printf(player, "fonodemovocab2   -> demo de animales")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Ejemplo:")
    CONS_Printf(player, "Izquierda: GATO")
    CONS_Printf(player, "Derecha: MESA")
    CONS_Printf(player, "El nino toca solo una opcion.")
    CONS_Printf(player, "=======================================")
end)



-- ================================
-- Pausa entre pares FonoKids
-- ================================

fonoProgramarSiguientePar = function(player)
    if fonoPares == nil then
        return
    end

    if fonoPares.activo == false then
        return
    end

    fonoPares.esperandoSiguiente = true
    fonoPares.ticsEspera = TICRATE
    fonoPares.playerEspera = player

    CONS_Printf(player, "Preparando siguiente par...")
end

addHook("ThinkFrame", function()
    if fonoPares == nil then
        return
    end

    if fonoPares.esperandoSiguiente ~= true then
        return
    end

    if fonoPares.ticsEspera > 0 then
        fonoPares.ticsEspera = fonoPares.ticsEspera - 1
        return
    end

    -- Mantener el pendiente si el jugador murio o aun no reaparece.
    local player = fonoPares.playerEspera

    if player == nil then
        return
    end

    if player.mo == nil or player.mo.valid == false then
        return
    end

    fonoPares.esperandoSiguiente = false
    crearSiguienteParFono(player)
end)



-- ================================
-- Pares fonologicos PA y BA
-- ================================

fonoRegistrarComando("fonopa2", function(player)
    fonoIniciarParesSilaba(player, "PA", fonoDefinicionesPares.PA, "MODO PARES: Silaba inicial PA")
end)

fonoRegistrarComando("fonoba2", function(player)
    fonoIniciarParesSilaba(player, "BA", fonoDefinicionesPares.BA, "MODO PARES: Silaba inicial BA")
end)

fonoRegistrarComando("fonodemopa2", function(player)
    CONS_Printf(player, "Iniciando demo de eleccion entre 2 opciones.")
    CONS_Printf(player, "Actividad: silaba inicial PA.")

    fonoIniciarParesSilaba(player, "PA", fonoDefinicionesPares.PA, "DEMO PARES: Silaba inicial PA")
end)

fonoRegistrarComando("fonodemoba2", function(player)
    CONS_Printf(player, "Iniciando demo de eleccion entre 2 opciones.")
    CONS_Printf(player, "Actividad: silaba inicial BA.")

    fonoIniciarParesSilaba(player, "BA", fonoDefinicionesPares.BA, "DEMO PARES: Silaba inicial BA")
end)

COM_AddCommand("fonoparesniveles", function(player)
    CONS_Printf(player, "========== PARES FONOLOGICOS ==========")
    CONS_Printf(player, "fonoma2 -> elegir palabra con silaba inicial MA")
    CONS_Printf(player, "fonopa2 -> elegir palabra con silaba inicial PA")
    CONS_Printf(player, "fonoba2 -> elegir palabra con silaba inicial BA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Demos:")
    CONS_Printf(player, "fonodemopares -> demo MA")
    CONS_Printf(player, "fonodemopa2   -> demo PA")
    CONS_Printf(player, "fonodemoba2   -> demo BA")
    CONS_Printf(player, "=======================================")
end)



-- ================================
-- Reporte detallado para modo pares
-- ================================

fonoEsActividadPares = function()
    if sesion == nil then
        return false
    end

    if sesion.actividad == nil then
        return false
    end

    return string.find(tostring(sesion.actividad), "eleccion_pares") ~= nil
end

local function fonoPalabraEsCorrectaActual(palabra)
    if bancoPalabras == nil then
        return false
    end

    local dato = bancoPalabras[palabra]

    if dato == nil then
        return false
    end

    if fonoPares ~= nil and fonoPares.modo == "categoria" then
        return dato.categoria == fonoPares.categoriaObjetivo
    end

    return dato.correcto == true
end

local function fonoRespuestaEsperadaDelPar(par)
    if par == nil then
        return "desconocida"
    end

    if fonoPalabraEsCorrectaActual(par.izquierda) == true then
        return tostring(par.izquierda)
    end

    if fonoPalabraEsCorrectaActual(par.derecha) == true then
        return tostring(par.derecha)
    end

    return "desconocida"
end

fonoRegistrarDetallePar = function(resultado, palabraSeleccionada, tipoError)
    if fonoEsActividadPares() == false then
        return
    end

    if fonoPares == nil then
        return
    end

    if fonoPares.activo ~= true then
        return
    end

    if fonoPares.pares == nil then
        return
    end

    local par = fonoPares.pares[fonoPares.indice]

    if par == nil then
        return
    end

    if sesion.pares_detalle == nil then
        sesion.pares_detalle = {}
    end

    local esperado = fonoRespuestaEsperadaDelPar(par)

    table.insert(sesion.pares_detalle, {
        numero = fonoPares.indice,
        izquierda = par.izquierda,
        derecha = par.derecha,
        seleccion = palabraSeleccionada,
        esperado = esperado,
        resultado = resultado,
        tipo = tipoError or ""
    })

    return esperado
end

local function fonoPorcentajeSesion()
    return obtenerPorcentajeLogro()
end

local fonoResultadoDescriptivoPares = obtenerNivelDescriptivo

local mostrarReporteDescriptivoBasePares = mostrarReporteDescriptivo

mostrarReporteDescriptivo = function(player)
    if fonoEsActividadPares() == false then
        mostrarReporteDescriptivoBasePares(player)
        return
    end

    local porcentaje = fonoPorcentajeSesion()
    local porcentajeTexto = tostring(porcentaje)

    CONS_Printf(player, "========== SONIC FONOKIDS ==========")
    CONS_Printf(player, "REPORTE DESCRIPTIVO NO CLINICO")
    CONS_Printf(player, "Sesion: " .. tostring(sesion.jugador))

    if sesion.actividad ~= nil and string.find(tostring(sesion.actividad), "vocabulario") ~= nil then
        CONS_Printf(player, "Actividad: eleccion entre 2 opciones - categoria " .. tostring(sesion.objetivo))
    else
        CONS_Printf(player, "Actividad: eleccion entre 2 opciones - silaba inicial " .. tostring(sesion.objetivo))
    end

    CONS_Printf(player, "Tipo de actividad: seleccion entre dos alternativas")
    CONS_Printf(player, "Pares presentados: " .. tostring(sesion.total_esperado or 0))
    CONS_Printf(player, "Intentos: " .. tostring(sesion.intentos or 0))
    CONS_Printf(player, "Correctos: " .. tostring(sesion.correctos or 0))
    CONS_Printf(player, "Errores: " .. tostring(sesion.errores or 0))
    CONS_Printf(player, "Ayudas usadas: " .. tostring(sesion.ayudas or 0))
    CONS_Printf(player, "Logro: " .. porcentajeTexto .. "%")
    CONS_Printf(player, "Resultado descriptivo: " .. fonoResultadoDescriptivoPares(porcentaje))

    if sesion.pares_detalle ~= nil and #sesion.pares_detalle > 0 then
        CONS_Printf(player, " ")
        CONS_Printf(player, "Detalle por par:")

        for i = 1, #sesion.pares_detalle do
            local detalle = sesion.pares_detalle[i]
            local resultadoTexto = "CORRECTO"

            if detalle.resultado == "error" then
                resultadoTexto = "ERROR"
            end

            CONS_Printf(player, "Par " .. tostring(detalle.numero) .. ": " .. string.upper(tostring(detalle.izquierda)) .. " / " .. string.upper(tostring(detalle.derecha)))
            CONS_Printf(player, "  Seleccion: " .. string.upper(tostring(detalle.seleccion)))
            CONS_Printf(player, "  Respuesta esperada: " .. string.upper(tostring(detalle.esperado)))
            CONS_Printf(player, "  Resultado: " .. resultadoTexto)
        end
    else
        CONS_Printf(player, "Detalle por par: no se registraron pares.")
    end

    if sesion.errores_detalle ~= nil and #sesion.errores_detalle > 0 then
        CONS_Printf(player, " ")
        CONS_Printf(player, "Errores observados:")

        for i = 1, #sesion.errores_detalle do
            local errorDato = sesion.errores_detalle[i]
            CONS_Printf(player, "- " .. tostring(errorDato.palabra) .. " / " .. tostring(errorDato.tipo))
        end
    else
        CONS_Printf(player, "Errores observados: no se registraron errores.")
    end

    CONS_Printf(player, "Observacion:")
    CONS_Printf(player, "Estos datos describen el rendimiento dentro del juego.")
    CONS_Printf(player, "No constituyen diagnostico fonoaudiologico.")
    CONS_Printf(player, "La interpretacion debe realizarla una persona del area.")
    CONS_Printf(player, "====================================")
end

COM_AddCommand("fonoparesdetalle", function(player)
    if sesion == nil or sesion.pares_detalle == nil or #sesion.pares_detalle == 0 then
        CONS_Printf(player, "No hay detalle de pares registrado en esta sesion.")
        return
    end

    CONS_Printf(player, "========== DETALLE DE PARES ==========")

    for i = 1, #sesion.pares_detalle do
        local detalle = sesion.pares_detalle[i]
        CONS_Printf(player, "Par " .. tostring(detalle.numero) .. ": " .. string.upper(tostring(detalle.izquierda)) .. " / " .. string.upper(tostring(detalle.derecha)))
        CONS_Printf(player, "Seleccion: " .. string.upper(tostring(detalle.seleccion)))
        CONS_Printf(player, "Esperada: " .. string.upper(tostring(detalle.esperado)))
        CONS_Printf(player, "Resultado: " .. string.upper(tostring(detalle.resultado)))
    end

    CONS_Printf(player, "======================================")
end)



-- ================================
-- Sala guiada Sonic FonoKids
-- ================================

COM_AddCommand("fonosala", function(player)

    CONS_Printf(player, "========== SALA SONIC FONOKIDS ==========")
    CONS_Printf(player, "Bienvenido a la sala guiada del proyecto.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Esta sala organiza las actividades principales")
    CONS_Printf(player, "para probar el mod de forma mas ordenada.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "1) Conciencia fonologica:")
    CONS_Printf(player, "   fonosala1 -> demo con silaba inicial MA")
    CONS_Printf(player, "   fonopa2   -> actividad con silaba PA")
    CONS_Printf(player, "   fonoba2   -> actividad con silaba BA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "2) Vocabulario por categorias:")
    CONS_Printf(player, "   fonosala2       -> demo con categoria ANIMALES")
    CONS_Printf(player, "   fonocomida2     -> categoria COMIDAS")
    CONS_Printf(player, "   fonotransporte2 -> categoria TRANSPORTES")
    CONS_Printf(player, " ")
    CONS_Printf(player, "3) Reportes:")
    CONS_Printf(player, "   fonosala3        -> ayuda de reportes")
    CONS_Printf(player, "   fonoreporte      -> reporte descriptivo")
    CONS_Printf(player, "   fonoparesdetalle -> detalle de pares")
    CONS_Printf(player, "   fonojson         -> datos estructurados para IA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Sugerencia de presentacion:")
    CONS_Printf(player, "   1. fonosala")
    CONS_Printf(player, "   2. fonosala1")
    CONS_Printf(player, "   3. fonosala2")
    CONS_Printf(player, "   4. fonosala3")
    CONS_Printf(player, "=========================================")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "SALA FONOKIDS", "USA fonosala1 o fonosala2", TICRATE * 10)
    end
end)

fonoRegistrarComando("fonosala1", function(player)
    CONS_Printf(player, "========== SALA 1: FONOLOGIA ==========")
    CONS_Printf(player, "Actividad:")
    CONS_Printf(player, "Escoger entre dos opciones la palabra que empieza con MA.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Ejemplo:")
    CONS_Printf(player, "MANO / PATO")
    CONS_Printf(player, "BALA / MAPA")
    CONS_Printf(player, " ")
    CONS_Printf(player, "El nino toca solo una opcion.")
    CONS_Printf(player, "=======================================")

    if fonoIniciarParesSilaba ~= nil then
        fonoIniciarParesSilaba(player, "MA", fonoDefinicionesPares.MA, "SALA 1: Conciencia fonologica - silaba MA")
    else
        CONS_Printf(player, "No se encontro el sistema de pares fonologicos.")
    end
end)

fonoRegistrarComando("fonosala2", function(player)
    CONS_Printf(player, "========== SALA 2: VOCABULARIO ==========")
    CONS_Printf(player, "Actividad:")
    CONS_Printf(player, "Escoger entre dos opciones la palabra que pertenece")
    CONS_Printf(player, "a la categoria ANIMALES.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Ejemplo:")
    CONS_Printf(player, "GATO / MESA")
    CONS_Printf(player, "AUTO / PERRO")
    CONS_Printf(player, "SOPA / PATO")
    CONS_Printf(player, " ")
    CONS_Printf(player, "El nino toca solo una opcion.")
    CONS_Printf(player, "=========================================")

    if fonoIniciarParesCategoria ~= nil then
        fonoIniciarParesCategoria(player, "animal", {
            {
                izquierda = "gato",
                derecha = "mesa"
            },
            {
                izquierda = "auto",
                derecha = "perro"
            },
            {
                izquierda = "sopa",
                derecha = "pato"
            }
        }, "SALA 2: Vocabulario - categoria ANIMALES")
    else
        CONS_Printf(player, "No se encontro el sistema de pares de vocabulario.")
    end
end)

COM_AddCommand("fonosala3", function(player)
    CONS_Printf(player, "========== SALA 3: REPORTES ==========")
    CONS_Printf(player, "Despues de completar una actividad puedes usar:")
    CONS_Printf(player, " ")
    CONS_Printf(player, "fonoreporte")
    CONS_Printf(player, "Muestra un reporte descriptivo no clinico.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "fonoparesdetalle")
    CONS_Printf(player, "Muestra que opcion fue presentada, cual se selecciono")
    CONS_Printf(player, "y cual era la respuesta esperada.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "fonojson")
    CONS_Printf(player, "Entrega datos estructurados para IA.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "Advertencia:")
    CONS_Printf(player, "Los datos describen rendimiento dentro del juego.")
    CONS_Printf(player, "No constituyen diagnostico fonoaudiologico.")
    CONS_Printf(player, "La interpretacion debe realizarla una persona del area.")
    CONS_Printf(player, "======================================")
end)

COM_AddCommand("fonosalademo", function(player)
    CONS_Printf(player, "========== DEMO SALA FONOKIDS ==========")
    CONS_Printf(player, "Orden recomendado para mostrar el proyecto:")
    CONS_Printf(player, " ")
    CONS_Printf(player, "1) fonosala")
    CONS_Printf(player, "   Muestra la sala guiada.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "2) fonosala1")
    CONS_Printf(player, "   Prueba conciencia fonologica con silaba MA.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "3) fonosala2")
    CONS_Printf(player, "   Prueba vocabulario con categoria ANIMALES.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "4) fonosala3")
    CONS_Printf(player, "   Explica reportes y datos para IA.")
    CONS_Printf(player, " ")
    CONS_Printf(player, "5) fonojson")
    CONS_Printf(player, "   Copia los datos finales de la sesion.")
    CONS_Printf(player, "========================================")
end)

COM_AddCommand("fonosalalimpia", function(player)
    if fonoLimpiarObjetosActivos ~= nil then
        fonoLimpiarObjetosActivos(player)
        CONS_Printf(player, "Sala limpiada correctamente.")
    else
        CONS_Printf(player, "No se encontro la funcion de limpieza.")
    end
end)



-- ================================
-- Sprites por palabra FonoKids
-- ================================


local fonoSpriteFrames = {
    mano = A,      -- A
    mapa = B,      -- B
    pato = S,      -- S
    bala = D,      -- D
    gato = E,      -- E
    mesa = F,      -- F
    auto = G,      -- G
    perro = H,     -- H
    sopa = I,      -- I
    pan = J,       -- J
    queso = K,    -- K
    manzana = L,  -- L
    bus = T,      -- T
    tren = N,     -- N
    barco = O,    -- O
    banco = P,    -- P
    pala = Q,     -- Q
    papa = R,     -- R

    -- Despues de la Z, SRB2 sigue con los digitos: 0 es el cuadro 26.
    sol = U,
    flor = V,
    pelota = W,
    zapato = X,
    tomate = Y,
    conejo = Z,
    caballo = 26,
    ballena = 27,
    mariposa = 28,
    elefante = 29,
    cocodrilo = 30,
    chocolate = 31
}

local fonoSpriteStates

fonoAplicarSpritePalabra = function(objeto, palabra)
    if objeto == nil or objeto.valid == false then return end
    local estado = fonoSpriteStates[palabra]
    local frame = fonoSpriteFrames[palabra]
    if estado ~= nil and objeto.state ~= estado then
        P_SetMobjStateNF(objeto, estado)
    end
    if frame ~= nil then
        objeto.sprite = SPR_FONI
        objeto.frame = frame|FF_FULLBRIGHT
    end
    objeto.flags = (objeto.flags|MF_NOGRAVITY) & ~MF_NOSECTOR
    objeto.flags2 = objeto.flags2 & ~MF2_DONTDRAW
    objeto.alpha = FRACUNIT
    objeto.blendmode = AST_COPY
    objeto.dispoffset = 10
    objeto.renderflags = RF_ABSOLUTEOFFSETS
    objeto.spritexoffset = 48*FRACUNIT
    objeto.spriteyoffset = 96*FRACUNIT
    objeto.spritexscale = FRACUNIT
    objeto.spriteyscale = FRACUNIT
    objeto.scale = FRACUNIT*3/2
    objeto.tics = -1
    objeto.fuse = 0
    objeto.drawonlyforplayer = nil
    objeto.dontdrawforviewmobj = nil
end

COM_AddCommand("fonosprites", function(player)
    CONS_Printf(player, "========== SPRITES FONOKIDS ==========")
    CONS_Printf(player, "Sprites activos por palabra:")
    CONS_Printf(player, "mano, mapa, pato, bala")
    CONS_Printf(player, "gato, mesa, auto, perro")
    CONS_Printf(player, "sopa, pan, queso, manzana")
    CONS_Printf(player, "bus, tren, barco, banco")
    CONS_Printf(player, "pala, papa")
    CONS_Printf(player, "======================================")
end)



-- ================================
-- Estados visuales por palabra FonoKids
-- ================================

freeslot("SPR_FONI")

freeslot(
    "S_FONO_MANO",
    "S_FONO_MAPA",
    "S_FONO_PATO",
    "S_FONO_BALA",
    "S_FONO_GATO",
    "S_FONO_MESA",
    "S_FONO_AUTO",
    "S_FONO_PERRO",
    "S_FONO_SOPA",
    "S_FONO_PAN",
    "S_FONO_QUESO",
    "S_FONO_MANZANA",
    "S_FONO_BUS",
    "S_FONO_TREN",
    "S_FONO_BARCO",
    "S_FONO_BANCO",
    "S_FONO_PALA",
    "S_FONO_PAPA",
    "S_FONO_SOL",
    "S_FONO_FLOR",
    "S_FONO_PELOTA",
    "S_FONO_ZAPATO",
    "S_FONO_TOMATE",
    "S_FONO_CONEJO",
    "S_FONO_CABALLO",
    "S_FONO_BALLENA",
    "S_FONO_MARIPOSA",
    "S_FONO_ELEFANTE",
    "S_FONO_COCODRILO",
    "S_FONO_CHOCOLATE"
)


fonoSpriteStates = {
    mano = S_FONO_MANO,
    mapa = S_FONO_MAPA,
    pato = S_FONO_PATO,
    bala = S_FONO_BALA,
    gato = S_FONO_GATO,
    mesa = S_FONO_MESA,
    auto = S_FONO_AUTO,
    perro = S_FONO_PERRO,
    sopa = S_FONO_SOPA,
    pan = S_FONO_PAN,
    queso = S_FONO_QUESO,
    manzana = S_FONO_MANZANA,
    bus = S_FONO_BUS,
    tren = S_FONO_TREN,
    barco = S_FONO_BARCO,
    banco = S_FONO_BANCO,
    pala = S_FONO_PALA,
    papa = S_FONO_PAPA,
    sol = S_FONO_SOL,
    flor = S_FONO_FLOR,
    pelota = S_FONO_PELOTA,
    zapato = S_FONO_ZAPATO,
    tomate = S_FONO_TOMATE,
    conejo = S_FONO_CONEJO,
    caballo = S_FONO_CABALLO,
    ballena = S_FONO_BALLENA,
    mariposa = S_FONO_MARIPOSA,
    elefante = S_FONO_ELEFANTE,
    cocodrilo = S_FONO_COCODRILO,
    chocolate = S_FONO_CHOCOLATE
}

for palabra, estado in pairs(fonoSpriteStates) do
    states[estado] = {
        sprite = SPR_FONI, frame = fonoSpriteFrames[palabra],
        tics = -1, nextstate = estado
    }
end



-- ================================
-- Debug visual de sprites FonoKids
-- ================================

COM_AddCommand("fonospritecheck", function(player)
    CONS_Printf(player, "========== SPRITE CHECK ==========")

    if SPR_FONI ~= nil then
        CONS_Printf(player, "SPR_FONI existe.")
    else
        CONS_Printf(player, "SPR_FONI NO existe.")
    end

    if fonoSpriteFrames ~= nil then
        CONS_Printf(player, "fonoSpriteFrames existe.")
    else
        CONS_Printf(player, "fonoSpriteFrames NO existe.")
    end

    if fonoSpriteStates ~= nil then
        CONS_Printf(player, "fonoSpriteStates existe.")
    else
        CONS_Printf(player, "fonoSpriteStates NO existe.")
    end

    if objetosFono ~= nil then
        local total = 0

        for objeto, palabra in pairs(objetosFono) do
            if objeto ~= nil and objeto.valid then
                total = total + 1
                CONS_Printf(player, "Objeto activo: " .. tostring(palabra))
                CONS_Printf(player, "  sprite/frame/state revisados.")
            end
        end

        CONS_Printf(player, "Objetos activos: " .. tostring(total))
    else
        CONS_Printf(player, "objetosFono NO existe.")
    end

    CONS_Printf(player, "==================================")
end)


-- ==========================================
-- COMPATIBILIDAD DE SPRITES 3D FONOKIDS
-- ==========================================
-- Los PNG son de 96x96. Se fuerza explícitamente:
-- centro horizontal = 48, base vertical = 96,
-- opacidad completa y estado visual permanente.

addHook("MobjThinker", function(objeto)
    if objeto == nil or objeto.valid == false then
        return
    end

    local palabra = objeto.fono_palabra

    if palabra == nil and objetosFono ~= nil then
        palabra = objetosFono[objeto]
    end

    if palabra == nil then
        return
    end

    local estado = fonoSpriteStates[palabra]
    local frame = fonoSpriteFrames[palabra]
    if estado ~= nil and frame ~= nil
    and (objeto.state ~= estado or objeto.sprite ~= SPR_FONI
    or objeto.frame ~= (frame|FF_FULLBRIGHT)) then
        fonoAplicarSpritePalabra(objeto, palabra)
    end

    -- Evitar que quede debajo del terreno.
    local alturaSegura = objeto.floorz + 36*FRACUNIT

    if objeto.z < alturaSegura then
        objeto.z = alturaSegura
    end
end, MT_FONO_OBJETO)


-- ==========================================
-- EVALUACION DESCRIPTIVA DE PRODUCCION ORAL
-- ==========================================
-- Esta capa no diagnostica. La evaluadora registra manualmente
-- lo que escucha despues de cada palabra seleccionada en el juego.

local function fonoAsegurarProducciones()
    if sesion.producciones_pendientes == nil then
        sesion.producciones_pendientes = {}
    end

    if sesion.producciones_detalle == nil then
        sesion.producciones_detalle = {}
    end
end

fonoEncolarProduccion = function(palabra)
    if palabra == nil or palabra == "" then
        return
    end

    fonoAsegurarProducciones()
    table.insert(sesion.producciones_pendientes, tostring(palabra))
end

local fonoResultadosProduccion = {
    ["1"] = "correcta",
    ["2"] = "omision",
    ["3"] = "sustitucion",
    ["4"] = "distorsion",
    ["5"] = "con_ayuda",
    correcta = "correcta",
    omision = "omision",
    sustitucion = "sustitucion",
    distorsion = "distorsion",
    ayuda = "con_ayuda",
    con_ayuda = "con_ayuda"
}

local function fonoContarProducciones()
    local conteo = {
        correcta = 0,
        omision = 0,
        sustitucion = 0,
        distorsion = 0,
        con_ayuda = 0
    }

    fonoAsegurarProducciones()

    for i = 1, #sesion.producciones_detalle do
        local resultado = sesion.producciones_detalle[i].resultado

        if conteo[resultado] ~= nil then
            conteo[resultado] = conteo[resultado] + 1
        end
    end

    return conteo
end

local function fonoMostrarProducciones(player)
    local conteo = fonoContarProducciones()

    CONS_Printf(player, "===== PRODUCCION ORAL OBSERVADA =====")
    CONS_Printf(player, "Edad registrada: " .. tostring(sesion.edad or "no_registrada"))
    CONS_Printf(player, "Registros: " .. tostring(#sesion.producciones_detalle))
    CONS_Printf(player, "Pendientes: " .. tostring(#sesion.producciones_pendientes))
    CONS_Printf(player, "Correctas: " .. tostring(conteo.correcta))
    CONS_Printf(player, "Omisiones: " .. tostring(conteo.omision))
    CONS_Printf(player, "Sustituciones: " .. tostring(conteo.sustitucion))
    CONS_Printf(player, "Distorsiones: " .. tostring(conteo.distorsion))
    CONS_Printf(player, "Con ayuda: " .. tostring(conteo.con_ayuda))

    if #sesion.producciones_detalle > 0 then
        CONS_Printf(player, "Detalle:")

        for i = 1, #sesion.producciones_detalle do
            local produccion = sesion.producciones_detalle[i]
            local linea = tostring(i) .. ". " .. string.upper(tostring(produccion.palabra)) .. " = " .. string.upper(tostring(produccion.resultado))

            if produccion.nota ~= nil and produccion.nota ~= "" then
                linea = linea .. " / nota: " .. tostring(produccion.nota)
            end

            CONS_Printf(player, linea)
        end
    end

    if #sesion.producciones_pendientes > 0 then
        CONS_Printf(player, "Siguiente pendiente: " .. string.upper(tostring(sesion.producciones_pendientes[1])))
    end

    CONS_Printf(player, "Registro descriptivo; no constituye diagnostico.")
    CONS_Printf(player, "=====================================")
end

COM_AddCommand("fonosesion", function(player, codigo, edad)
    if codigo == nil or codigo == "" then
        CONS_Printf(player, "Uso: fonosesion <codigo_anonimo> <edad>")
        CONS_Printf(player, "Ejemplo: fonosesion Nino_002 5a4m")
        CONS_Printf(player, "No uses el nombre real del nino.")
        return
    end

    fonoDatosParticipante.codigo = tostring(codigo)

    if edad == nil or edad == "" then
        fonoDatosParticipante.edad = "no_registrada"
    else
        fonoDatosParticipante.edad = tostring(edad)
    end

    fonoLimpiarObjetosActivos()
    fonoReiniciarFlujo()
    iniciarSesion()

    CONS_Printf(player, "Sesion descriptiva preparada.")
    CONS_Printf(player, "Codigo anonimo: " .. tostring(sesion.jugador))
    CONS_Printf(player, "Edad: " .. tostring(sesion.edad))
    CONS_Printf(player, "Ahora inicia una actividad, por ejemplo fonoma2.")
end)

fonoRegistrarProduccion = function(player, codigo, nota)
    local clave = string.lower(tostring(codigo or ""))
    local resultado = fonoResultadosProduccion[clave]

    if resultado == nil then
        CONS_Printf(player, "Uso: fonoproduccion <1-5> [nota_sin_espacios]")
        CONS_Printf(player, "1 correcta | 2 omision | 3 sustitucion")
        CONS_Printf(player, "4 distorsion | 5 con ayuda")
        return false
    end

    fonoAsegurarProducciones()

    local actividadPares = fonoEsActividadPares ~= nil and fonoEsActividadPares() == true

    if actividadPares == true then
        if fonoPares == nil
        or fonoPares.activo ~= true
        or fonoPares.esperandoEvaluacion ~= true then
            CONS_Printf(player, "No hay una evaluacion de pares pendiente.")
            return false
        end
    end

    if #sesion.producciones_pendientes == 0 then
        CONS_Printf(player, "No hay palabras pendientes.")
        CONS_Printf(player, "Primero toca una opcion dentro de la actividad.")
        return false
    end

    local palabra = table.remove(sesion.producciones_pendientes, 1)

    table.insert(sesion.producciones_detalle, {
        palabra = palabra,
        resultado = resultado,
        nota = tostring(nota or "")
    })

    if resultado == "con_ayuda" then
        sesion.ayudas = (sesion.ayudas or 0) + 1
    end

    CONS_Printf(player, "Produccion registrada: " .. string.upper(tostring(palabra)) .. " = " .. string.upper(resultado))

    if gamemap == detectives.mapa
    and detectives.activo == true then

        if player ~= nil then
            player.fono_hud_timer = 0
        end

        if sesion.correctos >= sesion.total_esperado
        and #sesion.producciones_pendientes == 0 then

            sesion.completado = true
            sesion.tiempo_fin = leveltime

            CONS_Printf(player, "Busqueda completada!")

        end

        return true

    end

    if actividadPares == true then
        fonoPares.esperandoEvaluacion = false
        fonoPares.palabraObjetivo = nil

        if player ~= nil then
            player.fono_hud_timer = 0
            player.fono_hud_linea1 = nil
            player.fono_hud_linea2 = nil
        end

        if fonoAvanzarPares ~= nil then
            fonoAvanzarPares(player)
        end

        return true
    end

    if #sesion.producciones_pendientes > 0 then
        CONS_Printf(player, "Siguiente pendiente: " .. string.upper(tostring(sesion.producciones_pendientes[1])))
    elseif sesion.completado == true then
        CONS_Printf(player, "Todas las producciones pendientes fueron registradas.")
        CONS_Printf(player, "Actualizando reporte descriptivo...")
        mostrarReporteDescriptivo(player)
    end

    return true
end

COM_AddCommand("fonoproduccion", function(player, codigo, nota)
    fonoRegistrarProduccion(player, codigo, nota)
end)

COM_AddCommand("fono1", function(player)
    fonoRegistrarProduccion(player, "1", "")
end)

COM_AddCommand("fono2", function(player)
    fonoRegistrarProduccion(player, "2", "")
end)

COM_AddCommand("fono3", function(player)
    fonoRegistrarProduccion(player, "3", "")
end)

COM_AddCommand("fono4", function(player)
    fonoRegistrarProduccion(player, "4", "")
end)

COM_AddCommand("fono5", function(player)
    fonoRegistrarProduccion(player, "5", "")
end)

local fonoTeclasProduccion = {
    ["1"] = "1",
    ["2"] = "2",
    ["3"] = "3",
    ["4"] = "4",
    ["5"] = "5",
    ["KEYPAD1"] = "1",
    ["KEYPAD2"] = "2",
    ["KEYPAD3"] = "3",
    ["KEYPAD4"] = "4",
    ["KEYPAD5"] = "5",
    ["NUMPAD1"] = "1",
    ["NUMPAD2"] = "2",
    ["NUMPAD3"] = "3",
    ["NUMPAD4"] = "4",
    ["NUMPAD5"] = "5"
}

addHook("KeyDown", function(evento)
    if evento == nil or evento.repeated == true then
        return
    end

    local esperandoPares = fonoPares ~= nil
        and fonoPares.activo == true
        and fonoPares.esperandoEvaluacion == true

    local esperandoDetectives = gamemap == detectives.mapa
        and detectives.activo == true

    if sesion == nil
    or not (esperandoPares or esperandoDetectives)
    or sesion.producciones_pendientes == nil
    or #sesion.producciones_pendientes == 0 then
        return
    end

    local nombreTecla = string.upper(tostring(evento.name or ""))
    local codigo = fonoTeclasProduccion[nombreTecla]

    if codigo == nil then
        return
    end

    if consoleplayer == nil then
        return
    end

    if fonoRegistrarProduccion(consoleplayer, codigo, "") == true then
        return true
    end
end)

COM_AddCommand("fonoproducciondeshacer", function(player)
    if gamemap == detectives.mapa then
        CONS_Printf(player, "Deshacer no disponible en esta mision.")
        return
    end

    fonoAsegurarProducciones()

    if #sesion.producciones_detalle == 0 then
        CONS_Printf(player, "No hay producciones para deshacer.")
        return
    end

    if fonoEsActividadPares() == true then
        -- Solo retroceder antes de mostrar el siguiente par. Una etapa ya
        -- guardada en la aventura no puede editarse desde esta cola local.
        if fonoPares.activo ~= true or fonoPares.esperandoSiguiente ~= true then
            CONS_Printf(player, "Solo puedes deshacer antes de que aparezca el siguiente par.")
            return
        end
        fonoPares.indice = fonoPares.indice - 1
        fonoPares.esperandoSiguiente = false
        fonoPares.ticsEspera = 0
        fonoPares.playerEspera = nil
        fonoPares.esperandoEvaluacion = true
        fonoPares.palabraObjetivo = sesion.producciones_detalle[#sesion.producciones_detalle].palabra
        fonoSetHud(player, "PRODUCCION: " .. string.upper(fonoPares.palabraObjetivo),
            "1-5 PARA REGISTRAR", TICRATE * 60)
    end

    local produccion = table.remove(sesion.producciones_detalle)
    table.insert(sesion.producciones_pendientes, 1, produccion.palabra)

    if produccion.resultado == "con_ayuda" and (sesion.ayudas or 0) > 0 then
        sesion.ayudas = sesion.ayudas - 1
    end

    CONS_Printf(player, "Registro deshecho: " .. string.upper(tostring(produccion.palabra)))
end)

COM_AddCommand("fonoproducciones", function(player)
    fonoMostrarProducciones(player)
end)

COM_AddCommand("fonoevaluacion", function(player)
    CONS_Printf(player, "====== EVALUACION DESCRIPTIVA ======")
    CONS_Printf(player, "1) fonosesion Nino_002 5a4m")
    CONS_Printf(player, "2) Inicia una actividad: fonoma2")
    CONS_Printf(player, "3) Tras cada eleccion registra lo escuchado:")
    CONS_Printf(player, "   fonoproduccion 1 -> correcta")
    CONS_Printf(player, "   fonoproduccion 2 -> omision")
    CONS_Printf(player, "   fonoproduccion 3 bato -> sustitucion")
    CONS_Printf(player, "   fonoproduccion 4 -> distorsion")
    CONS_Printf(player, "   fonoproduccion 5 -> con ayuda")
    CONS_Printf(player, "4) fonoproducciones o fonoreporte")
    CONS_Printf(player, "5) fonojson para exportar")
    CONS_Printf(player, "No uses nombres reales.")
    CONS_Printf(player, "====================================")
end)

local mostrarReporteDescriptivoBaseEvaluacion = mostrarReporteDescriptivo

mostrarReporteDescriptivo = function(player)
    mostrarReporteDescriptivoBaseEvaluacion(player)
    fonoMostrarProducciones(player)
end


-- ==========================================
-- AVENTURA EDUCATIVA Y PREMIO DE JUEGO LIBRE
-- ==========================================
-- Flujo v0.0.11:
--   MAPA0 -> seis actividades por secciones y checkpoints -> meta
--   -> Greenflower por tiempo limitado -> MAPA0 -> nuevo ciclo educativo.
-- El progreso depende de completar cada actividad, no de acertarlas todas.

fonoFlujoSesion = {
    activo = false,
    fase = "inactiva",
    indiceActividad = 0,
    resultados = {},
    actividadCapturada = false,
    duracionJuegoSegundos = 300,
    tiempoJuegoRestante = 0,
    avisoTreintaSegundos = false,
    mapaEducativo = 100,
    mapaJuego = 1,
    reporteFinalPendiente = false,
    reiniciarActividadesAlVolver = false,
    checkpointActual = 0,
    sectorAnterior = nil,
    posicionSegura = nil,
    ticsAvisoBloqueo = 0
}

addHook("PlayerCmd", function(player, cmd)
    if not fonoBienvenidaVisible() or cmd == nil then return end
    cmd.forwardmove = 0
    cmd.sidemove = 0
    cmd.buttons = 0
end)

addHook("HUD", function(v, player)
    if player == nil or not fonoBienvenidaVisible() then return end
    if menuactive == true then return end

    v.fadeScreen(0xFF00, 16)

    if detectives.menuSilabas == true then

        v.drawString(160, 30, "DETECTIVES DE SONIDOS", V_YELLOWMAP, "center")
        v.drawString(160, 52, "ELIGE EL INICIO DE PALABRA", 0, "thin-center")

        v.drawString(160, 72, "1 - MA", V_YELLOWMAP, "center")
        v.drawString(160, 90, "2 - PA", V_YELLOWMAP, "center")
        v.drawString(160, 108, "3 - BA", V_YELLOWMAP, "center")
        v.drawString(160, 126, "4 - ME", V_YELLOWMAP, "center")
        v.drawString(160, 153, "5 - RECORRIDO COMPLETO", V_YELLOWMAP, "thin-center")
        v.drawString(160, 177, "0 - VOLVER", 0, "small-center")

        return
    end
    v.drawString(160, 44, "SONIC FONOKIDS", V_YELLOWMAP, "center")
    v.drawString(160, 68, "APRENDE, EXPLORA Y JUEGA", 0, "thin-center")
    v.drawString(160, 84, "1 / ENTER: AVENTURA CLASICA", V_YELLOWMAP, "thin-center")
    v.drawString(160, 98, "2: DETECTIVES DE SONIDOS", V_YELLOWMAP, "thin-center")
    v.drawString(160, 112, "3: CIRCUITO DE CARRERAS", V_YELLOWMAP, "thin-center")
    v.drawString(160, 126, "4: EL RIO DE LAS SILABAS", V_YELLOWMAP, "thin-center")
    v.drawString(160, 140, "5: ISLA FONOKIDS", V_YELLOWMAP, "thin-center")
    v.drawString(160, 156, "REGISTRO ORAL: ADULTO CON TECLAS 1-5", 0, "small-center")
    v.drawString(160, 170, "DEMO_001 | EDAD SIN REGISTRAR", 0, "small-center")
end, "game")

-- "La vuelta al cerro": seis claros alrededor de una laguna, y al centro
-- un cerro con la meta. El mapa sale de Tools/generar_mapa_aventura.py.
local fonoMapaAventura = {
    sectorInicio = 100,
    sectorPuente = 161,
    sectorMeta = 170,
    checkpointsTotal = 5,
    inicioX = 0,
    inicioY = -1840 * FRACUNIT,
    inicioZ = 0,
    inicioAngulo = ANGLE_90
}

-- Un checkpoint en cada camino, mirando al claro que sigue.
local fonoCheckpointsMapa = {
    {
        x = -781 * FRACUNIT,
        y = -1189 * FRACUNIT,
        z = 0,
        siguienteX = -1420 * FRACUNIT,
        siguienteY = -820 * FRACUNIT
    },
    {
        x = -1420 * FRACUNIT,
        y = 82 * FRACUNIT,
        z = 0,
        siguienteX = -1420 * FRACUNIT,
        siguienteY = 820 * FRACUNIT
    },
    {
        x = -639 * FRACUNIT,
        y = 1271 * FRACUNIT,
        z = 0,
        siguienteX = 0,
        siguienteY = 1640 * FRACUNIT
    },
    {
        x = 781 * FRACUNIT,
        y = 1189 * FRACUNIT,
        z = 0,
        siguienteX = 1420 * FRACUNIT,
        siguienteY = 820 * FRACUNIT
    },
    {
        x = 1420 * FRACUNIT,
        y = -82 * FRACUNIT,
        z = 0,
        siguienteX = 1420 * FRACUNIT,
        siguienteY = -820 * FRACUNIT
    }
}

local fonoCheckpointsVisuales = {}
local fonoIndiceCheckpointVisual = {}

fonoLimpiarCheckpointsVisuales = function()
    for i = 1, #fonoCheckpointsVisuales do
        local checkpoint = fonoCheckpointsVisuales[i]

        if checkpoint ~= nil and checkpoint.valid then
            P_RemoveMobj(checkpoint)
        end
    end

    fonoCheckpointsVisuales = {}
    fonoIndiceCheckpointVisual = {}
end

local function fonoCrearCheckpointsVisuales()
    fonoLimpiarCheckpointsVisuales()

    for i = 1, #fonoCheckpointsMapa do
        local datos = fonoCheckpointsMapa[i]
        local checkpoint = P_SpawnMobj(datos.x, datos.y, datos.z, MT_STARPOST)

        if checkpoint ~= nil then
            checkpoint.health = i
            checkpoint.angle = R_PointToAngle2(datos.x, datos.y,
                datos.siguienteX, datos.siguienteY)
            fonoIndiceCheckpointVisual[checkpoint] = i
            table.insert(fonoCheckpointsVisuales, checkpoint)
        end
    end
end

local function fonoCopiarLista(lista)
    local copia = {}

    if lista == nil then
        return copia
    end

    for i = 1, #lista do
        local elemento = lista[i]

        if type(elemento) == "table" then
            local elementoCopia = {}

            for clave, valor in pairs(elemento) do
                elementoCopia[clave] = valor
            end

            table.insert(copia, elementoCopia)
        else
            table.insert(copia, elemento)
        end
    end

    return copia
end

local function fonoCapturarActividadActual()
    if sesion == nil then
        return
    end

    table.insert(fonoFlujoSesion.resultados, {
        actividad = tostring(sesion.actividad or "sin_actividad"),
        objetivo = tostring(sesion.objetivo or "sin_objetivo"),
        intentos = sesion.intentos or 0,
        correctos = sesion.correctos or 0,
        errores = sesion.errores or 0,
        ayudas = sesion.ayudas or 0,
        pares_detalle = fonoCopiarLista(sesion.pares_detalle),
        producciones_detalle = fonoCopiarLista(sesion.producciones_detalle)
    })
end

local function fonoMostrarResumenAventura(player)
    local totalIntentos = 0
    local totalCorrectos = 0
    local totalErrores = 0
    local totalProducciones = 0
    local totalAyudas = 0

    CONS_Printf(player, "========== RESUMEN DE AVENTURA ==========")
    CONS_Printf(player, "Participante: " .. tostring(fonoDatosParticipante.codigo))
    CONS_Printf(player, "Edad registrada: " .. tostring(fonoDatosParticipante.edad))
    CONS_Printf(player, "Actividades completadas: " .. tostring(#fonoFlujoSesion.resultados))

    for i = 1, #fonoFlujoSesion.resultados do
        local resultado = fonoFlujoSesion.resultados[i]
        local producciones = resultado.producciones_detalle or {}

        totalIntentos = totalIntentos + (resultado.intentos or 0)
        totalCorrectos = totalCorrectos + (resultado.correctos or 0)
        totalErrores = totalErrores + (resultado.errores or 0)
        totalAyudas = totalAyudas + (resultado.ayudas or 0)
        totalProducciones = totalProducciones + #producciones

        CONS_Printf(player, "Actividad " .. tostring(i) .. ": " .. tostring(resultado.objetivo))
        CONS_Printf(player, "  Intentos: " .. tostring(resultado.intentos or 0)
            .. " | correctos: " .. tostring(resultado.correctos or 0)
            .. " | errores: " .. tostring(resultado.errores or 0))
        CONS_Printf(player, "  Producciones registradas: " .. tostring(#producciones))
    end

    CONS_Printf(player, "Totales de seleccion:")
    CONS_Printf(player, "  Intentos: " .. tostring(totalIntentos))
    CONS_Printf(player, "  Correctos: " .. tostring(totalCorrectos))
    CONS_Printf(player, "  Errores: " .. tostring(totalErrores))
    CONS_Printf(player, "  Ayudas: " .. tostring(totalAyudas))
    CONS_Printf(player, "  Producciones observadas: " .. tostring(totalProducciones))
    CONS_Printf(player, "Juego libre: " .. tostring(fonoFlujoSesion.duracionJuegoSegundos) .. " segundos configurados")
    CONS_Printf(player, "Registro descriptivo; no constituye diagnostico.")
    CONS_Printf(player, "=========================================")
end

fonoReiniciarFlujo = function()
    local duracionConfigurada = fonoFlujoSesion.duracionJuegoSegundos or 300

    fonoFlujoSesion.activo = false
    fonoFlujoSesion.fase = "inactiva"
    fonoFlujoSesion.origenPremio = nil
    fonoFlujoSesion.indiceActividad = 0
    fonoFlujoSesion.resultados = {}
    fonoFlujoSesion.actividadCapturada = false
    fonoFlujoSesion.duracionJuegoSegundos = duracionConfigurada
    fonoFlujoSesion.tiempoJuegoRestante = 0
    fonoFlujoSesion.avisoTreintaSegundos = false
    fonoFlujoSesion.reporteFinalPendiente = false
    fonoFlujoSesion.reiniciarActividadesAlVolver = false
    fonoFlujoSesion.checkpointActual = 0
    fonoFlujoSesion.sectorAnterior = nil
    fonoFlujoSesion.posicionSegura = nil
    fonoFlujoSesion.ticsAvisoBloqueo = 0
    fonoCentroActividad = nil

    if fonoLimpiarCheckpointsVisuales ~= nil then
        fonoLimpiarCheckpointsVisuales()
    end
end

local fonoActividadesAventura = {
    {
        nombre = "Silaba inicial MA",
        nombreCorto = "SILABA MA",
        sector = 100,
        checkpoint = 101,
        -- Un poco a la derecha: deja a la vista el cerro y la salida.
        centro = { x = 0, y = -1640 * FRACUNIT,
            z = 0, angle = 60 * ANG1 },
        iniciar = function(player)
            fonoIniciarParesSilaba(player, "MA", fonoDefinicionesPares.MA, "ETAPA 1/6: Silaba inicial MA")
        end
    },
    {
        nombre = "Silaba inicial PA",
        nombreCorto = "SILABA PA",
        sector = 110,
        checkpoint = 111,
        centro = { x = -1420 * FRACUNIT, y = -820 * FRACUNIT,
            z = 0, angle = 150 * ANG1 },
        iniciar = function(player)
            fonoIniciarParesSilaba(player, "PA", fonoDefinicionesPares.PA, "ETAPA 2/6: Silaba inicial PA")
        end
    },
    {
        nombre = "Silaba inicial BA",
        nombreCorto = "SILABA BA",
        sector = 120,
        checkpoint = 121,
        centro = { x = -1420 * FRACUNIT, y = 820 * FRACUNIT,
            z = 0, angle = 90 * ANG1 },
        iniciar = function(player)
            fonoIniciarParesSilaba(player, "BA", fonoDefinicionesPares.BA, "ETAPA 3/6: Silaba inicial BA")
        end
    },
    {
        nombre = "Vocabulario ANIMALES",
        nombreCorto = "ANIMALES",
        sector = 130,
        checkpoint = 131,
        centro = { x = 0, y = 1640 * FRACUNIT,
            z = 0, angle = 30 * ANG1 },
        iniciar = function(player)
            fonoIniciarParesCategoria(player, "animal", fonoDefinicionesPares.animal, "ETAPA 4/6: Vocabulario ANIMALES")
        end
    },
    {
        nombre = "Vocabulario COMIDAS",
        nombreCorto = "COMIDAS",
        sector = 140,
        checkpoint = 150,
        centro = { x = 1420 * FRACUNIT, y = 820 * FRACUNIT,
            z = 0, angle = -30 * ANG1 },
        iniciar = function(player)
            fonoIniciarParesCategoria(player, "comida", fonoDefinicionesPares.comida, "ETAPA 5/6: Vocabulario COMIDAS")
        end
    },
    {
        nombre = "Vocabulario TRANSPORTES",
        nombreCorto = "TRANSPORTES",
        sector = 160,
        checkpoint = nil,
        centro = { x = 1420 * FRACUNIT, y = -820 * FRACUNIT,
            z = 0, angle = -90 * ANG1 },
        iniciar = function(player)
            fonoIniciarParesCategoria(player, "transporte", fonoDefinicionesPares.transporte, "ETAPA 6/6: Vocabulario TRANSPORTES")
        end
    }
}

local function fonoObtenerSectorJugador(player)
    if player == nil
    or player.mo == nil
    or player.mo.valid == false
    or player.mo.subsector == nil
    or player.mo.subsector.sector == nil then
        return nil
    end

    return player.mo.subsector.sector.tag
end

local function fonoGuardarPosicionSegura(player)
    if player == nil or player.mo == nil or player.mo.valid == false then
        return
    end

    -- Reutilizar la posicion evita crear una tabla en cada PlayerThink.
    local posicion = fonoFlujoSesion.posicionSegura
    if posicion == nil then
        posicion = {}
        fonoFlujoSesion.posicionSegura = posicion
    end
    posicion.x = player.mo.x
    posicion.y = player.mo.y
    posicion.z = player.mo.z
    posicion.angle = player.mo.angle
end

local function fonoRegresarAPosicionSegura(player)
    if player == nil
    or player.mo == nil
    or player.mo.valid == false
    or fonoFlujoSesion.posicionSegura == nil then
        return
    end

    local posicion = fonoFlujoSesion.posicionSegura

    P_SetOrigin(player.mo, posicion.x, posicion.y, posicion.z)
    player.mo.angle = posicion.angle
    player.mo.momx = 0
    player.mo.momy = 0
    player.mo.momz = 0
end

local function fonoAvisarPasoBloqueado(player, titulo, mensaje)
    if fonoFlujoSesion.ticsAvisoBloqueo > 0 then
        return
    end

    fonoFlujoSesion.ticsAvisoBloqueo = TICRATE * 2

    CONS_Printf(player, tostring(mensaje))

    if fonoSetHud ~= nil then
        fonoSetHud(player, tostring(titulo), "COMPLETA LA ACTIVIDAD", TICRATE * 2)
    end
end

local function fonoPrepararMeta(player)
    fonoFlujoSesion.fase = "meta_lista"

    CONS_Printf(player, "Todas las actividades fueron completadas.")
    CONS_Printf(player, "Meta desbloqueada: cruza el puente y sube al cerro.")

    if fonoSetHud ~= nil then
        fonoSetHud(player, "¡META DESBLOQUEADA!", "SUBE AL CERRO", TICRATE * 8)
    end
end

local function fonoIniciarActividadAventura(player, indice)
    local actividad = fonoActividadesAventura[indice]

    if actividad == nil then
        return false
    end

    local centro = actividad.centro

    if centro ~= nil then
        fonoCentroActividad = {
            x = centro.x,
            y = centro.y,
            z = centro.z,
            angle = centro.angle
        }
    else
        fonoCentroActividad = nil
    end

    fonoFlujoSesion.indiceActividad = indice
    fonoFlujoSesion.actividadCapturada = false
    fonoFlujoSesion.fase = "educativa"
    fonoFlujoSesion.sectorAnterior = fonoObtenerSectorJugador(player)
    fonoGuardarPosicionSegura(player)

    CONS_Printf(player, "Iniciando actividad " .. tostring(indice)
        .. " de " .. tostring(#fonoActividadesAventura)
        .. ": " .. tostring(actividad.nombre))

    actividad.iniciar(player)
    return true
end

local function fonoIniciarCicloEducativo(player, esReinicioAutomatico)
    if player == nil or player.mo == nil or player.mo.valid == false then
        return false
    end

    fonoReiniciarFlujo()
    fonoFlujoSesion.activo = true
    fonoCrearCheckpointsVisuales()

    P_SetOrigin(player.mo, fonoMapaAventura.inicioX,
        fonoMapaAventura.inicioY, fonoMapaAventura.inicioZ)
    player.starpostnum = 0
    player.starpostbit = 0
    player.mo.angle = fonoMapaAventura.inicioAngulo
    player.mo.momx = 0
    player.mo.momy = 0
    player.mo.momz = 0
    player.rings = 20

    CONS_Printf(player, "========== AVENTURA SONIC FONOKIDS ==========")

    if esReinicioAutomatico == true then
        CONS_Printf(player, "El tiempo de juego libre termino.")
        CONS_Printf(player, "Comienza un nuevo recorrido educativo desde la etapa 1.")
    end

    CONS_Printf(player, "Participante anonimo: "
        .. tostring(fonoDatosParticipante.codigo))
    CONS_Printf(player, "Edad: " .. tostring(fonoDatosParticipante.edad))
    CONS_Printf(player, "Completa seis actividades distribuidas por el nivel.")
    CONS_Printf(player, "Los objetos aparecen automaticamente al entrar a cada etapa.")
    CONS_Printf(player, "Cada checkpoint se abre al terminar la etapa anterior.")
    CONS_Printf(player, "El muro de la meta desaparece al completar transportes.")
    CONS_Printf(player, "No es necesario acertar todo: se premia completar el recorrido.")
    CONS_Printf(player, "================================================")

    if esReinicioAutomatico == true and fonoSetHud ~= nil then
        fonoSetHud(player, "NUEVO CICLO EDUCATIVO",
            "ETAPA 1: SILABA MA", TICRATE * 8)
    end

    return fonoIniciarActividadAventura(player, 1)
end

local function fonoCompletarReinicioEducativo(player)
    if fonoFlujoSesion.fase ~= "reiniciando_educativa"
    or fonoFlujoSesion.reporteFinalPendiente ~= true
    or player == nil
    or player.mo == nil
    or player.mo.valid == false then
        return false
    end

    -- Cerramos el pendiente antes de iniciar para impedir que PlayerSpawn y
    -- ThinkFrame ejecuten el mismo reinicio durante el cambio de mapa.
    fonoFlujoSesion.reporteFinalPendiente = false

    CONS_Printf(player, "Recorrido anterior completado.")
    fonoMostrarResumenAventura(player)
    return fonoIniciarCicloEducativo(player, true)
end

local function fonoCompletarFinalizacion(player)
    if player == nil or player.mo == nil or player.mo.valid == false then return end
    if fonoFlujoSesion.fase == "finalizada"
    and fonoFlujoSesion.reporteFinalPendiente == true then
        fonoFlujoSesion.reporteFinalPendiente = false
        player.rings = 20

        CONS_Printf(player, "La aventura Sonic FonoKids finalizo correctamente.")
        fonoMostrarResumenAventura(player)

        if fonoSetHud ~= nil then
            fonoSetHud(player, "SESION FINALIZADA", "¡GRACIAS POR JUGAR!", TICRATE * 10)
        end
    end
end

local function fonoIrAlJuegoLibre(player)
    if fonoFlujoSesion.fase == "cambiando_juego"
    or fonoFlujoSesion.fase == "juego" then
        return
    end

    if sesion.tiempo_fin == nil then sesion.tiempo_fin = leveltime end
    fonoLimpiarObjetosActivos()
    fonoFlujoSesion.fase = "cambiando_juego"

    CONS_Printf(player, "Todas las actividades fueron completadas.")
    CONS_Printf(player, "Premio desbloqueado: juego libre en Greenflower Zone Act 1.")
    CONS_Printf(player, "Duracion: " .. tostring(fonoFlujoSesion.segundosPremio
        or fonoFlujoSesion.duracionJuegoSegundos) .. " segundos.")

    G_SetCustomExitVars(fonoFlujoSesion.mapaJuego, 1)
    G_ExitLevel()
end

local function fonoRegresarAlMapaEducativo(player, motivo)

    if fonoFlujoSesion.fase == "regresando"
    or fonoFlujoSesion.fase == "finalizada" then
        return
    end

    local destino = player or consoleplayer
    if destino == nil then return end

    fonoFlujoSesion.fase = "regresando"
    fonoFlujoSesion.reiniciarActividadesAlVolver = false

    CONS_Printf(destino, tostring(motivo or "Juego libre finalizado."))
    CONS_Printf(destino, "Regresando...")

    if fonoFlujoSesion.origenPremio ~= "detectives"
    and #fonoFlujoSesion.resultados > 0 then
        fonoMostrarResumenAventura(destino)
    end

    detectives.menuSilabas = false
    detectives.recorrido = nil
    fonoBienvenidaIniciada = false

    COM_BufInsertText(destino, "map " .. fonoIsla.regreso())
end

local revisarCierreActividadBaseAventura = revisarCierreActividad

revisarCierreActividad = function(player)
    revisarCierreActividadBaseAventura(player)

    if fonoFlujoSesion.activo ~= true
    or fonoFlujoSesion.fase ~= "educativa"
    or sesion.completado ~= true
    or fonoFlujoSesion.actividadCapturada == true then
        return
    end

    fonoFlujoSesion.actividadCapturada = true
    fonoCapturarActividadActual()

    if fonoFlujoSesion.indiceActividad < #fonoActividadesAventura then
        fonoFlujoSesion.fase = "checkpoint_listo"
        CONS_Printf(player, "Actividad guardada. Avanza al checkpoint de esta seccion.")

        if fonoSetHud ~= nil then
            fonoSetHud(player, "ACTIVIDAD COMPLETADA",
                "BUSCA CHECKPOINT " .. tostring(fonoFlujoSesion.indiceActividad)
                .. "/" .. tostring(fonoMapaAventura.checkpointsTotal), TICRATE * 8)
        end
    else
        CONS_Printf(player, "Circuito educativo completado.")
        fonoPrepararMeta(player)
    end
end

addHook("ThinkFrame", function()
    if fonoFlujoSesion.fase == "reiniciando_educativa"
    or (fonoFlujoSesion.fase == "finalizada"
    and fonoFlujoSesion.reporteFinalPendiente == true) then
        -- Dependiendo del cambio de mapa, SRB2 puede ejecutar PlayerSpawn
        -- antes que MapLoad. El primer frame con un jugador valido garantiza
        -- que el nuevo ciclo educativo comience en ambos ordenes de eventos.
        for player in players.iterate do
            if player.mo ~= nil and player.mo.valid then
                fonoCompletarReinicioEducativo(player)
                fonoCompletarFinalizacion(player)
                break
            end
        end

        return
    end

    if fonoFlujoSesion.fase ~= "juego" then
        return
    end

    if fonoFlujoSesion.tiempoJuegoRestante > 0 then
        fonoFlujoSesion.tiempoJuegoRestante = fonoFlujoSesion.tiempoJuegoRestante - 1
    end

    if fonoFlujoSesion.avisoTreintaSegundos ~= true
    and fonoFlujoSesion.tiempoJuegoRestante <= TICRATE * 30 then
        fonoFlujoSesion.avisoTreintaSegundos = true

        for player in players.iterate do
            CONS_Printf(player, "Quedan 30 segundos de juego libre.")
        end
    end

    if fonoFlujoSesion.tiempoJuegoRestante <= 0 then
        fonoRegresarAlMapaEducativo(consoleplayer,
            "Tiempo terminado. ¡Muy bien!")
    end
end)

addHook("MapLoad", function()
    fonoLimpiarObjetosActivos()

    if gamemap ~= detectives.mapa then
        detectives.recorrido = nil
        detectives.menuSilabas = false
    end

    -- MAPA2 es un modo independiente.
    if fonoMapaAparte() then
        local resultados = fonoFlujoSesion.resultados
        fonoReiniciarFlujo()
        fonoFlujoSesion.resultados = resultados
        fonoFlujoSesion.fase = "circuito"
        fonoBienvenidaIniciada = false

        for player in players.iterate do
            player.fono_hud_timer = 0
            player.fono_hud_anim = nil
        end

        return
    end

    if fonoFlujoSesion.fase == "cambiando_juego"
    and gamemap == fonoFlujoSesion.mapaJuego then
        fonoFlujoSesion.fase = "juego"
        fonoFlujoSesion.tiempoJuegoRestante = TICRATE
            * (fonoFlujoSesion.segundosPremio
            or fonoFlujoSesion.duracionJuegoSegundos)
        fonoFlujoSesion.avisoTreintaSegundos = false
        return
    end

    if (fonoFlujoSesion.fase == "regresando"
    or fonoFlujoSesion.fase == "circuito")
    and gamemap == fonoFlujoSesion.mapaEducativo then

        local resultados = fonoFlujoSesion.resultados

        fonoReiniciarFlujo()
        fonoFlujoSesion.resultados = resultados
        iniciarSesion()

        detectives.recorrido = nil
        detectives.menuSilabas = false
        fonoBienvenidaIniciada = false

        return
    end

    if fonoFlujoSesion.fase == "juego"
    and gamemap ~= fonoFlujoSesion.mapaEducativo then
        -- Las salidas normales conservan el premio: MAP01 puede avanzar
        -- a MAP02 y a los actos siguientes sin reiniciar el temporizador.
        return
    end

    -- Un map manual cancela el recorrido anterior y deja listo el inicio normal.
    fonoReiniciarFlujo()
    iniciarSesion()

    if gamemap == fonoFlujoSesion.mapaEducativo then
        fonoBienvenidaIniciada = false
    end
end)

addHook("GameQuit", function()
    detectives.recorrido = nil
    detectives.menuSilabas = false
    fonoLimpiarObjetosActivos()
    fonoReiniciarFlujo()
    iniciarSesion()
end)

addHook("PlayerSpawn", function(player)
    if fonoMapaAparte() then return end
    if fonoFlujoSesion.fase == "juego" then
        CONS_Printf(player, "========== ¡HORA DE JUGAR! ==========")
        CONS_Printf(player, "Explora libremente los actos de Greenflower Zone.")
        CONS_Printf(player, "El temporizador continua entre un acto y el siguiente.")
        CONS_Printf(player, "La actividad educativa ya fue guardada.")
        CONS_Printf(player, "=====================================")
        return
    end

    if fonoFlujoSesion.fase == "reiniciando_educativa"
    and fonoFlujoSesion.reporteFinalPendiente == true then
        fonoCompletarReinicioEducativo(player)
        return
    end

    fonoCompletarFinalizacion(player)
end)

addHook("TouchSpecial", function(special, toucher)
    local indice = fonoIndiceCheckpointVisual[special]

    if indice == nil
    or fonoFlujoSesion.activo ~= true
    or gamemap ~= fonoFlujoSesion.mapaEducativo then
        return
    end

    local habilitado = fonoFlujoSesion.checkpointActual >= indice
        or (fonoFlujoSesion.fase == "checkpoint_listo"
        and fonoFlujoSesion.indiceActividad == indice)

    if habilitado then
        return
    end

    local player = nil

    if toucher ~= nil then
        player = toucher.player
    end

    if player ~= nil then
        fonoAvisarPasoBloqueado(player, "CHECKPOINT BLOQUEADO",
            "Checkpoint bloqueado: activa y completa la actividad actual.")
    end

    return true
end, MT_STARPOST)

addHook("PlayerThink", function(player)
    if player == nil or player.mo == nil or player.mo.valid == false then
        return
    end

    if fonoFlujoSesion.ticsAvisoBloqueo > 0 then
        fonoFlujoSesion.ticsAvisoBloqueo = fonoFlujoSesion.ticsAvisoBloqueo - 1
    end

    if fonoFlujoSesion.activo == true
    and gamemap == fonoFlujoSesion.mapaEducativo then
        local sectorActual = fonoObtenerSectorJugador(player)
        local indice = fonoFlujoSesion.indiceActividad
        local actividad = fonoActividadesAventura[indice]

        if actividad ~= nil
        and sectorActual == actividad.sector then
            fonoGuardarPosicionSegura(player)
        end

        if actividad ~= nil
        and indice == #fonoActividadesAventura
        and sectorActual == fonoMapaAventura.sectorPuente
        and fonoFlujoSesion.fase == "educativa" then
            fonoRegresarAPosicionSegura(player)
            fonoAvisarPasoBloqueado(player, "META BLOQUEADA",
                "Meta bloqueada: completa la actividad de transportes.")
            fonoFlujoSesion.sectorAnterior = sectorActual
            return
        end

        if fonoFlujoSesion.fase == "educativa"
        and actividad ~= nil
        and actividad.checkpoint ~= nil
        and sectorActual == actividad.checkpoint then
            fonoRegresarAPosicionSegura(player)
            fonoAvisarPasoBloqueado(player, "CHECKPOINT BLOQUEADO",
                "Checkpoint bloqueado: completa la actividad actual.")
            fonoFlujoSesion.sectorAnterior = sectorActual
            return
        end

        if fonoFlujoSesion.fase == "checkpoint_listo"
        and actividad ~= nil
        and sectorActual == actividad.checkpoint
        and fonoFlujoSesion.sectorAnterior ~= sectorActual then
            fonoFlujoSesion.checkpointActual = indice
            fonoFlujoSesion.fase = "buscando_seccion"
            fonoFlujoSesion.posicionSegura = nil

            CONS_Printf(player, "Checkpoint " .. tostring(indice)
                .. " de " .. tostring(fonoMapaAventura.checkpointsTotal) .. " superado.")

            if fonoSetHud ~= nil then
                fonoSetHud(player, "CHECKPOINT " .. tostring(indice)
                    .. "/" .. tostring(fonoMapaAventura.checkpointsTotal),
                    "SIGUIENTE ETAPA DESBLOQUEADA", TICRATE * 5)
            end
        elseif fonoFlujoSesion.fase == "buscando_seccion" then
            local siguiente = fonoActividadesAventura[indice + 1]

            if siguiente ~= nil and sectorActual == siguiente.sector then
                fonoIniciarActividadAventura(player, indice + 1)
            end
        elseif fonoFlujoSesion.fase == "meta_lista"
        and sectorActual == fonoMapaAventura.sectorMeta then
            CONS_Printf(player, "¡Meta alcanzada! Elige tu premio.")
            fonoFlujoSesion.fase = "eligiendo_premio"
        end

        fonoFlujoSesion.sectorAnterior = sectorActual
        return
    end

    -- En juego libre no interceptamos player.exiting. El motor puede cargar
    -- el acto siguiente normalmente; solo el temporizador ordena volver.
end)

-- === PREMIO DE LA AVENTURA ===
do
    local function eligiendo()
        return gamemap == fonoFlujoSesion.mapaEducativo
            and fonoFlujoSesion.fase == "eligiendo_premio"
    end

    addHook("PlayerCmd", function(player, cmd)
        if cmd == nil or not eligiendo() then return end

        cmd.forwardmove = 0
        cmd.sidemove = 0
        cmd.buttons = 0
    end)

    addHook("HUD", function(v, player)
        if player == nil or menuactive == true
        or not eligiendo() then
            return
        end

        local minutos = fonoFlujoSesion.duracionJuegoSegundos / 60

        v.fadeScreen(0xFF00, 16)
        v.drawString(160, 35, "AVENTURA COMPLETADA!",
            V_YELLOWMAP, "center")
        v.drawString(160, 54, "ELIGE TU PREMIO", 0, "thin-center")

        v.drawFill(45, 74, 230, 22, 31)
        v.drawString(160, 81,
            "1 - JUEGO LIBRE (" .. tostring(minutos) .. " MIN)",
            V_YELLOWMAP, "thin-center")

        v.drawFill(45, 102, 230, 22, 31)
        v.drawString(160, 109, "2 - CIRCUITO DE CARRERAS",
            V_YELLOWMAP, "thin-center")

        v.drawFill(45, 130, 230, 22, 31)
        v.drawString(160, 137, "3 - VOLVER A LA ISLA",
            0, "thin-center")
    end, "game")

    addHook("KeyDown", function(evento)
        if evento == nil or evento.repeated == true
        or menuactive == true or consoleplayer == nil
        or not eligiendo() then
            return
        end

        local tecla = string.upper(tostring(evento.name or ""))
        local opcion = fonoTeclasProduccion[tecla]

        if opcion == "1" then
            fonoIrAlJuegoLibre(consoleplayer)
        elseif opcion == "2" then
            -- Mismo aviso de transicion que usa el juego libre.
            -- Al cargar MAPA2 se conservan los resultados.
            fonoFlujoSesion.fase = "cambiando_juego"
            fonoMostrarResumenAventura(consoleplayer)
            COM_BufInsertText(consoleplayer, "map MAPA2")
        elseif opcion == "3" then
            fonoRegresarAlMapaEducativo(consoleplayer,
                "Aventura completada. ¡Muy bien!")
        else
            return
        end

        return true
    end)
end
-- === FIN PREMIO DE LA AVENTURA ===

-- HUD compacto de aventura y juego libre.
addHook("HUD", function(v, player)
    if player == nil or fonoFlujoSesion.activo ~= true
    or gamemap ~= fonoFlujoSesion.mapaEducativo then
        return
    end

    local actividad = fonoActividadesAventura[fonoFlujoSesion.indiceActividad]
    if actividad == nil then return end

    local flags = V_SNAPTOBOTTOM|V_SNAPTORIGHT
    local etapa = "ETAPA " .. tostring(fonoFlujoSesion.indiceActividad)
        .. "/" .. tostring(#fonoActividadesAventura)
        .. " | " .. actividad.nombreCorto

    v.drawString(312, 178, etapa, flags, "small-right")

    local estado = ""
    if fonoFlujoSesion.fase == "checkpoint_listo" then
        estado = "AVANZA AL CHECKPOINT"
    elseif fonoFlujoSesion.fase == "buscando_seccion" then
        estado = "SIGUE A LA PROXIMA SALA"
    elseif fonoFlujoSesion.fase == "meta_lista" then
        estado = "META ABIERTA: SUBE AL CERRO"
    end

    if estado ~= "" then
        v.drawString(312, 188, estado, flags, "small-right")
    end
end, "game")

addHook("HUD", function(v, player)
    if fonoMapaAparte() then return end
    if player == nil or fonoFlujoSesion.fase ~= "juego" then return end

    local total = (fonoFlujoSesion.tiempoJuegoRestante + TICRATE - 1) / TICRATE
    local reloj = string.format("%02d:%02d", total / 60, total % 60)
    local flags = V_SNAPTOTOP|V_SNAPTORIGHT

    v.drawString(312, 8, "JUEGO LIBRE " .. reloj, flags, "thin-right")

    if fonoFlujoSesion.tiempoJuegoRestante <= TICRATE * 30 then
        v.drawString(312, 20, "QUEDAN 30 SEGUNDOS O MENOS", flags, "small-right")
    end
end, "game")

COM_AddCommand("fonoaventura", function(player, codigo, edad)
    if codigo == nil or codigo == "" then
        codigo = "Demo_001"
    end

    if edad == nil or edad == "" then
        edad = "no_registrada"
    end

    if fonoFlujoSesion.fase == "juego"
    or fonoFlujoSesion.fase == "cambiando_juego"
    or fonoFlujoSesion.fase == "regresando"
    or fonoFlujoSesion.fase == "reiniciando_educativa" then
        CONS_Printf(player, "Ya hay una aventura en transicion o juego libre.")
        return
    end

    if gamemap ~= fonoFlujoSesion.mapaEducativo then
        CONS_Printf(player, "La aventura por checkpoints debe iniciarse en MAPA0.")
        CONS_Printf(player, "Usa: map MAPA0")
        return
    end

    if player == nil or player.mo == nil or player.mo.valid == false then
        return
    end

    fonoDatosParticipante.codigo = tostring(codigo)
    fonoDatosParticipante.edad = tostring(edad)
    fonoIniciarCicloEducativo(player, false)
end)

addHook("KeyDown", function(evento)
    if evento == nil or evento.repeated == true
    or menuactive == true or not fonoBienvenidaVisible() then
        return
    end

    local nombreTecla = string.upper(tostring(evento.name or ""))
    if consoleplayer == nil then return end

    if detectives.menuSilabas == true then

        if nombreTecla == "0"
        or nombreTecla == "KEYPAD0"
        or nombreTecla == "NUMPAD0" then

            detectives.menuSilabas = false
            return true
        end

        local opciones = {
            ["1"] = "MA",
            ["2"] = "PA",
            ["3"] = "BA",
            ["4"] = "ME"
        }

        local opcion = fonoTeclasProduccion[nombreTecla]

        if opcion == "5" then
            detectives.recorrido = {indice = 1, reportes = {}}
            detectives.silabaElegida = detectives.ordenRecorrido[1]
        elseif opcion ~= nil and opciones[opcion] ~= nil then
            detectives.recorrido = nil
            detectives.silabaElegida = opciones[opcion]
        else
            return
        end
        detectives.menuSilabas = false

        fonoBienvenidaIniciada = true
        COM_BufInsertText(consoleplayer, "map MAPA1")

        return true
    end

    if nombreTecla == "2"
    or nombreTecla == "KEYPAD2"
    or nombreTecla == "NUMPAD2" then

        detectives.menuSilabas = true
        return true
    end

    -- Modalidades con mapa propio.
    local mapas = {["3"] = "MAPA2", ["4"] = "MAPA3", ["5"] = "MAPA4"}
    local mapa = mapas[fonoTeclasProduccion[nombreTecla]]

    if mapa ~= nil then
        fonoBienvenidaIniciada = true
        COM_BufInsertText(consoleplayer, "map " .. mapa)
        return true
    end

    if nombreTecla ~= "ENTER"
    and nombreTecla ~= "KEY_ENTER"
    and nombreTecla ~= "1"
    and nombreTecla ~= "KEYPAD1"
    and nombreTecla ~= "NUMPAD1" then
        return
    end

    fonoBienvenidaIniciada = true

    COM_BufInsertText(
        consoleplayer,
        "fonoaventura Demo_001 no_registrada"
    )

    return true
end)

COM_AddCommand("fonotiempo", function(player, minutos)
    local valor = tonumber(minutos)

    if valor == nil then
        CONS_Printf(player, "Uso: fonotiempo <minutos>")
        CONS_Printf(player, "Rango permitido: 1 a 10. Valor actual: "
            .. tostring(fonoFlujoSesion.duracionJuegoSegundos / 60) .. " minutos.")
        return
    end

    if valor < 1 or valor > 10 then
        CONS_Printf(player, "El tiempo debe estar entre 1 y 10 minutos.")
        return
    end

    fonoFlujoSesion.duracionJuegoSegundos = valor * 60
    CONS_Printf(player, "Juego libre configurado en " .. tostring(valor) .. " minutos.")
end)

COM_AddCommand("fonojuegotest", function(player, segundos)
    if fonoMapaAparte() then
        CONS_Printf(player, "Vuelve a MAPA0 antes de probar el juego libre.")
        return
    end
    local valor = tonumber(segundos) or 30

    if valor < 10 then
        valor = 10
    elseif valor > 600 then
        valor = 600
    end

    fonoFlujoSesion.duracionJuegoSegundos = valor
    fonoFlujoSesion.activo = true
    fonoIrAlJuegoLibre(player)
end)

COM_AddCommand("fonofinjuego", function(player)
    if fonoFlujoSesion.fase ~= "juego" then
        CONS_Printf(player, "No hay juego libre activo.")
        return
    end

    fonoRegresarAlMapaEducativo(player,
        "Juego libre finalizado por la persona adulta.")
end)

COM_AddCommand("fonoresumen", function(player)
    fonoMostrarResumenAventura(player)
end)

COM_AddCommand("fonoetapa", function(player)
    if fonoFlujoSesion.activo ~= true then
        CONS_Printf(player, "No hay una aventura por etapas activa.")
        return
    end

    local actividad = fonoActividadesAventura[fonoFlujoSesion.indiceActividad]

    CONS_Printf(player, "========== PROGRESO POR ETAPAS ==========")
    CONS_Printf(player, "Fase: " .. tostring(fonoFlujoSesion.fase))
    CONS_Printf(player, "Etapa: " .. tostring(fonoFlujoSesion.indiceActividad)
        .. " de " .. tostring(#fonoActividadesAventura))

    if actividad ~= nil then
        CONS_Printf(player, "Actividad: " .. tostring(actividad.nombre))
    end

    CONS_Printf(player, "Checkpoints: " .. tostring(fonoFlujoSesion.checkpointActual)
        .. " de " .. tostring(fonoMapaAventura.checkpointsTotal))
    CONS_Printf(player, "=========================================")
end)

COM_AddCommand("fonoaventuraayuda", function(player)
    CONS_Printf(player, "========== AVENTURA FONOKIDS ==========")
    CONS_Printf(player, "1) devmode 1")
    CONS_Printf(player, "2) map MAPA0")
    CONS_Printf(player, "3) fonotiempo 5")
    CONS_Printf(player, "4) fonoaventura Demo_001 5a0m")
    CONS_Printf(player, "Los objetos aparecen al entrar a cada zona.")
    CONS_Printf(player, "Toca una opcion y registra 1-5 en cada par.")
    CONS_Printf(player, "Cruza el poste checkpoint para abrir la siguiente etapa.")
    CONS_Printf(player, "Completa todo para quitar el muro de la meta.")
    CONS_Printf(player, "fonoetapa     -> muestra etapa y checkpoints")
    CONS_Printf(player, "fonotiempo 5  -> configura cinco minutos")
    CONS_Printf(player, "fonofinjuego  -> permite al adulto terminar antes")
    CONS_Printf(player, "fonoresumen   -> muestra el resumen de la aventura")
    CONS_Printf(player, "=======================================")
end)

-- ==========================================
-- MISION 1: DETECTIVES DE SONIDOS
-- ==========================================

detectives.rondas = {
    MA = {
        { palabra = "mano",  silaba = "MA",  x = -768, y = -768 },
        { palabra = "pato",  silaba = "PA",  x =  768, y = -768 },
        { palabra = "barco", silaba = "BAR", x = -768, y =  768 },
        { palabra = "mapa",  silaba = "MA",  x =  768, y =  768 }
    },

    PA = {
        { palabra = "mano", silaba = "MA", x = -768, y = -768 },
        { palabra = "pato", silaba = "PA", x =  768, y = -768 },
        { palabra = "pala", silaba = "PA", x = -768, y =  768 },
        { palabra = "ballena", silaba = "BA", x =  768, y =  768 }
    },

    BA = {
        { palabra = "pato",  silaba = "PA",  x = -768, y = -768 },
        { palabra = "barco", silaba = "BAR", x =  768, y = -768 },
        { palabra = "ballena", silaba = "BA", x = -768, y =  768 },
        { palabra = "mano",  silaba = "MA",  x =  768, y =  768 }
    },

    ME = {
        { palabra = "mapa", silaba = "MA", x = -768, y = -768 },
        { palabra = "mesa", silaba = "ME", x =  768, y = -768 },
        { palabra = "mano", silaba = "MA", x = -768, y =  768 },
        { palabra = "pala", silaba = "PA", x =  768, y =  768 }
    }
}

-- Distribucion aleatoria de pictogramas.
detectives.ultimasDistribuciones = {}

function detectives.esObjetivo(dato, objetivo)
    return string.sub(
        string.upper(dato.palabra), 1, #objetivo
    ) == objetivo
end

function detectives.crearRonda(objetivo)

    local base = detectives.rondas[objetivo]
    local orden = {}

    for i, dato in ipairs(base) do
        orden[i] = dato
    end

    -- Algoritmo Fisher-Yates.
    for i = #orden, 2, -1 do
        local j = P_RandomRange(1, i)
        orden[i], orden[j] = orden[j], orden[i]
    end

    local function firma()
        local resultado = ""

        for _, dato in ipairs(orden) do
            if detectives.esObjetivo(dato, objetivo) then
                resultado = resultado .. "C"
            else
                resultado = resultado .. "D"
            end
        end

        return resultado
    end

    -- Evitar repetir las posiciones correctas.
    if firma() == detectives.ultimasDistribuciones[objetivo] then

        local correctas = {}
        local distractores = {}

        for i, dato in ipairs(orden) do
            if detectives.esObjetivo(dato, objetivo) then
                table.insert(correctas, i)
            else
                table.insert(distractores, i)
            end
        end

        if #correctas > 0 and #distractores > 0 then
            local i = correctas[P_RandomRange(1, #correctas)]
            local j = distractores[P_RandomRange(1, #distractores)]

            orden[i], orden[j] = orden[j], orden[i]
        end
    end

    detectives.ultimasDistribuciones[objetivo] = firma()

    local ronda = {}

    for i, dato in ipairs(orden) do
        ronda[i] = {
            palabra = dato.palabra,
            silaba = dato.silaba,
            x = base[i].x,
            y = base[i].y
        }
    end

    return ronda
end

function detectives.tocar(objeto, player)

    if detectives.activo ~= true
    or sesion.completado == true
    or #sesion.producciones_pendientes > 0
    or objeto.fono_contacto == true then
        return true
    end

    local dato = detectives.objetos[objeto]

    if dato == nil then return true end

    objeto.fono_contacto = true
    sesion.intentos = sesion.intentos + 1

    if detectives.esObjetivo(dato, sesion.objetivo) then

        sesion.correctos = sesion.correctos + 1

        S_StartSoundAtVolume(nil, sfx_itemup, 140, player)

        fonoEncolarProduccion(dato.palabra)

        detectives.objetos[objeto] = nil
        P_RemoveMobj(objeto)

        fonoSetHud(player, "AHORA DI:",
            string.upper(dato.palabra), TICRATE * 60)

    else

        sesion.errores = sesion.errores + 1

        S_StartSoundAtVolume(nil, sfx_radio, 140, player)

        table.insert(sesion.errores_detalle, {
            palabra = dato.palabra,
            tipo = "distractor_fonologico"
        })

        fonoSetHud(player, "BUEN INTENTO!",
            "SIGUE BUSCANDO", TICRATE * 2)

    end

    return true

end

function detectives.abrirPuerta()

    if detectives.puertaAbierta == true then return end

    local puerta = detectives.puerta

    if puerta == nil or puerta.valid ~= true then
        return
    end

    local altura = puerta.ceilingheight + 8 * FRACUNIT
    local alturaFinal = 320 * FRACUNIT

    if altura >= alturaFinal then

        puerta.ceilingheight = alturaFinal
        detectives.puertaAbierta = true

    else

        puerta.ceilingheight = altura

    end

end

function detectives.revisarMeta(player)

    if detectives.puertaAbierta ~= true
    or sesion.completado ~= true
    or sesion.meta_alcanzada == true then
        return
    end

    local sector = fonoObtenerSectorJugador(player)

    if sector ~= 211 then return end

    sesion.meta_alcanzada = true
    sesion.confeti_inicio = leveltime
    detectives.ultimaSesion = sesion

    if detectives.recorrido ~= nil then
        local recorrido = detectives.recorrido
        recorrido.reportes[recorrido.indice] = sesion
        detectives.ultimasRondas = recorrido.reportes

        CONS_Printf(player, "Ronda completada: "
            .. tostring(recorrido.indice) .. "/"
            .. tostring(#detectives.ordenRecorrido))
    end

    CONS_Printf(player, "====================================")
    CONS_Printf(player, "FELICITACIONES, DETECTIVE!")
    CONS_Printf(player, "MISION COMPLETADA")
    CONS_Printf(player, "====================================")

    mostrarReporteDescriptivo(player)

end

addHook("ThinkFrame", function()

    if gamemap ~= detectives.mapa
    or fonoFlujoSesion.fase == "cambiando_juego"
    or fonoFlujoSesion.fase == "juego"
    or fonoFlujoSesion.fase == "regresando" then return end

    local player = consoleplayer

    if player == nil or player.mo == nil
    or player.mo.valid ~= true then
        return
    end

    if detectives.activo == true then

        if sesion.completado == true
        and #sesion.producciones_pendientes == 0 then

            detectives.abrirPuerta()
            detectives.revisarMeta(player)

        end

        for objeto, _ in pairs(detectives.objetos) do
            if objeto.valid and objeto.fono_contacto == true then

                if player.mo.x - objeto.x > 80 * FRACUNIT
                or objeto.x - player.mo.x > 80 * FRACUNIT
                or player.mo.y - objeto.y > 80 * FRACUNIT
                or objeto.y - player.mo.y > 80 * FRACUNIT then

                    objeto.fono_contacto = false

                end
            end
        end

        return

    end

    detectives.activo = true

    detectives.puerta = nil
    detectives.puertaAbierta = false

    for sector in sectors.iterate do

        if sector.tag == 210 then

            detectives.puerta = sector

            if sector.ceilingheight > sector.floorheight then

                P_SetOrigin(player.mo, 0, -768 * FRACUNIT, 0)

                player.mo.momx = 0
                player.mo.momy = 0
                player.mo.momz = 0

                sector.ceilingheight = sector.floorheight

            end

            break

        end

    end

    if detectives.puerta == nil then
        CONS_Printf(player, "ERROR: No se encontro la puerta 210.")
    end

    local objetivo = detectives.silabaElegida or "MA"

    if detectives.rondas[objetivo] == nil then
        objetivo = "MA"
    end

    detectives.silabaElegida = objetivo

    fonoConfigurarBancoPorSilaba(objetivo)
    iniciarSesion()

    sesion.actividad = "detectives_silaba_inicial"
    sesion.objetivo = objetivo
    sesion.total_esperado = 0

    for _, dato in ipairs(detectives.rondas[objetivo]) do
        if detectives.esObjetivo(dato, objetivo) then
            sesion.total_esperado = sesion.total_esperado + 1
        end
    end
    sesion.meta_alcanzada = false

    player.fono_hud_timer = 0

    local ronda = detectives.crearRonda(objetivo)

    for _, dato in ipairs(ronda) do

        local objeto = P_SpawnMobj(
            dato.x * FRACUNIT,
            dato.y * FRACUNIT,
            36 * FRACUNIT,
            MT_FONO_OBJETO
        )

        if objeto ~= nil and objeto.valid then

            objeto.fono_palabra = dato.palabra
            objeto.fono_detectives = true
            objeto.fono_contacto = false

            objetosFono[objeto] = dato.palabra
            detectives.objetos[objeto] = dato

            fonoAplicarSpritePalabra(objeto, dato.palabra)

        end
    end

end)

-- =========================================
-- Decoracion: trofeo de Detectives de Sonidos
-- =========================================

freeslot(
    "SPR_FTRP",
    "S_FONO_TROFEO",
    "MT_FONO_TROFEO"
)

states[S_FONO_TROFEO] = {
    sprite = SPR_FTRP,
    frame = A|FF_FULLBRIGHT,
    tics = -1,
    nextstate = S_FONO_TROFEO
}

mobjinfo[MT_FONO_TROFEO] = {
    spawnstate = S_FONO_TROFEO,
    radius = 32*FRACUNIT,
    height = 96*FRACUNIT,
    flags = MF_NOGRAVITY
}

addHook("MapLoad", function()

    if gamemap ~= 101 then return end

    for sector in sectors.iterate do

        if sector.tag == 213 then

            local trofeo = P_SpawnMobj(
                0,
                2080*FRACUNIT,
                sector.floorheight,
                MT_FONO_TROFEO
            )

            if trofeo ~= nil and trofeo.valid then
                trofeo.renderflags = RF_ABSOLUTEOFFSETS
                trofeo.spritexoffset = 48*FRACUNIT
                trofeo.spriteyoffset = 96*FRACUNIT
                trofeo.scale = FRACUNIT
                trofeo.tics = -1

                print("Trofeo de celebracion creado.")
            end

            break

        end

    end

end)

-- =========================================
-- Decoracion: estandartes de celebracion
-- =========================================

freeslot(
    "SPR_FBNR",
    "S_FONO_ESTANTARTE",
    "MT_FONO_ESTANTARTE"
)

states[S_FONO_ESTANTARTE] = {
    sprite = SPR_FBNR,
    frame = A|FF_FULLBRIGHT,
    tics = -1,
    nextstate = S_FONO_ESTANTARTE
}

mobjinfo[MT_FONO_ESTANTARTE] = {
    spawnstate = S_FONO_ESTANTARTE,
    radius = 16*FRACUNIT,
    height = 128*FRACUNIT,
    flags = MF_NOGRAVITY
}

-- =========================================
-- HUD_CONFETI_DETECTIVES
-- =========================================

addHook("HUD", function(v, player)

    if gamemap ~= 101 then return end
    if player == nil then return end

    if sesion.meta_alcanzada ~= true
    or sesion.confeti_inicio == nil then
        return
    end

    local t = leveltime - sesion.confeti_inicio

    if t < 0 or t >= TICRATE * 5 then
        return
    end

    local colores = {35, 72, 112, 140, 168, 208}

    for i = 1, 48 do

        local velocidad = 1 + (i % 3)
        local x = 6 + ((i * 17 + t * velocidad) % 59)
        local y = ((i * 19 + t * velocidad) % 225) - 12

        if i % 2 == 0 then
            x = 314 - x
        end

        local color = colores[1 + (i % #colores)]
        local ancho = 2 + (i % 4)
        local alto = 2 + ((i + t) % 4)

        if y >= 44 and y <= 174 then
            v.drawFill(x, y, ancho, alto, color)
        end

    end

end, "game")

-- =========================================
-- FANFARRIA_DETECTIVES
-- =========================================

freeslot("sfx_fnvict")

addHook("ThinkFrame", function()

    if gamemap ~= detectives.mapa then return end

    if sesion.meta_alcanzada ~= true
    or sesion.confeti_inicio == nil
    or sesion.fanfarria_reproducida == true then
        return
    end

    local player = consoleplayer

    if player == nil then return end

    sesion.fanfarria_reproducida = true

    S_StartSoundAtVolume(nil, sfx_fnvict, 160, player)

end)

-- =========================================
-- DECORACION_PARQUE_DETECTIVES
-- =========================================

freeslot(
    "SPR_FPLM", "S_FONO_PALMERA", "MT_FONO_PALMERA",
    "SPR_FFLR", "S_FONO_JARDINERA", "MT_FONO_JARDINERA"
)

states[S_FONO_PALMERA] = {
    sprite = SPR_FPLM,
    frame = A,
    tics = -1,
    nextstate = S_FONO_PALMERA
}

states[S_FONO_JARDINERA] = {
    sprite = SPR_FFLR,
    frame = A,
    tics = -1,
    nextstate = S_FONO_JARDINERA
}

mobjinfo[MT_FONO_PALMERA] = {
    spawnstate = S_FONO_PALMERA,
    radius = 16*FRACUNIT,
    height = 192*FRACUNIT,
    flags = MF_NOGRAVITY
}

mobjinfo[MT_FONO_JARDINERA] = {
    spawnstate = S_FONO_JARDINERA,
    radius = 16*FRACUNIT,
    height = 48*FRACUNIT,
    flags = MF_NOGRAVITY
}

addHook("MapLoad", function()
    if gamemap ~= 101 then return end

    -- Tipo, x, y. Cada adorno se repite en los cuatro lados: asi los
    -- cuatro dibujos se ven igual de llamativos y ninguno da pistas.
    for _, dato in ipairs({
        {MT_BSZCLUSTER_CYAN, 330, 330}, {MT_BERRYBUSH, 100, 340},
        {MT_BSZCLUSTER_CYAN, 330, 170},
        {MT_GFZTREE, 1080, 1080}, {MT_GFZBERRYTREE, 1080, 480},
        {MT_GFZCHERRYTREE, 480, 1080}, {MT_BLUEBERRYBUSH, 1080, 300},
        {MT_BSZTULIP_YELLOW, 460, 460}, {MT_BSZTULIP_RED, 460, 620},
        {MT_BSZTULIP_RED, 620, 460}, {MT_BSZTULIP_PURPLE, 460, 780},
        {MT_BSZTULIP_PURPLE, 780, 460}
    }) do
        for lado = 0, 3 do
            local objeto = P_SpawnMobj(
                dato[2]*(lado < 2 and 1 or -1)*FRACUNIT,
                dato[3]*(lado % 2 == 0 and 1 or -1)*FRACUNIT, 0, dato[1])

            objeto.flags = objeto.flags & ~MF_SOLID
        end
    end

    -- La plaza final, a ambos lados del escenario.
    for _, dato in ipairs({
        {MT_GFZCHERRYTREE, 320, 1660}, {MT_BERRYBUSH, 330, 1860},
        {MT_BSZTALLFLOWER_YELLOW, 240, 2080}
    }) do
        for lado = -1, 1, 2 do
            local objeto = P_SpawnMobj(dato[2]*lado*FRACUNIT,
                dato[3]*FRACUNIT, ONFLOORZ, dato[1])

            objeto.flags = objeto.flags & ~MF_SOLID
        end
    end
end)

-- =========================================
-- CARTEL_ENTRADA_DETECTIVES
-- =========================================

freeslot(
    "SPR_FSGN",
    "S_FONO_CARTEL",
    "MT_FONO_CARTEL"
)

states[S_FONO_CARTEL] = {
    sprite = SPR_FSGN,
    frame = A|FF_FULLBRIGHT,
    tics = -1,
    nextstate = S_FONO_CARTEL
}

mobjinfo[MT_FONO_CARTEL] = {
    spawnstate = S_FONO_CARTEL,
    radius = 16*FRACUNIT,
    height = 92*FRACUNIT,
    flags = MF_NOGRAVITY
}

addHook("MapLoad", function()

    if gamemap ~= 101 then return end

    for sector in sectors.iterate do

        if sector.tag == 200 then

            local cartel = P_SpawnMobj(
                -230*FRACUNIT,
                -540*FRACUNIT,
                sector.floorheight,
                MT_FONO_CARTEL
            )

            if cartel ~= nil and cartel.valid then

                cartel.renderflags = RF_ABSOLUTEOFFSETS
                cartel.spritexoffset = 78*FRACUNIT
                cartel.spriteyoffset = 92*FRACUNIT
                cartel.scale = FRACUNIT
                cartel.tics = -1

            end

            break

        end

    end

end)


-- =========================================
-- MENU_FINAL_DETECTIVES
-- =========================================

function detectives.premioDisponible()
    local recorrido = detectives.recorrido

    return recorrido == nil
        or (recorrido.indice == #detectives.ordenRecorrido
        and #recorrido.reportes == #detectives.ordenRecorrido)
end

-- El recorrido completo da todo el juego libre; una silaba suelta, un quinto
-- (con los 5 minutos normales: 1 minuto por silaba).
function detectives.segundosPremio()
    local total = fonoFlujoSesion.duracionJuegoSegundos
    if detectives.recorrido ~= nil then return total end
    return max(1, total / 5)
end

function detectives.menuFinalVisible()

    if gamemap ~= detectives.mapa then
        return false
    end

    if detectives.activo ~= true
    or sesion.meta_alcanzada ~= true
    or sesion.confeti_inicio == nil then
        return false
    end

    return leveltime - sesion.confeti_inicio >= TICRATE * 5

end

-- Bloquear los controles de movimiento mientras
-- el jugador selecciona una opcion del menu.

addHook("PlayerCmd", function(player, cmd)

    if not detectives.menuFinalVisible() then return end
    if cmd == nil then return end

    cmd.forwardmove = 0
    cmd.sidemove = 0
    cmd.buttons = 0

end)

-- Interfaz visual del menu.

addHook("HUD", function(v, player)

    if player == nil then return end
    if menuactive == true then return end
    if not detectives.menuFinalVisible() then return end

    v.fadeScreen(0xFF00, 12)

    local titulo = "MISION COMPLETADA!"
    local subtitulo = "Excelente trabajo, detective!"
    local opcionUno = "1 - REPETIR MISION"

    if detectives.recorrido ~= nil then
        local indice = detectives.recorrido.indice

        subtitulo = "RONDA " .. tostring(indice) .. "/"
            .. tostring(#detectives.ordenRecorrido)
            .. " - " .. detectives.ordenRecorrido[indice]

        if indice < #detectives.ordenRecorrido then
            titulo = "RONDA COMPLETADA!"
            opcionUno = "1 - SIGUIENTE: " .. detectives.ordenRecorrido[indice + 1]
        else
            titulo = "RECORRIDO COMPLETADO!"
            opcionUno = "1 - REPETIR RECORRIDO"
        end
    end

    v.drawString(
        160, 35,
        titulo,
        V_YELLOWMAP,
        "center"
    )

    v.drawString(
        160, 54,
        subtitulo,
        0,
        "thin-center"
    )

    v.drawFill(45, 71, 230, 22, 31)

    v.drawString(
        160, 78,
        opcionUno,
        V_YELLOWMAP,
        "thin-center"
    )

    v.drawFill(45, 99, 230, 22, 31)

    v.drawString(
        160, 106,
        "2 - VOLVER A LA ISLA",
        0,
        "thin-center"
    )

    if detectives.premioDisponible() then

        local segundos = detectives.segundosPremio()
        local duracion = tostring(segundos) .. " S"

        if segundos % 60 == 0 then
            duracion = tostring(segundos / 60) .. " MIN"
        end

        v.drawFill(45, 127, 230, 22, 31)

        v.drawString(160, 134,
            "3 - JUEGO LIBRE (" .. duracion .. ")",
            V_YELLOWMAP, "thin-center")

        v.drawFill(45, 155, 230, 22, 31)

        v.drawString(160, 162,
            "4 - CIRCUITO DE CARRERAS",
            V_YELLOWMAP, "thin-center")
    end

    v.drawString(
        160, 186,
        "J - REPORTE JSON EN CONSOLA",
        0,
        "small-center"
    )

end, "game")

-- Gestionar seleccion.

addHook("KeyDown", function(evento)

    if evento == nil or evento.repeated == true then return end
    if menuactive == true then return end
    if not detectives.menuFinalVisible() then return end

    local player = consoleplayer

    if player == nil then return end

    local tecla = string.upper(tostring(evento.name or ""))

    if tecla == "J" then
        if detectives.recorrido ~= nil then
            detectives.mostrarRecorridoJSON(player, detectives.recorrido.reportes)
        else
            fonoMostrarJSON(player, detectives.ultimaSesion)
        end
        return true
    end

    local opcion = fonoTeclasProduccion[tecla]

    if opcion == nil or opcion == "5" then return end

    if (opcion == "3" or opcion == "4")
    and not detectives.premioDisponible() then
        return true
    end

    if sesion.menu_accion_tic ~= nil then return true end
    sesion.menu_accion_tic = leveltime

    if opcion == "3" then
        fonoFlujoSesion.origenPremio = "detectives"
        fonoFlujoSesion.segundosPremio = detectives.segundosPremio()
        fonoFlujoSesion.activo = true

        fonoIrAlJuegoLibre(player)
        return true
    end

    if opcion == "4" then
        COM_BufInsertText(player, "map MAPA2")
        return true
    end

    if opcion == "1" then
        if detectives.recorrido ~= nil then
            local recorrido = detectives.recorrido

            if recorrido.indice < #detectives.ordenRecorrido then
                recorrido.indice = recorrido.indice + 1
            else
                detectives.recorrido = {indice = 1, reportes = {}}
            end

            detectives.silabaElegida =
                detectives.ordenRecorrido[detectives.recorrido.indice]
        end

        COM_BufInsertText(player, "map MAPA1")
    else
        detectives.recorrido = nil
        COM_BufInsertText(player, "map " .. fonoIsla.regreso())
    end

    return true

end)

-- Recuperar el ultimo reporte completado.

COM_AddCommand("fonoultimojson", function(player)

    if detectives.ultimaSesion == nil then

        CONS_Printf(player, "Todavia no hay una mision completada.")
        return

    end

    fonoMostrarJSON(player, detectives.ultimaSesion)

end)

-- === MAPA2: SALIDA Y CHECKPOINTS (ENTREGA 2) ===
do
    local MAPA = 102

    local pasos = {
        {tag = 300, desde = 305, nombre = "SALIDA"},
        {tag = 301, desde = 308, nombre = "CP1"},
        {tag = 302, desde = 311, nombre = "CP2"},
        {tag = 303, desde = 314, nombre = "CP3"},
        {tag = 300, desde = 305, nombre = "META"}
    }
    local VUELTAS = 3
    local CELEBRACION = 5 * TICRATE

    -- Vive fuera de nuevo(): se conserva al repetir la carrera
    -- y se borra al cerrar el juego.
    local record = nil

    local function nuevo()
        return {
            fase = "inactiva",
            paso = 1,
            vuelta = 1,
            inicio = nil,        -- leveltime al cruzar la salida
            inicioVuelta = nil,  -- leveltime al empezar esta vuelta
            fin = nil,           -- leveltime al terminar la carrera
            mejorVuelta = nil,   -- en tics
            anterior = nil,
            numero = 3,
            ultimoNumero = nil,
            finCuenta = 0,
            yaHasta = 0,
            avisoHasta = 0,
            aviso = ""
        }
    end

    local carrera = nuevo()

    local function valido(p)
        return p ~= nil and p.valid == true
            and p.playerstate == PST_LIVE
            and p.mo ~= nil and p.mo.valid == true
    end

    local function sector(p)
        local tag = fonoObtenerSectorJugador(p)

        if tag == nil or tag < 300 or tag > 340 then
            return nil
        end

        return tag
    end

    local function bloqueado()
        return carrera.fase == "inactiva"
            or carrera.fase == "cuenta_atras"
    end

    local function cps()
        if carrera.paso <= 2 then return 0 end
        if carrera.paso >= 5 then return 3 end

        return carrera.paso - 2
    end

    local function siguiente()
        if carrera.fase == "validada" then
            return "COMPLETADO"
        end

        return pasos[carrera.paso].nombre
    end

    -- SRB2 cuenta 35 tics por segundo.
    local function formatoTiempo(tics)
        return string.format("%d:%02d.%02d",
            G_TicsToMinutes(tics, true),
            G_TicsToSeconds(tics),
            G_TicsToCentiseconds(tics))
    end

    local function tiempoTotal()
        if carrera.inicio == nil then return 0 end

        return (carrera.fin or leveltime) - carrera.inicio
    end

    -- Primero cinco segundos de celebracion; despues, el menu.
    local function menuVisible()
        return gamemap == MAPA
            and carrera.fase == "validada"
            and leveltime - carrera.fin >= CELEBRACION
    end

    local function dibujarResultado(v, y)
        local textoRecord = "NUEVO RECORD!"

        if carrera.esRecord ~= true then
            textoRecord = "RECORD: " .. formatoTiempo(record)
        end

        v.drawString(160, y, "CARRERA COMPLETADA!",
            V_YELLOWMAP, "center")
        v.drawString(160, y + 18,
            "TIEMPO TOTAL: " .. formatoTiempo(tiempoTotal()),
            0, "thin-center")
        v.drawString(160, y + 30,
            "MEJOR VUELTA: " .. formatoTiempo(carrera.mejorVuelta),
            0, "thin-center")
        v.drawString(160, y + 42, textoRecord,
            V_YELLOWMAP, "thin-center")
    end

    -- Confeti solo a los costados, para no tapar la pista.
    local function dibujarConfeti(v)
        local t = leveltime - carrera.fin
        local colores = {35, 72, 112, 140, 168, 208}

        for i = 1, 40 do
            local x = 6 + ((i * 17 + t * (1 + i % 3)) % 59)
            local y = 60 + ((i * 19 + t * (1 + i % 3)) % 115)

            if i % 2 == 0 then x = 314 - x end

            v.drawFill(x, y, 2 + i % 4, 2 + (i + t) % 4,
                colores[1 + i % #colores])
        end
    end

    local function dibujarMenu(v)
        v.fadeScreen(0xFF00, 12)
        dibujarResultado(v, 30)

        v.drawFill(45, 95, 230, 22, 31)
        v.drawString(160, 102, "1 - CORRER DE NUEVO",
            V_YELLOWMAP, "thin-center")

        v.drawFill(45, 123, 230, 22, 31)
        v.drawString(160, 130, "2 - VOLVER A LA ISLA",
            0, "thin-center")
    end

    -- Mide la vuelta que termina y deja andando la siguiente.
    local function cerrarVuelta()
        local tics = leveltime - carrera.inicioVuelta

        carrera.inicioVuelta = leveltime

        if carrera.mejorVuelta == nil
        or tics < carrera.mejorVuelta then
            carrera.mejorVuelta = tics
        end

        return tics
    end

    addHook("MapLoad", function()
        carrera = nuevo()

        -- El reloj del motor incluye la cuenta regresiva: lo ocultamos
        -- en MAPA2 y lo devolvemos en los demas mapas.
        if gamemap == MAPA then
            hud.disable("time")
        else
            hud.enable("time")
        end
    end)

    addHook("PlayerSpawn", function(p)
        if gamemap == MAPA and p == consoleplayer then
            carrera = nuevo()
        end
    end)

    addHook("GameQuit", function()
        carrera = nuevo()
    end)

    -- Bloqueo de controles durante la cuenta regresiva.
    addHook("PlayerCmd", function(p, cmd)
        if gamemap ~= MAPA
        or not valido(p)
        or cmd == nil then
            return
        end

        if not bloqueado() and not menuVisible() then return end

        cmd.forwardmove = 0
        cmd.sidemove = 0
        cmd.buttons = 0
    end)

    addHook("ThinkFrame", function()
        if gamemap ~= MAPA then return end

        local p = consoleplayer

        if not valido(p) then return end

        if carrera.fase == "inactiva" then
            carrera.fase = "cuenta_atras"
            carrera.finCuenta = leveltime + 3 * TICRATE
        end

        -- Cuenta regresiva de tres segundos.
        if carrera.fase == "cuenta_atras" then

            local faltan = carrera.finCuenta - leveltime

            if faltan > 0 then
                p.mo.momx = 0
                p.mo.momy = 0
                p.mo.momz = 0

                local numero = 1

                if faltan > 2 * TICRATE then
                    numero = 3
                elseif faltan > TICRATE then
                    numero = 2
                end

                carrera.numero = numero

                if carrera.ultimoNumero ~= numero then
                    carrera.ultimoNumero = numero
                    S_StartSoundAtVolume(nil, sfx_radio, 140, p)
                end

                return
            end

            carrera.fase = "esperando_salida"
            carrera.anterior = sector(p)
            carrera.yaHasta = leveltime + TICRATE

            S_StartSoundAtVolume(nil, sfx_itemup, 140, p)

            CONS_Printf(p, "YA! Cruza la salida hacia el este.")

            return
        end

        if carrera.fase == "validada" then return end

        -- Detectar un cambio real de sector.
        local actual = sector(p)
        local anterior = carrera.anterior

        carrera.anterior = actual

        if actual == nil or actual == anterior then
            return
        end

        local esperado = pasos[carrera.paso]

        -- Validar destino y sentido del cruce.
        if actual == esperado.tag
        and anterior == esperado.desde then

            local nombre = esperado.nombre

            carrera.paso = carrera.paso + 1
            carrera.aviso = ""
            carrera.avisoHasta = 0

            S_StartSoundAtVolume(nil, sfx_itemup, 140, p)

            if carrera.paso == 2 then

                carrera.fase = "carrera"
                carrera.inicio = leveltime
                carrera.inicioVuelta = leveltime
                CONS_Printf(p, "Salida validada. Busca CP1.")

            elseif carrera.paso > #pasos
            and carrera.vuelta < VUELTAS then

                local tics = cerrarVuelta()

                -- La meta cierra una vuelta y abre la siguiente:
                -- volvemos al paso 2, que espera CP1.
                carrera.vuelta = carrera.vuelta + 1
                carrera.paso = 2

                if carrera.vuelta == VUELTAS then
                    carrera.aviso = "ULTIMA VUELTA!"
                else
                    carrera.aviso = "VUELTA "
                        .. tostring(carrera.vuelta) .. "!"
                end

                carrera.avisoHasta = leveltime + 2 * TICRATE

                CONS_Printf(p, "Vuelta en "
                    .. formatoTiempo(tics)
                    .. ". Empieza la vuelta "
                    .. tostring(carrera.vuelta)
                    .. "/" .. tostring(VUELTAS) .. ".")

            elseif carrera.paso > #pasos then

                cerrarVuelta()
                carrera.fin = leveltime
                carrera.fase = "validada"

                if record == nil or tiempoTotal() < record then
                    record = tiempoTotal()
                    carrera.esRecord = true
                end

                S_StartSoundAtVolume(nil, sfx_fnvict, 160, p)

                CONS_Printf(p, "Carrera completada en "
                    .. formatoTiempo(tiempoTotal())
                    .. ". Mejor vuelta: "
                    .. formatoTiempo(carrera.mejorVuelta) .. ".")

            else

                CONS_Printf(p,
                    nombre .. " validado. Siguiente: " .. siguiente())

            end

        elseif actual >= 300 and actual <= 303 then

            if actual == esperado.tag then
                carrera.aviso = "SENTIDO INCORRECTO"
            else
                carrera.aviso = "SIGUE EL ORDEN DE LOS CHECKPOINTS"
            end

            carrera.avisoHasta = leveltime + 2 * TICRATE

        end
    end)

    -- HUD independiente de las actividades educativas.
    addHook("HUD", function(v, p)

        if gamemap ~= MAPA
        or p == nil
        or menuactive == true then
            return
        end

        if bloqueado() then

            v.drawString(
                160, 72, "PREPARATE",
                V_YELLOWMAP, "center"
            )

            v.drawString(
                160, 94, tostring(carrera.numero),
                V_YELLOWMAP, "center"
            )

            return
        end

        if menuVisible() then
            dibujarMenu(v)
            return
        end

        local flags = V_SNAPTOTOP|V_SNAPTORIGHT

        v.drawString(
            312, 8,
            "VUELTA " .. tostring(carrera.vuelta)
                .. "/" .. tostring(VUELTAS),
            flags|V_YELLOWMAP, "thin-right"
        )

        v.drawString(
            312, 18,
            "CHECKPOINTS " .. tostring(cps()) .. "/3",
            flags, "thin-right"
        )

        v.drawString(
            312, 28,
            "SIGUIENTE: " .. siguiente(),
            flags, "small-right"
        )

        v.drawString(
            312, 36,
            "TIEMPO " .. formatoTiempo(tiempoTotal()),
            flags, "thin-right"
        )

        if carrera.mejorVuelta ~= nil then
            v.drawString(
                312, 46,
                "MEJOR " .. formatoTiempo(carrera.mejorVuelta),
                flags, "thin-right"
            )
        end

        if leveltime < carrera.yaHasta then

            v.drawString(
                160, 94, "YA!",
                V_YELLOWMAP, "center"
            )

        elseif carrera.fase == "validada" then

            dibujarConfeti(v)
            dibujarResultado(v, 72)

        elseif leveltime < carrera.avisoHasta then

            v.drawString(
                160, 72, carrera.aviso,
                V_YELLOWMAP, "thin-center"
            )

        end

    end, "game")

    -- Teclas del menu final.
    addHook("KeyDown", function(evento)

        if evento == nil or evento.repeated == true
        or menuactive == true
        or not menuVisible()
        or consoleplayer == nil then
            return
        end

        local tecla = string.upper(tostring(evento.name or ""))
        local opcion = fonoTeclasProduccion[tecla]

        if opcion ~= "1" and opcion ~= "2" then return end

        -- Una sola eleccion, aunque aprieten varias veces.
        if carrera.eligio == true then return true end
        carrera.eligio = true

        if opcion == "1" then
            COM_BufInsertText(consoleplayer, "map MAPA2")
        else
            COM_BufInsertText(consoleplayer, "map " .. fonoIsla.regreso())
        end

        return true
    end)

    -- Comando de diagnostico para desarrollo.
    COM_AddCommand("fonocarreraestado", function(p)

        if gamemap ~= MAPA or not valido(p) then
            CONS_Printf(p,
                "Entra a MAPA2 para consultar la carrera.")
            return
        end

        CONS_Printf(p,
            "FASE: " .. carrera.fase
            .. " | CP: " .. tostring(cps()) .. "/3"
            .. " | SIGUIENTE: " .. siguiente()
            .. " | SECTOR: " .. tostring(sector(p))
            .. " | VUELTA: " .. tostring(carrera.vuelta)
            .. "/" .. tostring(VUELTAS)
        )

    end)
end
-- === FIN MAPA2: ENTREGA 2 ===

-- === MAPA2: DECORACION DEL PARQUE ===
-- Las plantas y banderas van en el mapa: estan en MUNDOS, dentro de
-- Tools/generar_mapa_carreras.py. Aqui se vuelven inofensivas y se suma
-- el publico: animales que saltan de alegria al borde de la pista.
do
    local ANIMALES = {SPR_FL02, SPR_FL03, SPR_FL05, SPR_FL11, SPR_FL15,
        SPR_FL06, SPR_FL13}

    -- Fila de seis animales: x, y del primero y paso entre ellos.
    local tribunas = {
        {-2500, -3890, 104, 0}, {-2500, -3278, 104, 0},   -- la salida
        {-1604, -3890, 104, 0}, {-1604, -3278, 104, 0},   -- la meta
        {1934, 1532, 0, 104},                             -- CP1
        {-2500, 3890, 104, 0},                            -- CP2
        {-4338, -1156, 0, 104}                            -- CP3
    }
    local publico = {}

    addHook("MapLoad", function()
        publico = {}
        if gamemap ~= 102 then return end

        -- Ni arboles ni banderas frenan, empujan o danan al nino.
        for objeto in mobjs.iterate() do
            if objeto.player == nil then
                objeto.flags = objeto.flags
                    & ~(MF_SOLID|MF_PUSHABLE|MF_PAIN)
            end
        end

        for i, fila in ipairs(tribunas) do
            for j = 0, 5 do
                local animal = P_SpawnMobj(
                    (fila[1] + j*fila[3])*FRACUNIT,
                    (fila[2] + j*fila[4])*FRACUNIT, 0, MT_FONO_ANIMAL)

                animal.sprite = ANIMALES[(i*3 + j) % #ANIMALES + 1]
                animal.scale = 2*FRACUNIT
                table.insert(publico, animal)
            end
        end
    end)

    addHook("ThinkFrame", function()
        if gamemap ~= 102 then return end

        for i, animal in ipairs(publico) do
            -- Cada uno salta a su ritmo y mira hacia el nino.
            local salto = abs(sin((leveltime*9 + i*50)*ANG1))

            P_MoveOrigin(animal, animal.x, animal.y, 28*salto)
            animal.frame = salto > FRACUNIT/3 and 2 or A
            if consoleplayer ~= nil and consoleplayer.mo ~= nil then
                animal.angle = R_PointToAngle2(animal.x, animal.y,
                    consoleplayer.mo.x, consoleplayer.mo.y)
            end
        end
    end)
end
-- === FIN DECORACION MAPA2 ===

-- === MAPA2: ANILLOS ===
do
    -- {x, y, paso x, paso y}: filas de cinco al centro de la pista.
    local filas = {
        {-448, -3584, 96, 0},   -- 306, subida de la colina
        {2240, -896, 0, 96},    -- 315
        {1344, 3584, 96, 0},    -- 319
        {448, 2688, 0, 96},     -- 321
        {-1344, 2688, 0, 96},   -- 325
        {-3136, 1792, 0, 96},   -- 328
        {-4032, 0, 0, 96},      -- 314
        {-3136, -2688, 0, 96},  -- 333

        -- Ruta alternativa: mas larga, pero con mas anillos.
        {3136, -2688, 96, 0},   -- 334
        {4032, -1792, 0, 96},   -- 336
        {4032, 0, 0, 96},       -- 338
        {3136, 896, 96, 0},     -- 340
    }

    local REAPARECE = 10 * TICRATE
    local anillos = {}

    local function crear(anillo)
        local objeto = P_SpawnMobj(
            anillo.x*FRACUNIT, anillo.y*FRACUNIT, ONFLOORZ, MT_RING)

        if objeto ~= nil and objeto.valid then
            objeto.z = objeto.z + 16*FRACUNIT
        end

        anillo.objeto = objeto
        anillo.vuelve = nil
    end

    addHook("MapLoad", function()
        anillos = {}

        if gamemap ~= 102 then return end

        for _,fila in ipairs(filas) do
            for i = -2, 2 do
                local anillo = {
                    x = fila[1] + i*fila[3],
                    y = fila[2] + i*fila[4]
                }

                crear(anillo)
                table.insert(anillos, anillo)
            end
        end
    end)

    -- Cada anillo recogido vuelve a los diez segundos,
    -- asi tambien hay anillos en la segunda y tercera vuelta.
    addHook("ThinkFrame", function()
        if gamemap ~= 102 then return end

        for _,anillo in ipairs(anillos) do
            if anillo.objeto == nil or anillo.objeto.valid ~= true then
                if anillo.vuelve == nil then
                    anillo.vuelve = leveltime + REAPARECE
                elseif leveltime >= anillo.vuelve then
                    crear(anillo)
                end
            end
        end
    end)
end
-- === FIN ANILLOS MAPA2 ===

-- === GALERIA DE PICTOGRAMAS ===
-- fonogaleria muestra u oculta todos los dibujos para revisarlos.
do
    local visible = false
    local orden = {
        "pan", "tren", "sol", "flor", "bus", "mano", "mapa", "pato",
        "gato", "mesa", "perro", "queso", "sopa", "barco", "auto", "banco",
        "pala", "papa", "bala", "manzana", "pelota", "zapato", "tomate",
        "conejo", "caballo", "ballena", "mariposa", "elefante",
        "cocodrilo", "chocolate"
    }

    COM_AddCommand("fonogaleria", function()
        visible = not visible
    end)

    addHook("HUD", function(v)
        if visible ~= true then return end

        v.fadeScreen(0xFF00, 24)

        local columna, fila = 0, 0

        for _,palabra in ipairs(orden) do
            local dibujo = v.getSpritePatch(
                SPR_FONI, fonoSpriteFrames[palabra])

            if dibujo ~= nil then
                v.drawScaled(
                    (12 + columna*37)*FRACUNIT,
                    (20 + fila*40)*FRACUNIT,
                    FRACUNIT*3/8, dibujo)
            end

            columna = columna + 1

            if columna == 8 then
                columna, fila = 0, fila + 1
            end
        end
    end, "game")
end
-- === FIN GALERIA ===

-- === MAPA3: RIO DE LAS SILABAS ===
-- Aparece un dibujo, se salta una vez por silaba sobre el tambor
-- y se toca la campana para confirmar.
do
    freeslot("sfx_fndrum", "sfx_fnbell",
        "SPR_FCAM", "S_FONO_CAMPANA",
        "MT_FONO_CAMPANA", "MT_FONO_DIBUJO", "MT_FONO_BARRERA",
        "S_FONO_CHISPA", "MT_FONO_CHISPA")

    -- Chispa de los fuegos artificiales: sale volando, cae y se apaga.
    states[S_FONO_CHISPA] = {
        sprite = SPR_THOK,
        frame = A|FF_FULLBRIGHT,
        tics = 32,
        nextstate = S_NULL
    }

    mobjinfo[MT_FONO_CHISPA] = {
        spawnstate = S_FONO_CHISPA,
        radius = 4*FRACUNIT,
        height = 8*FRACUNIT,
        flags = MF_NOBLOCKMAP|MF_NOCLIP|MF_NOCLIPHEIGHT
    }

    states[S_FONO_CAMPANA] = {
        sprite = SPR_FCAM,
        frame = A|FF_FULLBRIGHT,
        tics = -1,
        nextstate = S_FONO_CAMPANA
    }

    mobjinfo[MT_FONO_CAMPANA] = {
        spawnstate = S_FONO_CAMPANA,
        radius = 24*FRACUNIT,
        height = 96*FRACUNIT,
        flags = MF_NOGRAVITY|MF_NOBLOCKMAP
    }

    mobjinfo[MT_FONO_DIBUJO] = {
        spawnstate = S_FONO_PAN,
        radius = 24*FRACUNIT,
        height = 96*FRACUNIT,
        flags = MF_NOGRAVITY|MF_NOBLOCKMAP
    }

    -- Bloque invisible: cierra el puente donde falta una piedra.
    -- Lua no puede cambiar las lineas del mapa, por eso es un objeto.
    mobjinfo[MT_FONO_BARRERA] = {
        spawnstate = S_INVISIBLE,
        radius = 48*FRACUNIT,
        height = 256*FRACUNIT,
        flags = MF_SOLID|MF_NOGRAVITY
    }

    local MAPA = 103
    local META = 420                     -- tag de la orilla norte
    local PODIO = 421
    local CELEBRACION = 6*TICRATE
    local ALTO = 24*FRACUNIT             -- piso del tambor
    local CENTRO_Y = -512*FRACUNIT
    local ALCANCE = 192*FRACUNIT
    local CAMPANA_X, CAMPANA_Y = 288*FRACUNIT, -288*FRACUNIT
    local DIBUJO_Y = -160*FRACUNIT

    -- Primero el dibujo; despues, sus silabas.
    local palabras = {
        {
            {"pan", "PAN"}, {"tren", "TREN"},
            {"sol", "SOL"}, {"flor", "FLOR"}
        },
        {
            {"mano", "MA", "NO"}, {"mapa", "MA", "PA"},
            {"pato", "PA", "TO"}, {"gato", "GA", "TO"},
            {"mesa", "ME", "SA"}, {"perro", "PE", "RRO"},
            {"queso", "QUE", "SO"}, {"sopa", "SO", "PA"},
            {"barco", "BAR", "CO"}
        },
        {
            {"manzana", "MAN", "ZA", "NA"}, {"pelota", "PE", "LO", "TA"},
            {"zapato", "ZA", "PA", "TO"}, {"tomate", "TO", "MA", "TE"},
            {"conejo", "CO", "NE", "JO"}, {"caballo", "CA", "BA", "LLO"},
            {"ballena", "BA", "LLE", "NA"}
        },
        {
            {"mariposa", "MA", "RI", "PO", "SA"},
            {"elefante", "E", "LE", "FAN", "TE"},
            {"cocodrilo", "CO", "CO", "DRI", "LO"},
            {"chocolate", "CHO", "CO", "LA", "TE"}
        }
    }

    -- El bosque: objetos de SRB2 a los dos lados: tipo, x, y.
    -- Una sola clase de arbol y de flor, para no recargar la vista.
    local adornos = {
        {MT_GFZTREE, 620, -1000}, {MT_GFZTREE, 640, -600},
        {MT_GFZTREE, 640, -170}, {MT_BERRYBUSH, 420, -1160},
        {MT_BUSH, 470, -780},
        {MT_BSZTULIP_YELLOW, 180, -1220}, {MT_BSZTULIP_YELLOW, 180, -1100},
        {MT_BSZTULIP_YELLOW, 180, -980}, {MT_BSZTULIP_YELLOW, 180, -860},
        {MT_BSZTULIP_YELLOW, 520, -1010}, {MT_BSZTULIP_YELLOW, 560, -930},
        {MT_BSZTULIP_YELLOW, 540, -610}, {MT_BSZTULIP_YELLOW, 580, -540},
        {MT_BSZTULIP_YELLOW, 540, -200}, {MT_BSZTULIP_YELLOW, 580, -250},

        {MT_GFZTREE, 600, 720}, {MT_GFZTREE, 640, 960},
        {MT_GFZTREE, 600, 1220}, {MT_BERRYBUSH, 440, 860},
        {MT_BUSH, 440, 1080},
        {MT_BSZTULIP_YELLOW, 420, 700}, {MT_BSZTULIP_YELLOW, 470, 740},
        {MT_BSZTULIP_YELLOW, 520, 980}, {MT_BSZTULIP_YELLOW, 560, 1060},
        {MT_BSZTULIP_YELLOW, 500, 1180}, {MT_BSZTULIP_YELLOW, 440, 1210}
    }

    -- El publico: animales de SRB2 en las dos orillas, y peces en el rio.
    -- Mientras se trabaja estan quietos; saltan solo cuando hay un acierto.
    local ANIMALES = {SPR_FL02, SPR_FL03, SPR_FL05, SPR_FL11, SPR_FL15}
    local lugares = {
        {210, -56}, {320, -56}, {430, -56}, {540, -56},
        {230, 900}, {230, 1010}, {230, 1120}
    }
    local peces = {{300, 160}, {520, 300}, {260, 430}}

    local rio = {}

    -- Seis palabras sin repetir. La dificultad sube de a pares,
    -- y cada par sale en orden al azar para que no se adivine.
    local function crearRonda()
        local bolsas, ronda = {}, {}

        for nivel, lista in ipairs(palabras) do
            bolsas[nivel] = {}
            for _, palabra in ipairs(lista) do
                table.insert(bolsas[nivel], palabra)
            end
        end

        for _, par in ipairs({{1, 2}, {2, 3}, {3, 4}}) do
            local a, b = par[1], par[2]
            if P_RandomRange(0, 1) == 1 then a, b = b, a end

            for _, nivel in ipairs({a, b}) do
                local bolsa = bolsas[nivel]
                table.insert(ronda, table.remove(
                    bolsa, P_RandomRange(1, #bolsa)))
            end
        end

        return ronda
    end

    local function mostrarDibujo()
        local objeto = rio.dibujo
        if objeto == nil or objeto.valid ~= true then return end

        fonoAplicarSpritePalabra(objeto, rio.ronda[rio.indice][1])
        objeto.scale = 2*FRACUNIT
    end

    -- La barrera ocupa el lugar de la proxima piedra.
    local function moverBarrera(numero)
        for _, bloque in ipairs(rio.barrera) do
            if bloque.valid then P_RemoveMobj(bloque) end
        end

        rio.barrera = {}
        if rio.piedras[numero] == nil then return end

        for x = -96, 96, 96 do
            table.insert(rio.barrera, P_SpawnMobj(
                x*FRACUNIT, (numero*96 - 48)*FRACUNIT,
                ONFLOORZ, MT_FONO_BARRERA))
        end
    end

    local function levantarPiedra(numero, player)
        local piedra = rio.piedras[numero]
        if piedra == nil then return end

        piedra.floorpic = "WOODFLR4"
        rio.subiendo = numero
        S_StartSoundAtVolume(nil, sfx_splish, 200, player)
    end

    -- Sube de a poco; el paso se abre cuando llega arriba.
    local function moverPiedra()
        if rio.subiendo == nil then return end

        local piedra = rio.piedras[rio.subiendo]
        piedra.floorheight = piedra.floorheight + 2*FRACUNIT

        if piedra.floorheight >= 0 then
            moverBarrera(rio.subiendo + 1)
            rio.subiendo = nil
        end
    end

    local function menuVisible()
        return gamemap == MAPA and rio.fase == "terminado"
            and leveltime - rio.fin >= CELEBRACION
    end

    local function crearAdornos()
        local function animal(dibujo, x, y, pez)
            local mo = P_SpawnMobj(x*FRACUNIT, y*FRACUNIT,
                ONFLOORZ, MT_FONO_ANIMAL)

            mo.sprite = dibujo
            mo.scale = 2*FRACUNIT
            table.insert(rio.publico, {mo = mo, x = x*FRACUNIT,
                y = y*FRACUNIT, z = mo.z, pez = pez})
        end

        for lado = -1, 1, 2 do
            for _, dato in ipairs(adornos) do
                local objeto = P_SpawnMobj(lado*dato[2]*FRACUNIT,
                    dato[3]*FRACUNIT, ONFLOORZ, dato[1])
                objeto.flags = objeto.flags & ~MF_SOLID
            end

            for i, lugar in ipairs(lugares) do
                animal(ANIMALES[(i + lado + 1) % #ANIMALES + 1],
                    lado*lugar[1], lugar[2])
            end
            for _, lugar in ipairs(peces) do
                animal(SPR_FL08, lado*lugar[1], lugar[2], true)
            end
        end

        local campana = P_SpawnMobj(CAMPANA_X, CAMPANA_Y,
            ONFLOORZ, MT_FONO_CAMPANA)
        campana.renderflags = campana.renderflags|RF_ABSOLUTEOFFSETS
        campana.spritexoffset = 48*FRACUNIT
        campana.spriteyoffset = 128*FRACUNIT

        -- El premio: un anillo gigante detras del podio.
        rio.premio = P_SpawnMobj(0, 1240*FRACUNIT, 40*FRACUNIT,
            MT_FONO_ANIMAL)
        rio.premio.sprite = SPR_RING
        rio.premio.scale = 4*FRACUNIT
    end

    local function moverPublico(player)
        local fiesta = rio.fase == "puente" or rio.fase == "terminado"
            or rio.fase == "respuesta" and rio.correcto == true

        for i, animal in ipairs(rio.publico) do
            local salto = 0

            if fiesta then
                salto = abs(sin((leveltime*9 + i*50)*ANG1))
            end

            -- Los peces solo se asoman para celebrar.
            local alto = animal.pez and 90*salto - 40*FRACUNIT or 28*salto

            P_MoveOrigin(animal.mo, animal.x, animal.y, animal.z + alto)
            animal.mo.frame = salto > FRACUNIT/3 and 2 or A
            animal.mo.angle = R_PointToAngle2(animal.x, animal.y,
                player.mo.x, player.mo.y)
            if animal.pez and not fiesta then
                animal.mo.flags2 = animal.mo.flags2|MF2_DONTDRAW
            else
                animal.mo.flags2 = animal.mo.flags2 & ~MF2_DONTDRAW
            end
        end

        rio.premio.frame = leveltime/2 % 24|FF_FULLBRIGHT
    end

    -- Un estallido de 16 chispas del mismo color sobre la plaza.
    local function lanzarFuego(player)
        local colores = {SKINCOLOR_RED, SKINCOLOR_YELLOW,
            SKINCOLOR_GREEN, SKINCOLOR_CYAN,
            SKINCOLOR_MAGENTA, SKINCOLOR_ORANGE}
        local color = colores[P_RandomRange(1, #colores)]

        local x = P_RandomRange(-420, 420)*FRACUNIT
        local y = P_RandomRange(1120, 1300)*FRACUNIT
        local z = P_RandomRange(150, 250)*FRACUNIT

        for i = 1, 16 do
            local chispa = P_SpawnMobj(x, y, z, MT_FONO_CHISPA)

            if chispa ~= nil and chispa.valid then
                chispa.color = color
                chispa.scale = FRACUNIT/4
                P_InstaThrust(chispa, i*ANGLE_22h,
                    P_RandomRange(3, 8)*FRACUNIT)
                chispa.momz = P_RandomRange(-2, 8)*FRACUNIT
            end
        end

        S_StartSoundAtVolume(nil, sfx_pop, 180, player)
    end

    local function empezarRonda()
        rio.ronda = crearRonda()
        rio.indice = 1
        rio.fase = "jugando"
        rio.golpes = 0
        mostrarDibujo()
    end

    addHook("MapLoad", function()
        rio = {golpes = 0, arriba = false, saltando = false,
            enCampana = false, fase = "inactivo",
            piedras = {}, barrera = {}, publico = {}}

        if gamemap ~= MAPA then return end

        for sector in sectors.iterate do
            if sector.tag > 410 and sector.tag <= 416 then
                rio.piedras[sector.tag - 410] = sector
            end
        end

        moverBarrera(1)

        rio.dibujo = P_SpawnMobj(0, DIBUJO_Y, ONFLOORZ, MT_FONO_DIBUJO)
        if rio.dibujo ~= nil and rio.dibujo.valid then
            rio.dibujo.z = rio.dibujo.z + 24*FRACUNIT
        end

        crearAdornos()
        empezarRonda()
    end)

    local function contarSaltos(player, mo)
        if not P_IsObjectOnGround(mo) then
            -- Bajarse caminando no es un salto.
            if rio.arriba and (player.pflags & PF_JUMPED) ~= 0 then
                rio.saltando = true
            end
            return
        end

        local sobreTambor = mo.floorz >= ALTO
            and P_AproxDistance(mo.x, mo.y - CENTRO_Y) <= ALCANCE

        if sobreTambor and rio.fase == "jugando" then
            if rio.arriba ~= true then
                -- Recien se sube: la cuenta parte de cero.
                rio.golpes = 0
            elseif rio.saltando then
                rio.golpes = rio.golpes + 1
                S_StartSoundAtVolume(nil, sfx_fndrum, 220, player)
            end
        end

        rio.arriba = sobreTambor
        rio.saltando = false
    end

    local function tocarCampana(player)
        S_StartSoundAtVolume(nil, sfx_fnbell, 200, player)

        if rio.fase == "terminado" then
            empezarRonda()
            return
        end

        if rio.golpes == 0 then return end

        -- El dibujo ocupa el primer lugar: el resto son silabas.
        local silabas = #rio.ronda[rio.indice] - 1

        rio.correcto = rio.golpes == silabas
        rio.fase = "respuesta"
        rio.mostradas = 0
        rio.espera = TICRATE

        if rio.correcto then
            S_StartSoundAtVolume(nil, sfx_itemup, 140, player)
        end
    end

    -- Marca la palabra con el tambor, silaba por silaba.
    local function avanzarRespuesta(player)
        rio.espera = rio.espera - 1
        if rio.espera > 0 then return end

        local palabra = rio.ronda[rio.indice]

        if rio.mostradas < #palabra - 1 then
            rio.mostradas = rio.mostradas + 1
            rio.espera = 20
            S_StartSoundAtVolume(nil, sfx_fndrum, 220, player)

            if rio.mostradas == #palabra - 1 then
                rio.espera = 2*TICRATE
            end
            return
        end

        rio.golpes = 0
        rio.fase = "jugando"

        -- Si se equivoco, repite la misma palabra.
        if rio.correcto ~= true then return end

        levantarPiedra(rio.indice, player)

        if rio.indice == #rio.ronda then
            rio.fase = "puente"
            if rio.dibujo ~= nil and rio.dibujo.valid then
                rio.dibujo.flags2 = rio.dibujo.flags2|MF2_DONTDRAW
            end
        else
            rio.indice = rio.indice + 1
            mostrarDibujo()
        end
    end

    addHook("ThinkFrame", function()
        if gamemap ~= MAPA or rio.publico == nil
        or rio.fase == "inactivo" then
            return
        end

        local player = consoleplayer
        if player == nil or player.mo == nil
        or player.mo.valid ~= true then
            return
        end

        contarSaltos(player, player.mo)
        moverPiedra()
        moverPublico(player)

        if rio.fase == "respuesta" then
            avanzarRespuesta(player)
        elseif rio.fase == "puente" then
            local tag = player.mo.subsector.sector.tag

            -- Se gana al pararse en el podio.
            rio.cruzo = rio.cruzo or tag == META or tag == PODIO

            if tag == PODIO and P_IsObjectOnGround(player.mo) then
                rio.fase = "terminado"
                rio.fin = leveltime
                S_StartSoundAtVolume(nil, sfx_fnvict, 160, player)
            end
        elseif rio.fase == "terminado"
        and leveltime - rio.fin < CELEBRACION
        and (leveltime - rio.fin) % 12 == 0 then
            lanzarFuego(player)
        end

        -- Suena una vez al llegar; hay que alejarse para repetir.
        local cerca = P_AproxDistance(
            player.mo.x - CAMPANA_X, player.mo.y - CAMPANA_Y)
            <= 64*FRACUNIT

        if cerca and rio.enCampana ~= true
        and rio.fase ~= "respuesta" then
            tocarCampana(player)
        end

        rio.enCampana = cerca
    end)

    -- Sin poderes en el aire ni giro: solo correr y saltar.
    addHook("AbilitySpecial", function()
        if gamemap == MAPA then return true end
    end)

    addHook("PlayerCmd", function(player, cmd)
        if gamemap ~= MAPA or cmd == nil then return end
        cmd.buttons = cmd.buttons & ~BT_SPIN

        if menuVisible() then
            cmd.forwardmove = 0
            cmd.sidemove = 0
            cmd.buttons = 0
        end
    end)

    addHook("KeyDown", function(evento)
        if evento == nil or evento.repeated == true
        or menuactive == true or consoleplayer == nil
        or not menuVisible() then
            return
        end

        local tecla = string.upper(tostring(evento.name or ""))
        local opcion = fonoTeclasProduccion[tecla]

        if opcion ~= "1" and opcion ~= "2" then return end

        -- Una sola eleccion, aunque aprieten varias veces.
        if rio.eligio == true then return true end
        rio.eligio = true

        if opcion == "1" then
            COM_BufInsertText(consoleplayer, "map MAPA3")
        else
            COM_BufInsertText(consoleplayer, "map " .. fonoIsla.regreso())
        end

        return true
    end)

    local function dibujarFinal(v)
        if menuVisible() then
            v.fadeScreen(0xFF00, 12)
            v.drawString(160, 50, "GANASTE!",
                V_YELLOWMAP, "center")

            v.drawFill(45, 85, 230, 22, 31)
            v.drawString(160, 92, "1 - JUGAR DE NUEVO",
                V_YELLOWMAP, "thin-center")

            v.drawFill(45, 113, 230, 22, 31)
            v.drawString(160, 120, "2 - VOLVER A LA ISLA",
                0, "thin-center")
            return
        end

        -- Confeti a los costados.
        local t = leveltime - rio.fin
        local colores = {35, 72, 112, 140, 168, 208}

        for i = 1, 40 do
            local x = 6 + ((i * 17 + t * (1 + i % 3)) % 59)
            local y = 60 + ((i * 19 + t * (1 + i % 3)) % 115)
            if i % 2 == 0 then x = 314 - x end

            v.drawFill(x, y, 2 + i % 4, 2 + (i + t) % 4,
                colores[1 + i % #colores])
        end

        -- Letras grandes, como las del nombre del nivel.
        local texto = "GANASTE!"
        v.drawLevelTitle(160 - v.levelTitleWidth(texto)/2, 40, texto)
        v.drawString(160, 72, "CRUZASTE EL RIO DE LAS SILABAS",
            V_YELLOWMAP, "thin-center")
    end

    addHook("HUD", function(v, player)
        if gamemap ~= MAPA or player == nil
        or menuactive == true or rio.fase == "inactivo" then
            return
        end

        -- Abajo al centro: arriba estan los contadores de SRB2.
        local function titulo(texto)
            v.drawString(160, 150, texto,
                V_YELLOWMAP|V_SNAPTOBOTTOM, "center")
        end

        local function ayuda(texto)
            v.drawString(160, 168, texto, V_SNAPTOBOTTOM, "thin-center")
        end

        if rio.fase == "terminado" then
            dibujarFinal(v)
            return
        end

        if rio.fase == "puente" then
            if rio.cruzo then
                titulo("LLEGASTE!")
                ayuda("SUBE AL PODIO")
            else
                titulo("PUENTE LISTO!")
                ayuda("CRUZA AL OTRO LADO DEL RIO")
            end
            return
        end

        local palabra = rio.ronda[rio.indice]

        v.drawString(312, 8,
            "PALABRA " .. tostring(rio.indice)
                .. "/" .. tostring(#rio.ronda),
            V_SNAPTOTOP|V_SNAPTORIGHT, "thin-right")

        if rio.fase == "respuesta" then
            local texto = ""

            for i = 1, rio.mostradas do
                if i > 1 then texto = texto .. " - " end
                texto = texto .. palabra[i + 1]
            end

            if rio.correcto then
                v.drawString(160, 134, "MUY BIEN!",
                    V_SNAPTOBOTTOM, "thin-center")
            else
                v.drawString(160, 134, "CASI! ESCUCHA:",
                    V_SNAPTOBOTTOM, "thin-center")
            end

            titulo(texto)
            return
        end

        if rio.golpes == 0 then
            titulo(string.upper(palabra[1]))

            if rio.arriba then
                ayuda("DI LA PALABRA Y SALTA CADA SILABA")
            else
                ayuda("SUBETE AL TAMBOR")
            end
            return
        end

        -- Un cuadrado por golpe, hasta ocho.
        local dibujados = rio.golpes
        if dibujados > 8 then dibujados = 8 end

        local x = 160 - dibujados*9

        for i = 1, dibujados do
            v.drawFill(x + (i-1)*18, 146, 16, 16, 31|V_SNAPTOBOTTOM)
            v.drawFill(x + (i-1)*18 + 2, 148, 12, 12, 73|V_SNAPTOBOTTOM)
        end

        ayuda("LISTO? TOCA LA CAMPANA")
    end, "game")

    -- Comando de diagnostico para desarrollo.
    COM_AddCommand("fonorio", function(player)
        CONS_Printf(player, "RIO: " .. tostring(rio.fase)
            .. " | GOLPES: " .. tostring(rio.golpes)
            .. " | PALABRA: " .. tostring(rio.indice))
    end)
end
-- === FIN RIO DE LAS SILABAS ===

-- === MAPA4: ISLA FONOKIDS ===
-- La isla une las actividades. Cada portal lleva a un mapa y, al
-- terminar, el nino vuelve frente al mismo portal.
do
    freeslot("SPR_FCRP", "S_FONO_CARPA", "MT_FONO_CARPA")

    states[S_FONO_CARPA] = {
        sprite = SPR_FCRP,
        frame = A|FF_FULLBRIGHT,
        tics = -1,
        nextstate = S_FONO_CARPA
    }

    mobjinfo[MT_FONO_CARPA] = {
        spawnstate = S_FONO_CARPA,
        radius = 32*FRACUNIT,
        height = 128*FRACUNIT,
        flags = MF_NOGRAVITY
    }

    freeslot("SPR_FARB", "S_FONO_ARBOL", "MT_FONO_ARBOL")

    states[S_FONO_ARBOL] = {
        sprite = SPR_FARB,
        frame = A|FF_FULLBRIGHT,
        tics = -1,
        nextstate = S_FONO_ARBOL
    }

    mobjinfo[MT_FONO_ARBOL] = {
        spawnstate = S_FONO_ARBOL,
        radius = 16*FRACUNIT,
        height = 128*FRACUNIT,
        flags = MF_NOGRAVITY
    }

    freeslot("SPR_FPLA", "S_FONO_PLANTA", "MT_FONO_PLANTA")

    states[S_FONO_PLANTA] = {
        sprite = SPR_FPLA,
        frame = A|FF_FULLBRIGHT,
        tics = -1,
        nextstate = S_FONO_PLANTA
    }

    mobjinfo[MT_FONO_PLANTA] = {
        spawnstate = S_FONO_PLANTA,
        radius = 16*FRACUNIT,
        height = 48*FRACUNIT,
        flags = MF_NOGRAVITY|MF_NOBLOCKMAP|MF_NOTHINK
    }

    -- La plaza: bancas, faroles y el chorro de la fuente.
    freeslot("SPR_FBCO", "S_FONO_BANCA", "MT_FONO_BANCA",
        "SPR_FFAR", "S_FONO_FAROL", "MT_FONO_FAROL",
        "SPR_FFUE", "S_FONO_CHORRO", "MT_FONO_CHORRO")

    for tipo, dato in pairs({
        [MT_FONO_BANCA] = {S_FONO_BANCA, SPR_FBCO},
        [MT_FONO_FAROL] = {S_FONO_FAROL, SPR_FFAR},
        [MT_FONO_CHORRO] = {S_FONO_CHORRO, SPR_FFUE}
    }) do
        states[dato[1]] = {
            sprite = dato[2],
            frame = A|FF_FULLBRIGHT,
            tics = -1,
            nextstate = dato[1]
        }
        mobjinfo[tipo] = {
            spawnstate = dato[1],
            radius = 16*FRACUNIT,
            height = 48*FRACUNIT,
            flags = MF_NOGRAVITY
        }
    end

    -- El agua se mueve: cuatro cuadros, uno cada 4 tics.
    states[S_FONO_CHORRO].frame = A|FF_FULLBRIGHT|FF_ANIMATE
    states[S_FONO_CHORRO].var1 = 3
    states[S_FONO_CHORRO].var2 = 4

    local ESPERA = TICRATE               -- un segundo quieto en el portal

    -- tag: piso del portal en Tools/generar_mapa_isla.py.
    -- x, y, angulo: donde aparece el nino al volver.
    local portales = {
        {tag = 542, gamemap = 103, mapa = "MAPA3",
            nombre = "EL RIO DE LAS SILABAS",
            x = 2304, y = 1280, angulo = ANGLE_180},
        {tag = 552, gamemap = 102, mapa = "MAPA2",
            nombre = "CIRCUITO DE CARRERAS",
            x = 0, y = -2240, angulo = ANGLE_90},
        {tag = 522, gamemap = 100, mapa = "MAPA0",
            nombre = "AVENTURA CLASICA",
            x = -2432, y = -1024, angulo = 0}
    }

    -- Bosque de los Sonidos: una puerta por silaba, con su dibujo al fondo.
    -- La del centro tiene los cuatro dibujos: es el recorrido completo.
    for i, dato in ipairs({{"MA", "mano"}, {"PA", "pato"}, {"TODAS"},
        {"BA", "ballena"}, {"ME", "mesa"}}) do
        table.insert(portales, {tag = 531 + i, gamemap = 101, mapa = "MAPA1",
            nombre = dato[2] and "SONIDO " .. dato[1] or "RECORRIDO COMPLETO",
            silaba = dato[1], dibujo = dato[2],
            x = -2304, y = 320*i - 128, angulo = 0})
    end

    -- Tipo, x, y, escala y, solo en los dibujos propios, sus desfases.
    -- Todo lo demas viene en SRB2: son los objetos de Zone Builder.
    local adornos = {
        {MT_FONO_CAMPANA, 2944, 896, 2, 48, 128},
        {MT_PALMTREE_TOP, 2944, 1664, 1},
        {MT_BERRYBUSH, 2304, 992, 1},
        {MT_BLUEBERRYBUSH, 2304, 1568, 1},
        {MT_BSZTALLFLOWER_CYAN, 384, 704, 1},
        {MT_BSZTALLFLOWER_CYAN, 448, 128, 1},
        {MT_BERRYBUSH, -320, 640, 1},
        {MT_BLUEBERRYBUSH, 416, -192, 1},
        {MT_PALMTREE_TOP, -896, 576, 1},
        {MT_PALMTREE_TOP, -416, -224, 1},
        {MT_PALMTREE_TOP, 224, -448, 1},
        {MT_PALMTREE_TOP, -224, -448, 1},
        {MT_BERRYBUSH, 608, 1056, 1},
        {MT_BLUEBERRYBUSH, 1056, 608, 1},
        {MT_PALMTREE_TOP, 1728, 1664, 1},
        {MT_PALMTREE_TOP, 1728, 896, 1},
        {MT_PALMTREE_TOP, -2560, -2176, 1},
        {MT_PALMTREE_TOP, -3456, -1024, 1},
        {MT_PALMTREE_TOP, -3456, 1152, 1},
        {MT_PALMTREE_TOP, -1472, 2816, 1},
        {MT_PALMTREE_TOP, 1472, 2816, 1},
        {MT_PALMTREE_TOP, 3456, -1152, 1},
        {MT_PALMTREE_TOP, 1088, -2944, 1},
        {MT_PALMTREE_TOP, -1088, -2944, 1},
        {MT_FONO_TROFEO, -384, -2752, 2, 48, 96},
        {MT_BSZTALLFLOWER_YELLOW, 384, -2752, 1},
        {MT_BSZTALLFLOWER_YELLOW, 256, -2304, 1},
        {MT_BSZTALLFLOWER_YELLOW, -256, -2304, 1},
        {MT_BERRYBUSH, 256, -1984, 1},
        {MT_BLUEBERRYBUSH, -256, -1984, 1},
        {MT_PALMTREE_TOP, 704, -1408, 1},
        {MT_PALMTREE_TOP, 64, -1408, 1},
        {MT_FONO_CARPA, -2944, -512, 3, 64, 128},
        {MT_FONO_CARPA, -2944, -1536, 3, 64, 128},
        {MT_FONO_CARPA, -2368, -640, 2, 64, 128},
        {MT_FONO_CARPA, -2368, -1408, 2, 64, 128},
        {MT_BERRYBUSH, -1984, -704, 1},
        {MT_BLUEBERRYBUSH, -1984, -1344, 1},
        {MT_GFZTREE, -3200, 832, 3},
        {MT_GFZCHERRYTREE, -2944, 0, 1},
        {MT_GFZBERRYTREE, -2944, 1664, 1},
        {MT_GFZTREE, -2368, -128, 1},
        {MT_GFZCHERRYTREE, -2368, 1792, 1},
        {MT_GFZBERRYTREE, -2048, 320, 1},
        {MT_GFZTREE, -2048, 1344, 1},
        {MT_GFZCHERRYTREE, -1856, 512, 1},
        {MT_GFZBERRYTREE, -1856, 1152, 1},
        {MT_GFZTREE, -1536, 1216, 1},
        {MT_GFZCHERRYTREE, -1536, 448, 1},
        {MT_GFZBERRYTREE, -1216, 1152, 1},
        {MT_GFZTREE, -1088, 320, 1},
        {MT_BSZTALLFLOWER_RED, -448, 1984, 1},
        {MT_BSZTALLFLOWER_RED, 208, 2368, 1},
        {MT_BSZTALLFLOWER_RED, -448, 2624, 1},
        {MT_BERRYBUSH, -320, 960, 1},
        {MT_BLUEBERRYBUSH, 640, 1088, 1},
        {MT_GFZCHERRYTREE, 768, 1920, 1},
        {MT_GFZBERRYTREE, 704, 2624, 1},
        {MT_GFZTREE, -704, 1536, 1},
        {MT_GFZCHERRYTREE, -512, 1216, 1},
        {MT_GFZBERRYTREE, -896, 2560, 1},
        {MT_FONO_BANCA, 400, -16, 1, 48, 48},
        {MT_FONO_BANCA, 304, -304, 1, 48, 48},
        {MT_FONO_BANCA, -304, -304, 1, 48, 48},
        {MT_LAMPPOST1, -448, 192, 1},
        {MT_LAMPPOST1, -192, 448, 1},
        {MT_LAMPPOST1, 192, 448, 1},
        {MT_LAMPPOST1, 448, 192, 1},
        {MT_LAMPPOST1, -448, -192, 1},
        {MT_GFZTREE, 1088, 96, 1},
        {MT_GFZCHERRYTREE, 832, -832, 1},
        {MT_GFZBERRYTREE, -832, -832, 1},
        {MT_GFZCHERRYTREE, 1408, -256, 1},
        {MT_GFZTREE, 1792, -640, 1},
        {MT_GFZBERRYTREE, 1536, -1216, 1},
        {MT_GFZCHERRYTREE, 2048, -1536, 1},
        {MT_GFZTREE, 1088, -1920, 1},
        {MT_GFZBERRYTREE, 2304, -384, 1},
        {MT_GFZCHERRYTREE, -1152, -1408, 1},
        {MT_GFZTREE, -1536, -1856, 1},
        {MT_GFZBERRYTREE, -832, -2048, 1},
        {MT_GFZCHERRYTREE, -2048, -1984, 1},
        {MT_GFZTREE, 1664, 2176, 1},
        {MT_GFZCHERRYTREE, 1152, 2432, 1},
        {MT_GFZBERRYTREE, 1984, 1920, 1},
        {MT_GFZCHERRYTREE, -1664, 2432, 1},
        {MT_GFZTREE, 3264, 64, 1},
        {MT_GFZCHERRYTREE, 1856, 384, 1}
    }

    -- Filas de anillos: x, y del primero; x, y del ultimo; cantidad.
    local anillos = {
        {768, 768, 1280, 1280, 5},
        {1600, 1280, 2176, 1280, 4},
        {384, -1152, 384, -1600, 5},
        {-1088, -192, -1664, -768, 5},
        {-1088, 832, -1856, 832, 5},
        {384, 1280, 384, 2304, 6},
        {128, 2560, -384, 2560, 4},
        {-960, 2176, -576, 2176, 4},
        {0, 1792, 0, 896, 8}
    }

    local flores = {MT_GFZFLOWER1, MT_GFZFLOWER3, MT_BSZCLOVER,
        MT_GFZFLOWER1, MT_BSZTULIP_YELLOW, MT_BSZSHRUB, MT_GFZFLOWER2}
    local tulipanes = {MT_BSZTULIP_RED, MT_BSZTULIP_YELLOW,
        MT_BSZCLUSTER_CYAN, MT_BSZTULIP_PURPLE, MT_BSZTULIP_ORANGE}

    local function sembrar()
        for _, fila in ipairs(anillos) do
            for i = 0, fila[5] - 1 do
                local x = (fila[1] + (fila[3]-fila[1])*i/(fila[5]-1))*FRACUNIT
                local y = (fila[2] + (fila[4]-fila[2])*i/(fila[5]-1))*FRACUNIT

                P_SpawnMobj(x, y, 32*FRACUNIT
                    + P_FloorzAtPos(x, y, 2000*FRACUNIT, 0), MT_RING)
            end
        end

        -- Flores y hongos repartidos por el pasto, siempre en el mismo lugar.
        for i = -10, 10 do
            for j = -10, 10 do
                local n = (i*73 + j*151 + i*j*37) % 97 + 97
                local x = (i*340 + n*7 % 200 - 100)*FRACUNIT
                local y = (j*320 + n*13 % 200 - 100)*FRACUNIT
                local sector = R_PointInSubsector(x, y).sector

                if sector.tag == 500 and sector.floorpic == "GFZFLR02" then
                    P_SpawnMobj(x, y, ONFLOORZ, flores[n % #flores + 1])
                end
            end
        end
    end

    -- Flores en fila sobre los canteros que rodean la plaza.
    local function florecer()
        for i = -9, 8 do
            for j = -9, 8 do
                local x, y = (i*64 + 32)*FRACUNIT, (j*64 + 32)*FRACUNIT

                if R_PointInSubsector(x, y).sector.tag == 514 then
                    P_SpawnMobj(x, y, ONFLOORZ,
                        tulipanes[abs(i + j) % #tulipanes + 1])
                end
            end
        end
    end

    local isla = {espera = 0}

    local function portalDe(campo, valor)
        for _, portal in ipairs(portales) do
            if portal[campo] == valor then return portal end
        end
        return nil
    end

    -- Vuelve a la puerta que uso. Si llego por el menu, en el Bosque
    -- aparece frente a la puerta de su silaba.
    local function portalDeRegreso()
        local puerta = fonoIsla.puerta
        fonoIsla.puerta = nil
        if puerta ~= nil and puerta.gamemap == fonoIsla.origen then
            return puerta
        end

        for _, portal in ipairs(portales) do
            if portal.gamemap == fonoIsla.origen
            and (portal.silaba == nil
            or portal.silaba == detectives.silabaElegida) then
                return portal
            end
        end
        return nil
    end

    addHook("MapLoad", function()
        isla = {espera = 0}

        -- Desde el portal, la aventura parte sola y sin mostrar el menu.
        -- Por cualquier otro camino, sale el menu del adulto.
        if gamemap == fonoFlujoSesion.mapaEducativo then
            if fonoIsla.directo == true then
                fonoBienvenidaIniciada = true
                isla.partir = true
            else
                fonoIsla.origen = nil
                fonoIsla.puerta = nil
            end
        end
        fonoIsla.directo = false

        -- En la isla nada apura: sin puntaje, reloj ni vidas. El reloj de
        -- los demas mapas lo devuelve el bloque de MAPA2.
        for _, dato in ipairs({"score", "lives"}) do
            if gamemap == fonoIsla.mapa then
                hud.disable(dato)
            else
                hud.enable(dato)
            end
        end

        if gamemap ~= fonoIsla.mapa then return end

        hud.disable("time")
        isla.llegada = portalDeRegreso()
        sembrar()
        florecer()
        fonoIsla.origen = nil

        -- Dibujos al fondo de cada puerta del Bosque: se ven por el arco.
        local function dibujar(palabra, y, z, escala)
            local dibujo = P_SpawnMobj(-2848*FRACUNIT, y*FRACUNIT,
                z*FRACUNIT, MT_FONO_DIBUJO)

            dibujo.state = fonoSpriteStates[palabra]
            dibujo.renderflags = dibujo.renderflags|RF_ABSOLUTEOFFSETS
            dibujo.spritexoffset = 48*FRACUNIT
            dibujo.spriteyoffset = 96*FRACUNIT
            dibujo.scale = escala*FRACUNIT
        end

        for _, portal in ipairs(portales) do
            if portal.dibujo ~= nil then
                dibujar(portal.dibujo, portal.y, 104, 2)
            elseif portal.silaba ~= nil then
                dibujar("mano", portal.y - 50, 204, 1)
                dibujar("pato", portal.y + 50, 204, 1)
                dibujar("ballena", portal.y - 50, 104, 1)
                dibujar("mesa", portal.y + 50, 104, 1)
            end
        end

        for _, dato in ipairs(adornos) do
            local x, y, z = dato[2]*FRACUNIT, dato[3]*FRACUNIT, ONFLOORZ

            -- La palmera nace en la copa y el juego le dibuja el tronco.
            if dato[1] == MT_PALMTREE_TOP then
                z = P_FloorzAtPos(x, y, 2000*FRACUNIT, 0) + 160*FRACUNIT
            end

            local objeto = P_SpawnMobj(x, y, z, dato[1])

            if objeto ~= nil and objeto.valid then
                -- Nada frena al nino, ni los arboles del juego.
                objeto.flags = objeto.flags & ~MF_SOLID
                objeto.scale = dato[4]*FRACUNIT
                if dato[5] ~= nil then
                    objeto.renderflags = objeto.renderflags|RF_ABSOLUTEOFFSETS
                    objeto.spritexoffset = dato[5]*FRACUNIT
                    objeto.spriteyoffset = dato[6]*FRACUNIT
                end
            end
        end
    end)

    -- Deja al nino frente al portal por el que salio.
    local function ubicar(player)
        local lugar = isla.llegada
        isla.llegada = nil

        local x, y = lugar.x*FRACUNIT, lugar.y*FRACUNIT
        local suelo = R_PointInSubsector(x, y).sector.floorheight

        P_SetOrigin(player.mo, x, y, suelo)
        player.mo.angle = lugar.angulo
        player.drawangle = lugar.angulo
    end

    addHook("ThinkFrame", function()
        if gamemap ~= fonoIsla.mapa and isla.partir ~= true then return end

        local player = consoleplayer
        if player == nil or player.mo == nil
        or player.mo.valid ~= true then
            return
        end

        if isla.partir == true then
            isla.partir = false
            COM_BufInsertText(player, "fonoaventura Demo_001 no_registrada")
            return
        end

        if isla.llegada ~= nil then ubicar(player) end
        if isla.saliendo == true then return end

        -- Chapuzon al entrar a la fuente.
        local tag = player.mo.subsector.sector.tag
        local mojado = tag == 511 and P_IsObjectOnGround(player.mo)
        if mojado and not isla.mojado then
            S_StartSound(player.mo, sfx_splish)
            P_SpawnMobj(player.mo.x, player.mo.y, player.mo.z, MT_SPLISH)
        end
        isla.mojado = mojado

        local portal = portalDe("tag", tag)

        -- Pasar corriendo no cuenta: hay que quedarse un segundo.
        if portal == nil or not P_IsObjectOnGround(player.mo) then
            isla.espera = 0
            isla.portal = nil
            return
        end

        if isla.espera == 0 then
            S_StartSoundAtVolume(nil, sfx_fndrum, 200, player)
        end

        isla.portal = portal
        isla.espera = isla.espera + 1
        if isla.espera < ESPERA then return end

        isla.saliendo = true
        fonoIsla.origen = portal.gamemap
        fonoIsla.directo = portal.gamemap == fonoFlujoSesion.mapaEducativo
        fonoIsla.puerta = portal
        if portal.silaba == "TODAS" then
            detectives.recorrido = {indice = 1, reportes = {}}
            detectives.silabaElegida = detectives.ordenRecorrido[1]
        elseif portal.silaba ~= nil then
            detectives.recorrido = nil
            detectives.silabaElegida = portal.silaba
        end

        S_StartSoundAtVolume(nil, sfx_fnbell, 200, player)
        COM_BufInsertText(player, "map " .. portal.mapa)
    end)

    addHook("HUD", function(v, player)
        if gamemap ~= fonoIsla.mapa or player == nil
        or menuactive == true or isla.portal == nil then
            return
        end

        v.drawString(160, 150, isla.portal.nombre,
            V_YELLOWMAP|V_SNAPTOBOTTOM, "center")

        -- Barra que se llena mientras espera.
        v.drawFill(100, 166, 120, 12, 31|V_SNAPTOBOTTOM)
        v.drawFill(102, 168, 116*isla.espera/ESPERA, 8, 73|V_SNAPTOBOTTOM)
    end, "game")

    -- Comandos para el adulto: sirven en medio de cualquier actividad.
    COM_AddCommand("fonoisla", function(player)
        fonoIsla.origen = gamemap
        COM_BufInsertText(player, "map MAPA4")
    end)

    COM_AddCommand("fonomenu", function(player)
        COM_BufInsertText(player, "map MAPA0")
    end)
end
-- === FIN ISLA FONOKIDS ===

-- === VIDA DE LA ISLA ===
-- Los animales de SRB2 (los "flickies" de Zone Builder) y mariposas.
-- Pasean cerca de su casa y arrancan si el nino se acerca. No chocan,
-- no se atrapan y no danan. Tambien estan las gotas de la fuente.
do
    freeslot("S_FONO_ANIMAL", "MT_FONO_ANIMAL", "SPR_FMAR",
        "S_FONO_GOTA", "MT_FONO_GOTA")

    states[S_FONO_GOTA] = {
        sprite = SPR_DRIP,
        frame = D|FF_FULLBRIGHT,
        tics = 44,
        nextstate = S_NULL
    }

    mobjinfo[MT_FONO_GOTA] = {
        spawnstate = S_FONO_GOTA,
        radius = 4*FRACUNIT,
        height = 8*FRACUNIT,
        flags = MF_NOBLOCKMAP|MF_NOCLIP
    }

    states[S_FONO_ANIMAL] = {
        sprite = SPR_FL01,
        frame = A,
        tics = -1,
        nextstate = S_FONO_ANIMAL
    }

    mobjinfo[MT_FONO_ANIMAL] = {
        spawnstate = S_FONO_ANIMAL,
        radius = 8*FRACUNIT,
        height = 24*FRACUNIT,
        flags = MF_NOGRAVITY|MF_NOBLOCKMAP|MF_NOCLIP|MF_NOCLIPHEIGHT
    }

    -- Centro del revoloteo de cada mariposa: x, y.
    local flores = {
        {544, 64}, {480, -304}, {288, -480}, {-288, -480}, {-480, -304},
        {736, 288}, {-640, 672}, {640, -480}, {-640, -480}, {-704, 384},
        {1600, 1024}, {-1536, 608}
    }

    -- Las aves van de un sitio a otro: la fuente, los techos y el pasto.
    local AVES = {SPR_FL01, SPR_FL14, SPR_FL16}
    local sitios = {
        {-80, 152}, {896, 64}, {-640, -704}, {224, -800}, {-896, 384},
        {704, 352}, {-1216, -224}, {1024, 480}, {-416, -960}, {640, -704},
        {80, 152}, {1152, -512}, {-1344, 1216}, {-672, 1024}, {704, 1408},
        {1536, 768}, {-1408, -1152}, {800, -1600}, {-512, -1664},
        {1856, 1600}, {-1792, 352}, {-256, 2240}
    }

    -- Los demas viven en el pasto: conejo, pollito, chanchito, vaca y gato.
    local casas = {
        {SPR_FL02, 736, -320}, {SPR_FL15, -736, -416},
        {SPR_FL11, 1216, -768}, {SPR_FL05, -1088, -960},
        {SPR_FL03, 1120, 256}, {SPR_FL03, 1216, 192},
        {SPR_FL02, -1152, 1376}, {SPR_FL11, 1792, 192},
        {SPR_FL05, 704, -2048}, {SPR_FL15, 1408, 1856},
        {SPR_FL02, -704, -2240}, {SPR_FL11, -1728, -1504}
    }
    local PAJAROS, SUSTO, LEJOS = 9, 176*FRACUNIT, 640*FRACUNIT

    local mariposas, animales = {}, {}

    local function suelo(x, y)
        return P_FloorzAtPos(x, y, 2000*FRACUNIT, 0)
    end

    local function lejania(x, y, otro)
        return P_AproxDistance(otro.x - x, otro.y - y)
    end

    local function crear(dibujo, x, y, z)
        local animal = P_SpawnMobj(x, y, z, MT_FONO_ANIMAL)
        animal.sprite = dibujo
        return animal
    end

    addHook("MapLoad", function()
        mariposas, animales = {}, {}
        if gamemap ~= fonoIsla.mapa then return end

        for i, flor in ipairs(flores) do
            local x, y = flor[1]*FRACUNIT, flor[2]*FRACUNIT
            local m = {x = x, y = y, z = suelo(x, y) + 56*FRACUNIT, alza = 0}

            m.mo = crear(SPR_FMAR, x, y, m.z)
            m.mo.renderflags = m.mo.renderflags|RF_ABSOLUTEOFFSETS
            m.mo.spritexoffset = 16*FRACUNIT
            m.mo.spriteyoffset = 16*FRACUNIT
            mariposas[i] = m
        end

        for i = 1, PAJAROS + #casas do
            local casa = casas[i - PAJAROS]
            local lugar = casa and {casa[2], casa[3]} or sitios[i]
            local x, y = lugar[1]*FRACUNIT, lugar[2]*FRACUNIT
            local z = suelo(x, y)

            animales[i] = {x = x, y = y, z = z, casa = casa,
                sitio = casa == nil and i or nil,
                mo = crear(casa and casa[1] or AVES[i % #AVES + 1], x, y, z)}
            animales[i].mo.scale = 2*FRACUNIT   -- que se vean de lejos
        end
    end)

    local function revolotear(m, i, nino)
        local giro = leveltime*2*ANG1 + i*ANGLE_45

        -- Si el nino pasa cerca, sube un poco y despues vuelve a bajar.
        if lejania(m.x, m.y, nino) < 192*FRACUNIT then
            m.alza = min(m.alza + 3, 56)
        else
            m.alza = max(m.alza - 1, 0)
        end

        m.mo.frame = 2*(i % 3) + leveltime/4 % 2|FF_FULLBRIGHT
        P_MoveOrigin(m.mo, m.x + 64*cos(giro), m.y + 40*sin(2*giro),
            m.z + m.alza*FRACUNIT + 10*sin(5*giro))
    end

    -- Dos gotas por lado: suben desde la columna y caen a la pileta.
    local function salpicar()
        for i = 0, 1 do
            local gota = P_SpawnMobj(0, 0, 108*FRACUNIT, MT_FONO_GOTA)
            local giro = leveltime*13*ANG2 + i*ANGLE_180
            local fuerza = 1 + leveltime/2 % 3

            gota.scale = 2*FRACUNIT
            gota.momx = fuerza*cos(giro)
            gota.momy = fuerza*sin(giro)
            gota.momz = (10 - fuerza)*FRACUNIT
        end
    end

    -- El sitio libre mas comodo: cerca del ave y lejos del nino.
    local function sitioLibre(ave, nino)
        local mejor, menos = nil, 0

        for i, sitio in ipairs(sitios) do
            local x, y = sitio[1]*FRACUNIT, sitio[2]*FRACUNIT
            local libre = lejania(x, y, nino) > LEJOS

            for _, otro in ipairs(animales) do
                if otro.sitio == i then libre = false end
            end

            local costo = lejania(x, y, ave) - lejania(x, y, nino)/2
            if libre and (mejor == nil or costo < menos) then
                mejor, menos = i, costo
            end
        end
        return mejor
    end

    -- Un punto de pasto en esa direccion; prueba hacia los lados.
    local function pasto(animal, rumbo, largo)
        for _, giro in ipairs({0, ANGLE_45, -ANGLE_45, ANGLE_90,
            -ANGLE_90, ANGLE_180}) do
            local libre = true

            -- Todo el trayecto va por el pasto, no solo la llegada.
            for paso = 1, 8 do
                local x = animal.x + largo*paso/8*cos(rumbo + giro)
                local y = animal.y + largo*paso/8*sin(rumbo + giro)

                if R_PointInSubsector(x, y).sector.tag ~= 500 then
                    libre = false
                end
            end
            if libre then
                return animal.x + largo*cos(rumbo + giro),
                    animal.y + largo*sin(rumbo + giro)
            end
        end
        return nil
    end

    -- Prepara el viaje; "susto" dice si arranca o solo pasea.
    local function partir(animal, i, nino, susto)
        local x, y, total, alto

        if animal.casa == nil then
            local sitio = sitioLibre(animal, nino)
            if sitio == nil then return end

            animal.sitio = sitio
            x, y = sitios[sitio][1]*FRACUNIT, sitios[sitio][2]*FRACUNIT
            alto = lejania(x, y, animal)/FRACUNIT
            total, alto = 40 + alto/20, 160 + alto/10
        elseif susto then
            x, y = pasto(animal,
                R_PointToAngle2(nino.x, nino.y, animal.x, animal.y), 320)
            total = 36
        else
            -- De paseo da una vuelta corta, o vuelve si quedo lejos.
            local cx, cy = animal.casa[2]*FRACUNIT, animal.casa[3]*FRACUNIT
            local rumbo = (leveltime + i*77)*ANG2

            if lejania(cx, cy, animal) > 256*FRACUNIT then
                rumbo = R_PointToAngle2(animal.x, animal.y, cx, cy)
            end
            x, y = pasto(animal, rumbo, 128)
            total = 48
        end

        if x == nil then return end
        animal.viaje = {x = x, y = y, z = suelo(x, y), tic = 0,
            total = total, alto = alto}
        animal.mo.angle = R_PointToAngle2(animal.x, animal.y, x, y)
    end

    local function avanzar(animal)
        local v = animal.viaje
        v.tic = v.tic + 1

        local parte = v.tic*FRACUNIT/v.total
        local x = animal.x + FixedMul(v.x - animal.x, parte)
        local y = animal.y + FixedMul(v.y - animal.y, parte)
        local z

        if v.alto ~= nil then                       -- vuela
            z = animal.z + FixedMul(v.z - animal.z, parte)
                + 4*v.alto*FixedMul(parte, FRACUNIT - parte)
        else                                        -- va a saltitos
            z = suelo(x, y) + 14*abs(sin(v.tic*ANG1*15))
        end

        if v.tic >= v.total then
            x, y, z = v.x, v.y, v.z
            animal.x, animal.y, animal.z, animal.viaje = x, y, z, nil
        end
        P_MoveOrigin(animal.mo, x, y, z)
    end

    addHook("ThinkFrame", function()
        local player = consoleplayer
        if gamemap ~= fonoIsla.mapa or player == nil
        or player.mo == nil or player.mo.valid ~= true then
            return
        end

        if leveltime % 2 == 0 then salpicar() end

        for i, mariposa in ipairs(mariposas) do
            revolotear(mariposa, i, player.mo)
        end

        for i, animal in ipairs(animales) do
            if animal.viaje == nil then
                local cerca = lejania(animal.x, animal.y, player.mo) < SUSTO

                -- Las aves pasean de a una; los demas, mas seguido.
                local pausa = animal.casa and 160 or #animales*70
                if cerca or (leveltime + i*70) % pausa == 0 then
                    partir(animal, i, player.mo, cerca)
                end
            end

            -- Quieto muestra el primer cuadro; en viaje, los otros tres.
            if animal.viaje ~= nil then
                avanzar(animal)
                animal.mo.frame = 1 + leveltime/3 % 3
            else
                animal.mo.frame = A
            end
        end
    end)
end
-- === FIN VIDA DE LA ISLA ===

-- === JUNIO SONIC ===
-- Las mecanicas del mod Junio Sonic 1.3 (Open Assets), adaptadas para
-- ninos: Peelout (Lach), Dash Mode (Wolfy, Iceman404 y MotdSpork), y
-- bolita y Bullet Dash (Tatsuru y MotdSpork).
do
    freeslot("sfx_plchrg", "sfx_plrles", "sfx_tcurl", "sfx_spnwnd",
        "sfx_tdash")
    sfxinfo[sfx_plchrg].caption = "Peelout"
    sfxinfo[sfx_plrles].caption = "Peelout"
    sfxinfo[sfx_tcurl].caption = "Bolita"
    sfxinfo[sfx_spnwnd].caption = "Bullet Dash"
    sfxinfo[sfx_tdash].caption = "Bullet Dash"

    -- Cada una se prende y apaga jugando: fonojunio bullet
    local usa = {peelout = true, dash = true, bolita = true, bullet = true}

    local SKIN = "fonojunio"
    -- Aventura, Detectives y Rio: ahi se toca con calma, sin turbo.
    local SIN_TURBO = {[100] = true, [101] = true, [103] = true}
    -- El original llega a 80. Aqui 60, lo mismo que ya corria el thok.
    local TOPE = 60*FRACUNIT
    local RACHA = 3*TICRATE              -- corriendo rapido, enciende el Dash
    local LLENA = 6*TICRATE/5            -- la bala se suelta sola

    -- El motor guarda la velocidad de un mapa a otro: hay que devolverla.
    local function normal(player)
        player.normalspeed = skins[SKIN].normalspeed
        player.jumpfactor = skins[SKIN].jumpfactor
        player.charflags = player.charflags & ~SF_RUNONWATER
    end

    local function puede(player)
        return player.mo ~= nil and player.mo.valid
            and player.mo.skin == SKIN and not SIN_TURBO[gamemap]
            and player.playerstate == PST_LIVE
            and player.powers[pw_carry] == 0
            and not player.exiting and not P_PlayerInPain(player)
    end

    local function polvo(player, fuerza)
        local mo = player.mo

        for i = 0, leveltime % 3 do
            local grano = P_SpawnMobjFromMobj(mo, 0, 0, 0, MT_SPINDUST)

            grano.scale = 2*mo.scale/3
            P_SetObjectMomZ(grano, fuerza/50 + P_RandomKey(4)*FRACUNIT, false)
            P_InstaThrust(grano,
                player.drawangle + P_RandomRange(-30, 30)*ANG1,
                -(fuerza/12 + P_RandomRange(1, 8)*FRACUNIT))
        end
    end

    -- Quieto y con el boton de giro: carga el Peelout, no el Spindash.
    addHook("SpinSpecial", function(player)
        if not puede(player) or not usa.peelout then return end

        local mo = player.mo
        local cuesta = mo.standingslope

        if (player.pflags & (PF_SPINDOWN|PF_SPINNING|PF_SLIDING
            |PF_FULLSTASIS)) ~= 0
        or player.speed >= 5*mo.scale or mo.momz ~= 0
        or not P_IsObjectOnGround(mo)
        or cuesta ~= nil and abs(cuesta.zdelta) >= FRACUNIT/2 then
            return
        end

        mo.momx, mo.momy = player.cmomx, player.cmomy
        player.junio_carga = player.mindash
        S_StartSound(mo, sfx_plchrg)
        return true
    end)

    local function peelout(player)
        local mo = player.mo
        local carga = player.junio_carga

        if (player.pflags & (PF_SPINNING|PF_SLIDING|PF_FULLSTASIS)) ~= 0
        or not P_IsObjectOnGround(mo) then
            player.junio_carga = nil
            return
        end

        if (player.pflags & PF_SPINDOWN) == 0 then       -- solto: a correr
            player.junio_carga = nil
            player.normalspeed = max(player.normalspeed, carga)
            -- Con la carga llena parte altiro en Dash Mode.
            if carga >= TOPE then player.junio_racha = RACHA end
            P_InstaThrust(mo, mo.angle, FixedMul(carga, mo.scale))
            S_StartSound(mo, sfx_plrles)
            return
        end

        if (player.cmd.buttons & BT_JUMP) ~= 0 then      -- cambia a Spindash
            player.junio_carga = nil
            player.pflags = player.pflags
                | PF_JUMPDOWN|PF_STARTDASH|PF_SPINNING
            player.dashspeed = min(carga, player.maxdash)
            mo.state = S_PLAY_SPINDASH
            S_StartSound(mo, sfx_spndsh)
            return
        end

        if carga < TOPE then
            carga = min(carga + FRACUNIT, TOPE)
            player.junio_carga = carga
            if carga == TOPE then S_StartSound(mo, sfx_cdfm40) end
        end

        -- Las piernas van cada vez mas rapido segun la carga.
        local estado = S_PLAY_WALK
        if carga == TOPE then
            estado = S_PLAY_DASH
        elseif carga >= TOPE/2 then
            estado = S_PLAY_RUN
        end
        if mo.state ~= estado then mo.state = estado end
        mo.tics = min(mo.tics, 2)

        mo.angle = player.cmd.angleturn << 16
        player.drawangle = mo.angle
        player.pflags = player.pflags | PF_FULLSTASIS
        mo.reactiontime = 1
        polvo(player, carga)
    end

    -- Correr rapido tres segundos enciende el Dash Mode; frenar lo apaga.
    local function dash(player)
        local mo = player.mo
        local base = skins[SKIN].normalspeed
        local racha = player.junio_racha or 0
        local enSuelo = P_IsObjectOnGround(mo)

        if FixedDiv(player.speed, mo.scale) >= base - 5*FRACUNIT then
            racha = min(racha + 1, RACHA + 3)
            if racha == RACHA then S_StartSound(mo, sfx_s3ka2) end
        elseif enSuelo and (player.pflags & PF_SPINNING) == 0 then
            racha = max(racha - 3, 0)
        end
        player.junio_racha = racha

        if racha < RACHA then
            normal(player)
            if mo.state == S_PLAY_DASH then mo.state = S_PLAY_RUN end
            return
        end

        player.normalspeed = min(max(player.normalspeed, base)
            + FRACUNIT/5, TOPE)
        -- Con turbo salta un cuarto mas alto, de a poco.
        player.jumpfactor = min(player.jumpfactor + FRACUNIT/300,
            5*skins[SKIN].jumpfactor/4)
        player.charflags = player.charflags | SF_RUNONWATER
        P_SpawnGhostMobj(mo).fuse = 2

        if enSuelo and (player.pflags & (PF_SPINNING|PF_JUMPED)) == 0 then
            if mo.state ~= S_PLAY_DASH then mo.state = S_PLAY_DASH end
            polvo(player, 26*FRACUNIT)
        end
    end

    -- Al caer sin haber saltado, salto o giro lo hacen bolita una vez.
    local function bolita(player)
        local mo = player.mo
        local aprieta = (player.cmd.buttons & (BT_JUMP|BT_SPIN)) ~= 0

        if P_IsObjectOnGround(mo) then
            player.junio_suelto = false
        elseif not aprieta then
            player.junio_suelto = true
        elseif player.junio_suelto
        and (player.pflags
            & (PF_JUMPED|PF_SPINNING|PF_THOKKED|PF_FULLSTASIS)) == 0 then
            player.junio_suelto = false
            player.pflags = player.pflags | PF_JUMPED|PF_THOKKED
            mo.state = S_PLAY_JUMP
            S_StartSound(mo, sfx_tcurl)
        end
    end

    -- Bullet Dash: segundo salto mantenido en el aire. Flota girando,
    -- adelante y atras apuntan arriba y abajo, y al soltar sale disparado.
    addHook("AbilitySpecial", function(player)
        if not puede(player) or not usa.bullet
        or (player.pflags & (PF_THOKKED|PF_SHIELDABILITY)) ~= 0 then
            return
        end

        player.pflags = player.pflags | PF_THOKKED
        player.junio_bala = {fuerza = 0, tics = 0, mira = 0}
        S_StartSound(player.mo, sfx_spnwnd)
        return true
    end)

    local function soltarBala(player, bala)
        local mo = player.mo

        -- Un toque corto es el impulso de siempre.
        if bala.tics < 6 then
            P_InstaThrust(mo, mo.angle, FixedMul(player.actionspd, mo.scale))
            S_StartSound(mo, sfx_thok)
            return
        end

        local fuerza = FixedMul((bala.fuerza + 10)*FRACUNIT, mo.scale)
        if (mo.eflags & MFE_UNDERWATER) ~= 0 then fuerza = fuerza/2 end

        local mira = FixedAngle(bala.mira)
        P_InstaThrust(mo, mo.angle, FixedMul(fuerza, cos(mira)))
        mo.momz = FixedMul(fuerza/2, sin(mira))*P_MobjFlip(mo)
        S_StartSound(mo, sfx_tdash)
        P_SpawnGhostMobj(mo)
    end

    -- Una fila de puntos muestra para donde va a salir.
    local function apuntar(mo, mira)
        for i = 1, 7 do
            local largo = i*14*mo.scale
            local plano = FixedMul(largo, cos(mira))
            local punto = P_SpawnMobj(mo.x + FixedMul(plano, cos(mo.angle)),
                mo.y + FixedMul(plano, sin(mo.angle)),
                mo.z + mo.height/4 + FixedMul(largo, sin(mira))
                *P_MobjFlip(mo), MT_THOK)

            punto.color = mo.color
            punto.scale = mo.scale/2
            punto.frame = punto.frame|FF_TRANS50
            punto.tics = 2
        end
    end

    local function bullet(player)
        local mo, bala = player.mo, player.junio_bala

        if P_IsObjectOnGround(mo) or (player.pflags & PF_FULLSTASIS) ~= 0
        or mo.state == S_PLAY_FALL or mo.state == S_PLAY_SPRING then
            player.junio_bala, player.aiming = nil, 0
            return
        end

        if (player.cmd.buttons & BT_JUMP) == 0 or bala.fuerza >= LLENA then
            player.junio_bala, player.aiming = nil, 0
            soltarBala(player, bala)
            return
        end

        bala.tics = bala.tics + 1
        bala.mira = max(-90*FRACUNIT, min(90*FRACUNIT,
            bala.mira + player.cmd.forwardmove*FRACUNIT/8))
        mo.angle = mo.angle - player.cmd.sidemove*FRACUNIT*32
        player.drawangle = mo.angle
        player.aiming = FixedAngle(bala.mira/2)          -- mueve la camara
        player.pflags = player.pflags & ~PF_SPINNING

        -- Primero frena en el aire y despues carga.
        mo.momz = 0
        local rapidez = FixedHypot(mo.momx, mo.momy)
        if rapidez > 3*mo.scale then
            P_InstaThrust(mo, R_PointToAngle2(0, 0, mo.momx, mo.momy),
                rapidez - (rapidez > 50*mo.scale and 3 or 2)*mo.scale)
        else
            mo.momx, mo.momy = 0, 0
        end
        if rapidez < 36*mo.scale then bala.fuerza = bala.fuerza + 1 end

        -- Gira cada vez mas rapido.
        if mo.state ~= S_PLAY_ROLL then mo.state = S_PLAY_ROLL end
        mo.tics = min(mo.tics, max(1, 4 - bala.fuerza/10))
        apuntar(mo, FixedAngle(bala.mira))
    end

    -- Si le pega a un enemigo o a un monitor, puede hacer otro altiro.
    addHook("MobjDeath", function(golpeado, _, quien)
        if quien == nil or not quien.valid or quien.player == nil
        or not puede(quien.player) or not usa.bullet
        or (golpeado.flags & (MF_ENEMY|MF_MONITOR)) == 0 then
            return
        end
        if quien.player.junio_bala == nil then
            quien.player.pflags = quien.player.pflags & ~PF_THOKKED
        end
    end)

    -- Para decidir que se queda: fonojunio, fonojunio dash, fonojunio tope 80
    COM_AddCommand("fonojunio", function(player, cual, valor)
        cual = string.lower(tostring(cual or ""))

        if usa[cual] ~= nil then
            usa[cual] = not usa[cual]
        elseif cual == "tope" and tonumber(valor) ~= nil then
            TOPE = max(36, min(80, tonumber(valor)))*FRACUNIT
        end

        for _, nombre in ipairs({"peelout", "dash", "bolita", "bullet"}) do
            CONS_Printf(player, nombre .. ": "
                .. (usa[nombre] and "SI" or "NO"))
        end
        CONS_Printf(player, "tope: " .. tostring(TOPE/FRACUNIT))
    end)

    addHook("ThinkFrame", function()
        for player in players.iterate do
            if puede(player) then
                if usa.bolita then bolita(player) end
                if player.junio_bala ~= nil then
                    bullet(player)
                elseif player.junio_carga ~= nil then
                    peelout(player)
                elseif usa.dash then
                    dash(player)
                else
                    player.junio_racha = 0
                    normal(player)
                end
                player.junio_activo = true
            elseif player.junio_activo and player.mo ~= nil then
                normal(player)
                player.junio_carga, player.junio_racha = nil, 0
                if player.junio_bala ~= nil then
                    player.junio_bala, player.aiming = nil, 0
                end
                player.junio_activo = false
            end
        end
    end)
end
-- === FIN JUNIO SONIC ===
