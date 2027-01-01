# Hyakki: menú principal y guardado (diseño)

Estado: **propuesto**, sin programar. Sigue a [personajes y selección](2027-01-01-personajes-design.md), y cambia de ahí la tecla C y la pantalla con la que abre el juego.

## Intención

Pedido del usuario: un menú donde crear una partida nueva, con 4 slots, al estilo de Diablo 2. Hoy se pierde todo al cerrar el juego. Con esto, cada guerrero tiene su historia y da ganas de mejorar su marca.

## Objetivos

- Abrir el juego y seguir con el último guerrero con una sola tecla.
- Crear, jugar y borrar hasta 4 partidas.
- Que ni un corte de luz ni un archivo roto hagan perder las demás partidas.

## Fuera de este ticket

- **Selección de noche**, que es el ticket siguiente.
- Guardar una noche por la mitad: duran 10 minutos y se juegan de una vez.
- Mejoras permanentes, monedas y personajes por desbloquear.
- Ponerle nombre a la partida, pantalla de opciones y guardado en la nube de Steam.

## Qué es un slot

Un slot es **un guerrero con sus récords**. El personaje se elige al crearlo y no cambia; para jugar con otro se usa otro slot.

| Dato | Campo | Cuándo cambia |
|---|---|---|
| Personaje | `character` | al crear el slot |
| Noches jugadas | `nights` | +1 al terminar una noche |
| Noches ganadas | `wins` | +1 al llegar al amanecer |
| Mejor tiempo | `best_time` | si se supera |
| Más bajas en una noche | `best_kills` | si se supera |
| Última vez que se jugó | `played_at` | al empezar una noche |

- Se guarda al crear el slot, al empezar cada noche y al terminarla.
- Una noche **abandonada** desde la pausa o cerrando el juego no cuenta: ni suma ni mejora récords.
- Hasta que exista el jefe (tarea 7) no se puede ganar, así que `wins` queda en 0.

## Recorrido

```
Menú principal ──slot con partida──────────────► Noche ──► Pantalla final
      ▲  └──slot vacío──► Elegir guerrero ──────►  │            │  └─[R]─► otra noche
      │                        │ [Esc]             │ pausa [M]  │ [M]
      └────────────────────────┴───────────────────┴────────────┘
```

## Menú principal

El juego abre acá. Los slots están en el mismo menú, sin una pantalla intermedia.

```
                          H Y A K K I

   ┌────────────┐ ┌────────────┐ ┌────────────┐ ┌────────────┐
   │  (bushi)   │ │ (onmyōji)  │ │            │ │            │
   │   Bushi    │ │  Onmyōji   │ │  New game  │ │  New game  │
   │ Best 08:42 │ │ Best 05:10 │ │            │ │            │
   │ Kills 913  │ │ Kills 377  │ │            │ │            │
   │ Dawns 0/12 │ │ Dawns 0/3  │ │            │ │            │
   └────────────┘ └────────────┘ └────────────┘ └────────────┘

        [A/D] choose    [Enter] play    [Del] delete
                            Quit
```

- Al abrir queda elegido el último slot jugado, así que **Enter es "continuar"**. Si no hay partidas, queda elegido el primero.
- **A/D o flechas:** cambiar. **Enter o Espacio:** jugar o crear. **Mouse:** pasar por encima elige, clic juega o crea.
- "Dawns 0/12" son noches ganadas sobre jugadas.
- El elegido camina en el lugar y se ve a color, igual que en la selección.
- "Quit" es un botón. Esc no cierra el juego, para no salir sin querer.

**Borrar:** Supr pregunta "Delete this warrior? This cannot be undone." con "Keep" elegido de entrada y "Delete" al lado. Esc equivale a "Keep". En un slot vacío, Supr no hace nada.

## Cambios en las otras pantallas

