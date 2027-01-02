# Hyakki: la primera noche Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Una noche jugable de 10 minutos de un survivors Sengoku con tres caminos de mejora (Bushi, Onmyōdō, Ejército) y jefe final.

**Architecture:** `src/sim/` calcula la batalla con objetos `RefCounted`, sin nodos, avanzando con `Battle.tick()`. `src/view/` lee ese estado y lo dibuja; nunca lo modifica salvo con `tick()`, `choose()` y `toggle_order()`. Las búsquedas de vecinos usan `SpatialGrid`, no la física de Godot.

**Tech Stack:** Godot 4.8 estable (GDScript), Git. Sin addons.

**Spec:** `docs/superpowers/specs/2026-12-30-hyakki-primera-noche-design.md`

## Global Constraints

- Cada función y cada test lleva arriba una descripción `##` breve, en inglés (lo exige `tests/test_docs.gd`)
- Godot: `D:\Godot\Godot_v4.8-stable_win64_console.exe`; se puede cambiar con la variable `GODOT`.
- Pantalla 640×360, escalado entero, filtro de textura "nearest", render Compatibility.
- Los números salen de las tablas de la spec y viven solo en `src/data/`.
- Código y textos del juego en inglés. Todo texto visible pasa por `tr()`, con el inglés como clave; las traducciones quedan para después.
- **TDD:** en `src/sim/` y `src/data/` no se escribe código sin un test que falle primero.
- La raíz del proyecto es el repo `Hyakki`. **El usuario revisa el diff y hace él mismo stage, commit y push.** Quien ejecuta el plan completa una tarea entera, deja los cambios sin commitear y frena: no empieza la siguiente hasta que el usuario la revise y dé el ok o pida cambios.
- Assets: `E:\proyectos\Games\Assets\Ninja Adventure - Asset Pack.zip`. Se copia a `assets/` solo lo que lista la spec, conservando las rutas del pack.
- Nada de assets, textos ni código de Blood of Rome, Halls of Torment o Total War. Todo asset externo se anota en `assets/CREDITS.md`.
- Máximo 300 enemigos vivos.
- Todo azar usa `Battle.rng`, con semilla.
- Se versionan los `.uid` y `.import`; se ignora `.godot/`.

## Review Focus

1. Subir varios niveles de golpe: una elección por nivel, sin perder experiencia (Tarea 3).
2. Sin mejoras disponibles: cura 20 y sigue, nunca un menú vacío que trabe la partida (Tarea 3).
3. Un tirón o alt-tab con un `delta` enorme: nadie se teletransporta ni muere de golpe (Tarea 2).
4. Poderes o arqueros sin enemigos a su alcance: no fallan ni gastan la espera (Tareas 5 y 6).
5. Samurái y jefe mueren en el mismo paso: es derrota (Tarea 7).

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `test.cmd`, `tests/run_tests.gd`, `tests/test_case.gd` | Ejecutar tests |
| `src/sim/spatial_grid.gd` | Vecinos por cercanía |
| `src/sim/unit.gd` | Estado de cualquier combatiente |
| `src/sim/battle.gd` | Orden de cada paso, samurái, contacto, resultado |
| `src/sim/spawner.gd` | Oleadas y reubicación |
| `src/sim/progression.gd` | Experiencia, rangos y ofertas |
| `src/sim/powers.gd` | Ofuda, kitsunebi, raijin |
| `src/sim/army.gd` | Soldados y órdenes |
| `src/sim/boss.gd` | Golpe de Shuten-dōji |
| `src/data/hero.gd`, `enemies.gd`, `waves.gd`, `allies.gd`, `upgrades.gd` | Tablas de la spec |
| `src/view/` | Escena, HUD, menús, sprites, sonido |
| `assets/`, `assets/CREDITS.md` | Arte y sonido usados, con su origen |
| `tools/simulate.gd` | Noches automáticas para equilibrar |

---

### Task 1: Proyecto, tests y grilla

