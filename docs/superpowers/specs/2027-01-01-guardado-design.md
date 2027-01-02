# Hyakki: menú principal y guardado (diseño)

Estado: **aprobado e implementado** el 2027-01-01, con los ajustes del final. Sigue a [personajes y selección](2027-01-01-personajes-design.md), y cambia de ahí la pantalla con la que abre el juego.

## Intención

Pedido del usuario: un menú donde crear una partida nueva, con 4 slots, al estilo de Diablo 2. Hoy se pierde todo al cerrar el juego. Con esto, cada sesión conserva el progreso de los tres guerreros y da ganas de mejorar cada marca.

## Objetivos

- Abrir el juego y seguir con la última sesión con una sola tecla.
- Cambiar de guerrero dentro de la sesión cuando se quiera, sin perder nada.
- Crear, jugar y borrar hasta 4 sesiones.
- Que ni un corte de luz ni un archivo roto hagan perder las demás partidas.

## Fuera de este ticket

- **Selección de noche**, que es el ticket siguiente.
- Guardar una noche por la mitad: duran 10 minutos y se juegan de una vez.
- Mejoras permanentes, monedas y personajes por desbloquear.
- Ponerle nombre a la sesión, pantalla de opciones y guardado en la nube de Steam.

## Qué es un slot

Decisión del usuario: un slot guarda **la sesión, no el personaje**. Adentro están los tres guerreros, se cambia entre ellos libremente y **cada uno tiene su propio progreso**.

De la sesión:

| Dato | Campo | Cuándo cambia |
|---|---|---|
| Último guerrero usado | `last_character` | al empezar una noche |
| Última vez que se jugó | `played_at` | al crear la sesión y al empezar una noche |

De cada guerrero, por separado, en `characters`:

| Dato | Campo | Cuándo cambia |
|---|---|---|
| Noches jugadas | `nights` | +1 al terminar una noche con él |
| Noches ganadas | `wins` | +1 al llegar al amanecer |
| Mejor tiempo | `best_time` | si se supera |
| Más bajas en una noche | `best_kills` | si se supera |

- El progreso son estos récords: las cartas y los niveles siguen siendo de cada noche. Si más adelante hay mejoras permanentes, también irán por guerrero.
- Se guarda al crear la sesión, al empezar cada noche y al terminarla.
- Una noche **abandonada** desde la pausa o cerrando el juego no cuenta: ni suma ni mejora récords.
- Hasta que exista el jefe (tarea 7) no se puede ganar, así que `wins` queda en 0.

## Recorrido

```
Menú principal ──slot──► Elegir guerrero ──► Noche ──► Pantalla final
      ▲                    │ [Esc]   ▲         │          │   │  └─[R]─► otra noche
      └────────────────────┘         │         │ pausa    │   │        con el mismo
                                     └──[C]────┴──────────┘   │
      ▲                                        │              │
      └───────────────────[M]──────────────────┴──────────────┘
```

Un slot con sesión y uno vacío siguen el mismo camino; el vacío crea la sesión al entrar.

## Menú principal

El juego abre acá. Los slots están en el mismo menú, sin una pantalla intermedia.

```
                          H Y A K K I

   ┌────────────┐ ┌────────────┐ ┌────────────┐ ┌────────────┐
   │   Slot 1   │ │   Slot 2   │ │   Slot 3   │ │   Slot 4   │
   │ (b)(o)(t)  │ │ (b)(o)(t)  │ │            │ │            │
   │            │ │            │ │  New game  │ │  New game  │
   │ Nights 15  │ │ Nights 3   │ │            │ │            │
   │ Dawns 0    │ │ Dawns 0    │ │            │ │            │
   └────────────┘ └────────────┘ └────────────┘ └────────────┘

        [A/D] choose    [Enter] play    [Del] delete
                [Delete]      [Quit]
```

- Al abrir queda elegido el último slot jugado, así que **Enter es "continuar"**: lleva a elegir guerrero con el último ya elegido, y otro Enter empieza la noche. Si no hay sesiones, queda elegido el primero.
- **A/D o flechas:** cambiar. **Enter o Espacio:** jugar o crear. **Mouse:** pasar por encima elige, clic juega o crea.
- Cada slot muestra a los tres guerreros: a color los que ya jugaron una noche, apagados los demás. "Nights" y "Dawns" suman a los tres.
- En el slot elegido caminan en el lugar.
- "Quit" es un botón. Esc no cierra el juego, para no salir sin querer.

**Borrar:** Supr pregunta "Delete this game and its three warriors? This cannot be undone." con "Keep" elegido de entrada y "Delete" al lado. Esc equivale a "Keep". En un slot vacío, Supr no hace nada.

## Cambios en las otras pantallas