- **Elegir guerrero:** aparece solo al crear una partida. Esc vuelve al menú sin crear nada.
- **Pausa:** "Change warrior [C]" pasa a ser "Main menu [M]", con el aviso "This night will not count".
- **Final:** conserva "Try again [R]", cambia C por "Main menu [M]" y suma "New best time!" o "New best kills!" cuando corresponde. En la primera noche de un slot no se muestran, porque cualquier marca sería récord.

## Archivos

- Un JSON por slot, `slot_1.json` a `slot_4.json`, en la carpeta `saves` del usuario. Si uno se rompe, los otros siguen.
- Cada archivo lleva `version: 1`. Los campos que falten toman su valor inicial, para poder agregar datos después sin romper partidas viejas.
- **Carpeta propia:** se configura el proyecto para guardar en `%APPDATA%\Hyakki` en vez de `%APPDATA%\Godot\app_userdata\Hyakki`. Conviene ahora, porque cambiarla más adelante dejaría las partidas en el lugar viejo.
- **Escritura segura:** se escribe `slot_1.json.tmp`, el archivo anterior pasa a `slot_1.json.bak` y el nuevo toma su lugar. Si al leer falta el principal o está roto, se usa el `.bak`.
- Borrar un slot borra también su `.bak` y su `.tmp`.

## Cuando algo falla

| Caso | Qué pasa |
|---|---|
| El archivo y su copia están rotos | El slot dice "Damaged". No se puede jugar ni se pisa solo; se puede borrar |
| Lo guardó una versión más nueva, o tiene un personaje que no existe | El slot dice "Not supported", con las mismas reglas |
| Números negativos o de otro tipo | Se trata como roto |
| No se pudo escribir (disco lleno, sin permiso) | Aviso "Could not save" en pantalla. Se puede seguir jugando |

## Partes

- `src/save/save_slots.gd` (`SaveSlots`): lee, crea, actualiza y borra slots. Recibe la carpeta al crearse y no conoce las pantallas.
- `src/view/main_menu.gd` (`MainMenu`): muestra los slots y avisa qué se eligió. No toca archivos.
- `src/view/main.gd`: une todo y recuerda el slot en uso.
- La simulación (`src/sim/`) no cambia.

**Los tests nunca usan las partidas reales:** siempre reciben una carpeta temporal, también los que abren el juego completo.

## Enfoques considerados

**Qué guarda un slot**

1. **Un guerrero con sus récords (propuesto).** Es lo más parecido a Diablo 2, y 4 slots alcanzan para los tres personajes. En contra: para cambiar de personaje hay que volver al menú.
2. **Un perfil con los tres personajes adentro.** Conserva "Change warrior" y sirve si varias personas comparten la PC. En contra: casi nadie usaría más de un slot.
3. **Una noche por la mitad.** Obliga a guardar cada enemigo, alma, soldado y el azar, y a mantenerlo en cada cambio del juego. Mucho trabajo para noches de 10 minutos.

**Formato**

1. **JSON (propuesto).** Se puede leer, es fácil de validar y solo contiene datos.
2. **Recursos de Godot (`.tres`).** Menos código, pero al cargar uno se puede ejecutar código metido en el archivo, y las partidas se comparten entre jugadores.

## A criterio de quien programa

Colores, distancias, marco de los slots y animaciones.

## Cómo se comprueba

- **TDD para `SaveSlots`:** crear y volver a leer, récords que suben pero no bajan, borrar sin tocar los otros, cada fila de "Cuando algo falla" y recuperar desde el `.bak`.
- **Con el juego completo en los tests:** slot vacío → elegir → noche → final guarda una sola vez; abandonar no suma.
- **En la ventana real:** teclado y mouse, cerrar y volver a abrir, y borrar con confirmación.

## Commits

1. `add save slots`: `SaveSlots`, la carpeta propia y sus tests.
2. `add main menu`: la pantalla y el borrado.
3. `save nights and records`: unión con la noche, la pausa y el final, más el README.