**Files:**
- Modify: `.gitignore`
- Create: `project.godot`, `.gitattributes`, `test.cmd`, `tests/test_case.gd`, `tests/run_tests.gd`, `src/sim/spatial_grid.gd`
- Test: `tests/test_spatial_grid.gd`

**Interfaces:**
- Produces: `TestCase.eq(got, want, msg := "")`, `TestCase.near(got: float, want: float, msg := "")` (tolerancia 0.001), `TestCase.ok(cond: bool, msg := "")`
- Produces: `SpatialGrid.clear()`, `insert(unit, position: Vector2)`, `query(position: Vector2, radius: float) -> Array` (distancia ≤ radio)

- [x] **Step 1:** Agregar `build/` al `.gitignore` existente. Crear `.gitattributes` con `* text=auto eol=lf` y `*.cmd text eol=crlf`; `project.godot` con las restricciones globales de pantalla.
- [x] **Step 2:** Crear `TestCase` y `run_tests.gd` (`extends SceneTree`). El ejecutor instancia cada `tests/test_*.gd` salvo `test_case.gd`, usa una instancia nueva por método `test_*` y termina con `N tests, M failed`. Sale con 1 si algo falla, si un archivo no compila, si un test no hace comprobaciones o si no hay tests.
- [x] **Step 3:** Crear `test.cmd`. Un error de GDScript corta el método sin cambiar el código de salida, por eso busca el texto:

```bat
@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=D:\Godot\Godot_v4.8-stable_win64_console.exe"
set "LOG=%TEMP%\hyakki-tests-%RANDOM%.log"
"%GODOT%" --headless --path . --import >nul 2>&1
"%GODOT%" --headless --path . -s res://tests/run_tests.gd >"%LOG%" 2>&1
set "RC=%ERRORLEVEL%"
type "%LOG%"
findstr /c:"SCRIPT ERROR" "%LOG%" >nul && set "RC=1"
del "%LOG%"
exit /b %RC%
```

- [x] **Step 4: Escribir los tests de la grilla**

```gdscript
extends TestCase

func _unit(p: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = p
	return n

func test_finds_only_units_in_radius() -> void:
	var g := SpatialGrid.new()
	var a := _unit(Vector2(10, 0))
	var b := _unit(Vector2(31, 0))
	g.insert(a, a.position)
	g.insert(b, b.position)
	eq(g.query(Vector2.ZERO, 30.0), [a])
	a.free()
	b.free()

func test_works_across_negative_cells() -> void:
	var g := SpatialGrid.new()
	var a := _unit(Vector2(-5, -5))
	g.insert(a, a.position)
	eq(g.query(Vector2(5, 5), 20.0), [a])
	a.free()

func test_clear_empties() -> void:
	var g := SpatialGrid.new()
	var a := _unit(Vector2.ZERO)
	g.insert(a, a.position)
	g.clear()
	eq(g.query(Vector2.ZERO, 50.0), [])
	a.free()
```

- [x] **Step 5:** Correr `.\test.cmd`. Esperado: falla porque `SpatialGrid` no existe.
- [x] **Step 6:** Implementar `SpatialGrid` con un diccionario `Vector2i -> Array` y celdas de 32 px.
- [x] **Step 7:** Correr `.\test.cmd`. Esperado: `3 tests, 0 failed`.
- [x] **Step 8:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add project, test runner and spatial grid".

### Task 2: Samurái, katana y enemigos

**Files:**
- Create: `src/sim/unit.gd`, `src/sim/battle.gd`, `src/sim/spawner.gd`, `src/data/enemies.gd`, `src/data/hero.gd`, `src/data/waves.gd`
- Test: `tests/test_unit.gd`, `tests/test_battle.gd`, `tests/test_spawner.gd`

