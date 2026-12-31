# Comandos de consola

Todos los comandos que registra `Lua/main.lua`. Para jugar no hace falta ninguno: la isla lleva a todas las actividades.

## Para el adulto

| Comando | Qué hace |
|---|---|
| `fonoisla` | Vuelve a la isla |
| `fonomenu` | Abre el menú con todas las actividades (`MAPA0`) |
| `fonosesion <código> <edad>` | Prepara una sesión con un código anónimo |
| `fonoaventura <código> <edad>` | Parte la Aventura Clásica; solo en `MAPA0` |
| `fonotiempo <minutos>` | Cambia el tiempo de juego libre, de 1 a 10 |
| `fonofinjuego` | Termina antes el juego libre |
| `fonoproduccion <1-5> [nota]` | Registra una producción oral pendiente |
| `fono1`, `fono2`, `fono3`, `fono4`, `fono5` | Lo mismo, en corto |
| `fonoproducciondeshacer` | Deshace el último registro oral, cuando el modo lo permite |
| `fonoayuda` | Suma una ayuda a la sesión |
| `fonoreset` | Borra los datos de la sesión actual |

Entrar a la Aventura desde el portal de la isla usa siempre `Demo_001` y edad sin registrar.

## Reportes

| Comando | Qué muestra |
|---|---|
| `fonoresumen` | Resumen de la Aventura |
| `fonoetapa` | Etapa actual y checkpoints |
| `fonoprogreso` | Progreso de la actividad |
| `fonostatus` | Estado de la sesión |
| `fonoreporte` | Reporte descriptivo |
| `fonoparesdetalle` | Cada par y lo que se eligió |
| `fonoproducciones` | Producciones orales registradas |
| `fonojson` | Actividad actual en JSON |
| `fonoultimojson` | Última misión de Detectives |
| `fonorecorridojson` | Rondas del recorrido de Detectives |
| `fonoia` | Datos en texto para trabajarlos fuera del juego |
| `fonocopia` | Cómo copiar los datos |

## Actividades sueltas

Se usan en `MAPA0`.

| Actividad | Con dos dibujos | De a un dibujo |
|---|---|---|
| Sílaba MA | `fonoma2` | `fonoma` |
| Sílaba PA | `fonopa2` | `fonopa` |
| Sílaba BA | `fonoba2` | `fonoba` |
| Animales | `fonovocab2` | `fonovocab` |
| Comidas | `fonocomida2` | `fonocomida` |
| Transportes | `fonotransporte2` | `fonotransporte` |

## Ayuda dentro del juego

`fonodemo`, `fonocomandos`, `fonoaventuraayuda`, `fonoevaluacion`, `fonoayuda2`, `fononiveles`, `fonovocabniveles`, `fonoparesayuda`, `fonoparesvocab`, `fonoparesniveles`.

`fonocomandos` todavía no incluye los comandos más nuevos.

## Desarrollo

| Uso | Comandos |
|---|---|
| Personaje | `fonojunio` (muestra el estado), `fonojunio peelout`, `fonojunio dash`, `fonojunio tope 80` |
| Estado de los mapas | `fonopuertaestado`, `fonocarreraestado`, `fonorio` |
| Dibujos y HUD | `fonogaleria`, `fonosprites`, `fonospritecheck`, `fonohudtest` |
| Juego libre corto | `fonojuegotest <segundos>` |
| Registro manual | `fonocorrect`, `fonoerror`, `fonopalabra` |
| Bancos de palabras | `fonolista`, `fonovocablista` |

## Modos antiguos

Siguen en el código, pero no son parte del recorrido actual ni se revisan jugando en cada versión.

`fonokids`, `fonoquiz`, `fonoquizsi`, `fonoquizno`, `fonoquizpregunta`, `fonoobj`, `fonoobjetosdemo`, `fononivel1`, `fononivel1auto`, `fononivel1seq`, `fonodemoma`, `fonodemovocab`, `fonodemovocab2`, `fonoparesma`, `fonodemopares`, `fonodemopa2`, `fonodemoba2`, `fonosala`, `fonosala1`, `fonosala2`, `fonosala3`, `fonosalademo`, `fonosalalimpia`.