- **Elegir guerrero:** debajo de cada uno aparece su propio progreso, por ejemplo "Best 08:42   Kills 913   Dawns 0/12" (ganadas sobre jugadas), o "No nights yet". Queda elegido el último usado en esa sesión. Esc vuelve al menú.
- **Pausa:** conserva "Change warrior [C]" y suma "Main menu [M]", con el aviso "This night will not count" para las dos.
- **Final:** conserva "Try again [R]" y "Change warrior [C]", suma "Main menu [M]" y muestra "New best time!" o "New best kills!" cuando ese guerrero supera su marca. En su primera noche no se muestran, porque cualquier marca sería récord.

## Archivos

- Un JSON por slot, `slot_1.json` a `slot_4.json`, en la carpeta `saves` del usuario. Si uno se rompe, los otros siguen.
- Cada archivo lleva `version: 1`. Los campos que falten toman su valor inicial, para poder agregar datos después sin romper partidas viejas. Un guerrero que no esté en el archivo empieza de cero, así que sumar un cuarto personaje no rompe nada.
- **Carpeta propia:** se configura el proyecto para guardar en `%APPDATA%\Hyakki` en vez de `%APPDATA%\Godot\app_userdata\Hyakki`. Conviene ahora, porque cambiarla más adelante dejaría las partidas en el lugar viejo.
- **Escritura segura:** se escribe `slot_1.json.tmp`, el archivo anterior pasa a `slot_1.json.bak` y el nuevo toma su lugar. Si al leer falta el principal o está roto, se usa el `.bak`.
- Borrar un slot borra también su `.bak` y su `.tmp`.

## Cuando algo falla

| Caso | Qué pasa |
|---|---|
| El archivo y su copia están rotos | El slot dice "Damaged". No se puede jugar ni se pisa solo; se puede borrar |
| Lo guardó una versión más nueva del juego | El slot dice "Not supported", con las mismas reglas |
| Números negativos o de otro tipo | Se trata como roto |
| No se pudo escribir (disco lleno, sin permiso) | Aviso "Could not save" en pantalla. Se puede seguir jugando |

## Partes

- `src/save/save_slots.gd` (`SaveSlots`): lee, crea, actualiza y borra slots. Recibe la carpeta al crearse y no conoce las pantallas.
- `src/view/main_menu.gd` (`MainMenu`): muestra los slots y avisa qué se eligió. No toca archivos.
- `src/view/character_select.gd`: recibe el progreso de los tres y lo muestra.
- `src/view/main.gd`: une todo y recuerda el slot en uso.
- La simulación (`src/sim/`) no cambia.

**Los tests nunca usan las partidas reales:** siempre reciben una carpeta temporal, también los que abren el juego completo.

## Enfoques considerados

**Qué guarda un slot**

1. **La sesión con los tres guerreros (elegido por el usuario).** Se cambia de personaje sin salir ni gastar otro slot, y el progreso de cada uno no se mezcla. Los 4 slots sirven para empezar de cero o para varias personas en la misma PC.
2. **Un guerrero por slot.** Era la propuesta inicial, más parecida a Diablo 2. En contra: para cambiar de personaje había que volver al menú y usar otro slot.
3. **Una noche por la mitad.** Obliga a guardar cada enemigo, alma, soldado y el azar, y a mantenerlo en cada cambio del juego. Mucho trabajo para noches de 10 minutos.

**Formato**

1. **JSON (propuesto).** Se puede leer, es fácil de validar y solo contiene datos.
2. **Recursos de Godot (`.tres`).** Menos código, pero al cargar uno se puede ejecutar código metido en el archivo, y las partidas se comparten entre jugadores.

## A criterio de quien programa

Colores, distancias, marco de los slots y animaciones.

## Cómo se comprueba

- **TDD para `SaveSlots`:** crear y volver a leer, récords que suben pero no bajan, que una noche con un guerrero no toque el progreso de los otros, borrar sin tocar los otros, cada fila de "Cuando algo falla" y recuperar desde el `.bak`.
- **Con el juego completo en los tests:** slot vacío → elegir → noche → final guarda una sola vez; cambiar de guerrero sigue en la misma sesión; abandonar no suma.
- **En la ventana real:** teclado y mouse, cerrar y volver a abrir, y borrar con confirmación.

## Commits

1. `add save slots`: `SaveSlots`, la carpeta propia y sus tests.
2. `add main menu`: la pantalla y el borrado.
3. `save progress per warrior`: unión con la selección, la noche, la pausa y el final, más el README.

## Ajustes al implementarlo

- **"Delete" también es un botón**, para poder borrar solo con el mouse. Queda apagado en un slot vacío.
- **Al volver al menú queda elegido el slot que se acaba de abrir**, no el último jugado. El último jugado se usa solo al abrir el juego.
- **El cursor quieto no elige nada.** Si una pantalla se abría debajo del mouse, cambiaba la selección y Enter dejaba de ser "continuar".