**Interfaces:**
- Consumes: `SpatialGrid`
- Produces: `Unit` con `kind: StringName, position: Vector2, radius: float, hp: float, max_hp: float, speed: float, damage: float, cooldown: float, reach: float, xp: int, cd_left: float`; `is_alive() -> bool`; `hurt(amount: float) -> bool` (verdadero solo en el golpe que mata)
- Produces: `Enemies.DATA: Dictionary`, `Enemies.make(kind: StringName, position: Vector2) -> Unit`
- Produces: `Hero.make() -> Unit`, `Hero.KATANA_ARC: float`
- Produces: `Battle.new(seed: int)`, `tick(delta: float, move: Vector2) -> void`, `nearest_enemy(from: Vector2, radius: float) -> Unit`, `damage_enemy(enemy: Unit, amount: float) -> void`
- Produces: en `Battle`: `hero: Unit`, `enemies: Array[Unit]`, `souls: Array[Dictionary]` (`{position, xp}`), `grid`, `rng`, `time: float`, `kills: int`, `outcome: Outcome` (`RUNNING, WON, LOST`), `spawning: bool`, `events: Array[Dictionary]` (`{type: StringName, position: Vector2, ...}`, se vacía al empezar cada paso)
- Produces: `Spawner.rate_at(time: float) -> float`, `Spawner.kinds_at(time: float) -> Array[StringName]`, `Spawner.tick(battle: Battle, delta: float) -> void`

- [x] **Step 1: Escribir los tests.** Cada uno arma `Battle.new(1)` con `spawning = false`, salvo los de `Spawner`.

| Test | Comprobaciones |
|---|---|
| `test_hero_moves_at_speed` | 20 pasos de 0.05 con `move=(1,0)` → `x` = 80 |
| `test_diagonal_is_not_faster` | `move=(1,1)`, un paso de 0.05 → distancia 4 |
| `test_huge_delta_is_clamped` | `tick(5.0, (1,0))` → `x` = 4 y `time` = 0.05 |
| `test_katana_hits_inside_arc_only` | `chochin` en (30,0) y (−30,0) → tras un paso muere uno solo |
| `test_katana_waits_cooldown` | `oni` en (30,0): 160 → 150 tras el primer paso; sigue en 150 a 0,9 s; 140 a 1,05 s |
| `test_kill_drops_soul_once` | dos `damage_enemy(e, 99)` al mismo → `kills` = 1, `souls.size()` = 1 |
| `test_contact_damage_every_08s` | `oni` encima del samurái: vida 82 tras un paso; 82 a 0,7 s; 64 a 0,85 s |
| `test_overlapping_enemies_separate` | dos `oni` en el mismo punto, lejos: a 1 s su distancia es > 1 |
| `test_death_is_lost_and_freezes` | `hero.hp = 1` con un `oni` encima → `LOST`; otro `tick` no cambia `time` |
| `test_same_seed_same_night` | dos batallas con semilla 7 y 30 s de oleadas: mismas posiciones |
| `test_rates` | `rate_at` en 0, 120, 240, 360, 480 → 1.0, 2.0, 3.0, 4.5, 6.0 |
| `test_kinds_unlock` | en 119: solo `chochin`; en 300: los cuatro comunes |
| `test_cap_300` | con 300 vivos, un segundo más de oleadas deja 300 |
| `test_spawn_distance_and_relocation` | nacen a 380 (±0.01); uno a 601 vuelve a 380 |

- [x] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los tests nuevos.
- [x] **Step 3:** Implementar `Unit` y `Enemies` con la tabla de la spec. Radios: comunes 6, `oni` 14, `shuten` 20, samurái 6.
- [x] **Step 4:** Implementar `Battle`. `delta` se limita a 0.05. Orden del paso: vaciar eventos, tiempo, oleadas, mover samurái, rearmar grilla, mover enemigos hacia el samurái con separación, rearmar grilla, katana, contacto, quitar muertos, resultado. Si dos unidades coinciden exactamente, se separan en una dirección al azar de `rng`.
- [x] **Step 5:** Implementar `Spawner` acumulando fracciones de aparición y eligiendo tipo por peso.
- [x] **Step 6:** Correr `.\test.cmd`. Esperado: `20 tests, 0 failed`.
- [x] **Step 7:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add battle core with hero, katana and waves".

### Task 3: Experiencia y mejoras Bushi

**Files:**
- Create: `src/sim/progression.gd`, `src/data/upgrades.gd`
- Modify: `src/sim/battle.gd`
- Test: `tests/test_progression.gd`

**Interfaces:**
- Consumes: `Battle.souls`, `Battle.rng`, `Battle.hero`
- Produces: `Upgrades.DATA`: `id -> {name, path, max, requires: Dictionary, text}`, con `path` en `&"bushi" | &"onmyodo" | &"army"`
- Produces: `Progression` con `level: int` (empieza en 1), `xp: int`, `ranks: Dictionary`; `xp_needed(level: int) -> int`; `rank(id: StringName) -> int`; `path_ranks(path: StringName) -> int`; `offer(rng: RandomNumberGenerator, catalog: Dictionary) -> Array[StringName]`
- Produces: `Battle.progression`, `Battle.pending: Array[StringName]`, `Battle.choose(id: StringName) -> void`. Mientras `pending` no esté vacío, `tick` no hace nada.

- [x] **Step 1: Escribir los tests**

| Test | Comprobaciones |
|---|---|
| `test_xp_curve` | `xp_needed` 1, 2, 10 → 5, 13, 77 |
| `test_soul_pickup_radius` | alma a 39 px se recoge; a 41 px, no |
| `test_level_up_pauses` | con 5 de experiencia: `level` 2, `pending` con 3 ids distintos, `time` quieto hasta `choose` |
| `test_two_levels_at_once` | 18 de experiencia: elegir dos veces, `level` 3, `xp` 0 |
| `test_maxed_not_offered` | `edge` en 5: no aparece en 200 ofertas |
| `test_requirement_blocks` | catálogo de prueba con `requires`: no aparece hasta cumplirlo |
| `test_weight_favours_path` | catálogo de prueba, una mejora por camino y otra extra; con 3 rangos en uno, 2000 sorteos: su mejora sale primera más que las otras |
| `test_empty_pool_heals` | todo al máximo, vida 50 → sube de nivel, vida 70, `pending` vacío |
| `test_choose_rejects_unoffered` | `choose(&"nada")` no cambia rangos ni `pending` |
| `test_bushi_effects` | `edge` 2 → daño 14; `iai` 2 → espera 0.8; `step` 1 → velocidad 86.4; `hara` 1 con vida 50 → 70 de 120 |

- [x] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los nuevos.
- [x] **Step 3:** Implementar `Progression` y las cuatro mejoras Bushi. Los porcentajes se suman sobre el valor base. El sorteo es ponderado y sin reposición.
- [x] **Step 4:** Correr `.\test.cmd`. Esperado: `31 tests, 0 failed`.
- [x] **Step 5:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add experience and bushi upgrades".

### Task 4: Primera versión jugable, con sprites

**Files:**
- Create: `assets/CREDITS.md`, `src/view/sprites.gd`, `src/view/main.tscn`, `src/view/main.gd`, `src/view/battle_view.gd`, `src/view/hud.gd`, `src/view/upgrade_menu.gd`, `src/view/end_screen.gd`, `run.cmd`
- Modify: `project.godot` (escena principal y acciones de teclado)
- Test: `tests/test_view_smoke.gd`, `tests/test_sprites.gd`

**Interfaces:**
- Consumes: todo lo público de `Battle` y `Progression`
- Produces: `Sprites.frame(kind: StringName, facing: Vector2, time: float) -> Dictionary` (`{texture: Texture2D, region: Rect2}`)
- Produces: `main.gd` con `battle: Battle` y `start(seed: int) -> void`; `BattleView.show_battle(battle: Battle) -> void`; `UpgradeMenu.open(ids: Array[StringName], ranks: Dictionary) -> void` y señal `chosen(id: StringName)`; `EndScreen.open(won: bool, time: float, kills: int) -> void` y señal `restart`

- [x] **Step 1:** Escribir `test_view_smoke.gd`: instanciar `main.tscn`, llamar `start(1)` y comprobar `battle.outcome == RUNNING`; que `UpgradeMenu.open([&"edge", &"iai", &"hara"], {})` muestre 3 botones; y que la señal `chosen` lleve el id del botón pulsado. En `test_sprites.gd`: `hero` y cada id de `Enemies.DATA` dan una textura no nula y una región dentro de ella; mirar a la izquierda y a la derecha da regiones distintas para `kappa`; cada imagen de `assets/` figura en `CREDITS.md`.
- [x] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los nuevos.
- [x] **Step 3:** Copiar los sprites del samurái, los enemigos, el corte, las almas y el piso según la tabla de la spec, y anotarlos en `CREDITS.md`. Implementar `Sprites`; los enemigos sin dirección propia (`oni`, `shuten`) se espejan según hacia dónde miran.
- [x] **Step 4:** Implementar la vista. `main.gd` llama a `tick` en `_physics_process`. `BattleView` dibuja con `_draw()` los sprites ordenados por altura, el corte, destello al recibir daño y números, sobre un piso repetido con detalles que permitan notar el movimiento. La cámara sigue al samurái.
- [x] **Step 5:** Implementar HUD según el boceto de la spec, menú con 1/2/3 y clic, pausa con Esc y al perder el foco, y pantalla final con reinicio.
- [x] **Step 6:** Crear `run.cmd`, que abre el juego con la misma variable `GODOT`.
- [x] **Step 7:** Correr `.\test.cmd`. Esperado: `0 failed`.
- [x] **Step 8:** Abrir `.\run.cmd`, jugar 2 minutos y sacar capturas: moverse, subir de nivel con teclado y con clic, pausar, morir y reiniciar.
- [x] **Step 9:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add playable view with sprites".

**Pausa: el usuario lo juega y opina antes de seguir.**

### Task 5: Camino Onmyōdō

**Files:**
- Create: `src/sim/powers.gd`, `src/data/spells.gd`
- Modify: `src/data/upgrades.gd`, `src/sim/battle.gd`, `src/view/battle_view.gd`
- Test: `tests/test_powers.gd`

**Interfaces:**
- Consumes: `Battle.nearest_enemy`, `Battle.damage_enemy`, `Progression.rank`
- Produces: `Powers.tick(battle: Battle, delta: float) -> void`, `Powers.projectiles: Array[Dictionary]` (`{position, target, damage}`), `Powers.orbit_positions(battle: Battle) -> Array[Vector2]`; eventos `&"bolt"`; `Battle.powers`

- [x] **Step 1: Escribir los tests.** Todos con la katana desactivada (`hero.damage = 0`).

| Test | Comprobaciones |
|---|---|
| `test_nothing_at_rank_zero` | 5 s junto a un `oni`: sigue en 160 |
| `test_ofuda_count_and_damage` | rango 2, un `oni` a 60 px: a 1,5 s perdió 16 |
| `test_ofuda_retargets` | si el objetivo muere en vuelo, sigue hacia otro; sin otro, desaparece |
| `test_kitsunebi_hits_every_half_second` | un `oni` sin moverse sobre la órbita no recibe del mismo fuego más de un golpe cada 0,5 s |
| `test_raijin_area` | rango 1, dos `oni` a 10 px entre sí: ambos pierden 25 |
| `test_seal_scales` | `seal` 2: ofuda hace 10.4 |
| `test_seal_needs_a_power` | `seal` no se ofrece sin poderes; con cualquiera de los tres, sí |
| `test_no_target_keeps_charge` | sin enemigos 10 s no hay errores; al aparecer uno, `raijin` cae en el primer paso |

- [x] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los nuevos.
- [x] **Step 3:** Implementar `Powers` y agregar las cuatro mejoras. El ofuda vuela a 180 px/s y busca hasta 200 px; los fuegos dan una vuelta cada 2 s.
- [x] **Step 4:** Copiar y acreditar los sprites de poderes de la spec; dibujar talismanes, fuegos y rayos.
- [x] **Step 5:** Correr `.\test.cmd`. Esperado: `0 failed`.
- [x] **Step 6:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add onmyodo path".

### Task 6: Camino Ejército

**Files:**
- Create: `src/sim/army.gd`, `src/data/allies.gd`
- Modify: `src/data/upgrades.gd`, `src/sim/battle.gd`, `src/view/battle_view.gd`, `src/view/hud.gd`
- Test: `tests/test_army.gd`

**Interfaces:**
- Consumes: `Unit`, `Battle.nearest_enemy`, `Battle.damage_enemy`, `Progression`
- Produces: `Allies.DATA`; `Army.units: Array[Unit]`, `Army.order: Order` (`ESCORT, CHARGE`), `Army.fallen: Array[Dictionary]` (`{kind, left}`), `Army.recruit(kind: StringName, battle: Battle) -> void`, `Army.tick(battle: Battle, delta: float) -> void`; `Battle.army`, `Battle.toggle_order() -> void`

- [x] **Step 1: Escribir los tests.** Con `hero.damage = 0`.

| Test | Comprobaciones |
|---|---|
| `test_choose_yari_recruits` | elegir `yari` → un soldado con vida 40 |
| `test_samurai_needs_three_yari` | no se ofrece con `yari` 2; con `yari` 3 aparece en 200 ofertas |
| `test_sashimono_needs_a_soldier` | no se ofrece sin soldados; con `yari` o `yumi` 1, sí (`needs_any`, como `seal`) |
| `test_escort_ignores_far_enemy` | enemigo a 150 px del samurái: el soldado queda a menos de 70 |
| `test_charge_chases` | misma situación tras `toggle_order()`: el soldado se acerca al enemigo |
| `test_enemy_hurts_soldier` | `oni` tocando a un `yari` → vida 22 |
| `test_fallen_returns_after_12s` | cae; no está a los 11,9 s; a los 12,1 s está con vida completa |
| `test_sashimono_scales_existing` | `yari` y luego `sashimono` 1 → vida máxima 46, daño 9.2 |
| `test_archer_without_target` | 5 s sin enemigos: sin errores y con el disparo listo |
| `test_first_offer_has_three_paths` | 50 semillas: la primera oferta trae un id de cada camino |

- [x] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los nuevos.
- [x] **Step 3:** Implementar `Army` y agregar las cuatro mejoras. Escolta: puestos repartidos en un círculo de 28 px. Los enemigos van al blanco más cercano entre el samurái y los soldados a menos de 40 px. Las bajas de los soldados dan almas normales.
- [x] **Step 4:** Hacer que la primera oferta elija una mejora de cada camino.
- [x] **Step 5:** Copiar y acreditar los sprites de soldados y armas; agregar cada id de `Allies.DATA` a `test_sprites.gd`. Dibujar soldados con un aro bajo los pies que los distinga de los enemigos, y mostrar la orden en el HUD, con Espacio para cambiarla.
- [x] **Step 6:** Correr `.\test.cmd`. Esperado: `0 failed`.
- [x] **Step 7:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add army path".

> **Cambio de rumbo (2027-01-01):** antes de la tarea 7 entraron los personajes, con su propio [diseño](../specs/2027-01-01-personajes-design.md), ya implementado. Después entró el **guardado** (menú principal y 4 slots, con su [diseño](../specs/2027-01-01-guardado-design.md)), también implementado, y un área de pruebas (`sandbox.cmd`, en `src/sandbox/`). Queda como ticket separado la **selección de noche**. La tarea 9 deberá equilibrar personajes, no caminos mezclados. En la tarea 7, el golpe del jefe también debe poder frenarse con la barrera del Onmyōji (`Powers.block_hit`).

> **Orden desde acá (2027-01-02):** tarea 7 (jefe), tarea 10 (configuración de Claude), diseño y programación de la selección de noche, tarea 8 (sonido y ambiente), tarea 9 (equilibrio, rendimiento y ejecutable) y revisión final. Los números de las tareas no cambian.

### Task 7: Shuten-dōji y final de la noche

**Files:**
- Create: `src/sim/boss.gd`
- Modify: `src/sim/battle.gd`, `src/view/battle_view.gd`, `src/view/hud.gd`
- Test: `tests/test_boss.gd`

**Interfaces:**
- Consumes: `Enemies.make`, `Battle.outcome`
- Produces: `Boss.tick(battle: Battle, delta: float) -> void`, `Boss.unit: Unit`, `Boss.slam: Dictionary` (`{position, left}`, vacío si no hay golpe); `Battle.boss`

- [x] **Step 1: Escribir los tests**

| Test | Comprobaciones |
|---|---|
| `test_boss_arrives_at_ten` | `time = 599.99`, un paso → un solo `shuten` y no aparecen más comunes |
| `test_slam_warns_then_hits` | la marca dura 1 s sin daño; después el samurái adentro pierde 30 |
| `test_slam_can_be_dodged` | salir del círculo antes de 1 s: sin daño del golpe |
| `test_slam_hurts_soldiers` | un `yari` adentro pierde 30 |
| `test_boss_death_wins` | matarlo → `WON`, aunque queden comunes vivos |
| `test_draw_is_lost` | samurái y jefe en 0 en el mismo paso → `LOST` |

- [x] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los nuevos.
- [x] **Step 3:** Implementar `Boss`; la marca queda fija donde estaba el samurái al empezar. El jefe no se reubica por distancia.
- [x] **Step 4:** Dibujar la marca, la barra de vida del jefe y sus animaciones: carga durante el segundo de aviso, ataque al golpear.
- [x] **Step 5:** Correr `.\test.cmd`. Esperado: `0 failed`.
- [x] **Step 6:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add boss and night ending".

### Task 8: Sonido y ambiente nocturno

**Files:**
- Create: `src/view/sound.gd`, `assets/Audio/` (solo lo usado)
- Modify: `src/view/main.tscn`, `src/view/main.gd`, `src/view/battle_view.gd`, `src/view/hud.gd`, `src/view/upgrade_menu.gd`, `assets/CREDITS.md`
- Test: `tests/test_sound.gd`

**Interfaces:**
- Consumes: `Battle.events`
- Produces: `Sound.play(event: StringName, now: float) -> bool` (falso si se descarta por límite), `Sound.EVENTS: Dictionary`

| Evento | Archivo del pack (`Audio/`) |
|---|---|
| `swing` | `Sounds/Whoosh & Slash/Slash.wav` |
| `hit` | `Sounds/Hit & Impact/Hit1.wav` |
| `soul` | `Sounds/Bonus/Coin.wav` |
| `level_up` | `Jingles/LevelUp1.wav` |
| `bolt` | `Sounds/Elemental/Explosion.wav` |
| `slam` | `Sounds/Hit & Impact/Impact.wav` |
| `won` / `lost` | `Jingles/Success1.wav` / `Jingles/GameOver.wav` |
| Música de la noche / del jefe | `Musics/37 - Dark Forest.ogg` / `Musics/17 - Fight.ogg` |

- [ ] **Step 1: Escribir los tests:** cada archivo de `Sound.EVENTS` carga; de 20 `play(&"hit", 0.0)` solo 8 dan verdadero y en `now = 1.0` vuelve a dar verdadero; un evento desconocido da falso sin error; cada audio de `assets/` figura en `CREDITS.md`.
- [ ] **Step 2:** Correr `.\test.cmd`. Esperado: fallan los nuevos.
- [ ] **Step 3:** Implementar `Sound`, con un máximo de 8 sonidos iguales por segundo, y conectarlo a los eventos.
- [ ] **Step 4:** Agregar tinte nocturno, un halo de luz en el samurái, humo al morir enemigos y la fuente `Ui/Font/NormalFont.ttf`, si muestra bien ō, ū y tildes; si no, la de Godot.
- [ ] **Step 5:** Correr `.\test.cmd`, abrir `.\run.cmd` y sacar capturas con pocos y con 300 enemigos: el samurái debe distinguirse siempre. **El usuario confirma sonido y aspecto.**
- [ ] **Step 6:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add sound and night mood".

### Task 9: Equilibrio, rendimiento y ejecutable

**Files:**
- Create: `tools/simulate.gd`, `export_presets.cfg`
- Modify: `README.md`, `src/data/*.gd`, y la spec con los números finales

**Interfaces:**
- Consumes: `Battle`, `Progression`
- Produces: `simulate.gd -- --path=<bushi|onmyodo|army|mixed> --seeds=<n>`; por noche imprime resultado, minuto final, nivel y ms medio y máximo por paso

- [ ] **Step 1:** Implementar el jugador automático: se aleja de los enemigos cercanos, busca almas si está libre, esquiva la marca del jefe y elige primero su camino. Pasos de 0.05 s.
- [ ] **Step 2:** Correr los cuatro caminos en paralelo, un proceso cada uno, con 6 semillas.
- [ ] **Step 3:** Ajustar solo `src/data/` hasta que cada camino gane entre 2 y 5 de 6 noches. Si algún número fijado en un test cambia, actualizar el test y la spec en la misma tarea. Dato de la tarea 6: en dos partidas automáticas con ejército, a los 3:20 estaban caídos 6 de 6 y 5 de 6 soldados.
- [ ] **Step 4:** Confirmar con 6 semillas distintas, para no ajustar a las primeras.
- [ ] **Step 5:** Medir en el juego abierto, con 300 enemigos y 13 soldados: 60 fps. Si no llega, usar la skill Godot Optimization antes de cambiar la arquitectura.
- [ ] **Step 6:** Pedir permiso al usuario para descargar las plantillas de exportación oficiales de Godot 4.8. Exportar a `build/Hyakki.exe`, sin `src/sandbox/` ni `tests/`, y abrirlo.
- [ ] **Step 7:** Copiar `LICENSE.txt`, `assets/CREDITS.md` y los avisos de licencia de Godot (`Engine.get_license_text()` y `Engine.get_copyright_info()`) junto al ejecutable. Actualizar el estado y agregar cómo exportar en `README.md`.
- [ ] **Step 8:** Correr `.\test.cmd`. Esperado: `0 failed`. Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "balance first night and add windows export".

**Cierre: el usuario juega una noche con cada camino. Los números los aprueba esa partida, no la simulación.**

### Task 10: Configuración de Claude para el repo

Pedida por el usuario el 2026-12-31, para después de las demás. No cambia el juego.

**Files:**
- Create: `CLAUDE.md`, `.claude/settings.json`, `.claude/skills/new-test/SKILL.md`, `.claude/rules/`
- Modify: `.gitignore` (agrega `.claude/settings.local.json`)

- [ ] **Step 1:** Escribir `CLAUDE.md`, corto: qué es Hyakki, cómo correr el juego y los tests, y las reglas de trabajo ya acordadas (inglés en el código, descripción en cada función, TDD, el usuario hace los commits, un commit por tarea).
- [ ] **Step 2:** Escribir `.claude/settings.json` con los permisos de `test.cmd` y `run.cmd`. Mostrarle al usuario cada permiso y hook antes de agregarlo.
- [ ] **Step 3:** Escribir la skill `new-test` con el formato de los tests del proyecto, y reglas separadas para `src/sim/` y `src/view/`.
- [ ] **Step 4:** Decidir con el usuario si hacen falta `.claude/agents/` y `.mcp.json`. No crearlos vacíos.
- [ ] **Step 5:** Abrir una sesión nueva y comprobar que lee las reglas.
- [ ] **Step 6:** Dejar los cambios sin commitear y avisar al usuario para que los revise. Mensaje sugerido: "add claude configuration".
