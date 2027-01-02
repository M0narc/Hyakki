class_name Sandbox
extends Node
## A place to try things out, opened with sandbox.cmd. Enemies, upgrades and
## time are set by hand. It is a tool for development: it is not part of the
## game, it saves nothing and its texts are not translated.

const AMOUNTS: Array[int] = [1, 10, 50]
const SPEEDS: Array[int] = [1, 2, 4]
## Seconds over which the damage is averaged.
const WINDOW := 5.0
const DUMMY_HP := 1000000.0
const DUMMY_DISTANCE := 60.0
## Close enough for new enemies to be seen at once.
const SPAWN_DISTANCE := 150.0

var battle: Battle
var immortal := true
var frozen := false
## How many steps are taken each frame.
var speed := 1

var _amount := 10
## Recent hits on enemies: {time, amount}.
var _hits: Array[Dictionary] = []

@onready var view: BattleView = $BattleView
@onready var hud: Hud = %Hud
@onready var _tools: VBoxContainer = %Tools
@onready var _upgrades: VBoxContainer = %Upgrades
@onready var _stats: Label = %Stats


## Builds the panel and starts with the first warrior.
func _ready() -> void:
	%Screen.theme = _make_theme()
	reset(Characters.DATA.keys()[0])
	_build_tools()


## Starts over with a warrior, keeping the settings of the panel.
func reset(character: StringName) -> void:
	var waves := battle != null and battle.spawning
	battle = Battle.new(randi(), character)
	battle.spawning = waves
	_hits.clear()
	view.show_battle(battle)
	hud.show_battle(battle)
	_build_upgrades()


## Brings enemies in around the hero, up to the limit of the game. There is
## only one boss at a time.
func spawn(kind: StringName, amount: int) -> void:
	if kind == &"shuten":
		battle.summon_boss(battle.hero.position + Vector2(SPAWN_DISTANCE, 0.0))
		return
	for i in mini(amount, Waves.MAX_ALIVE - battle.enemies.size()):
		var direction := Vector2.from_angle(battle.rng.randf() * TAU)
		battle.enemies.append(Enemies.make(kind, battle.hero.position + direction * SPAWN_DISTANCE))


## Puts an enemy that only takes blows beside the hero.
func spawn_dummy() -> void:
	var dummy := Enemies.make(&"oni", battle.hero.position + Vector2(DUMMY_DISTANCE, 0.0))
	dummy.max_hp = DUMMY_HP
	dummy.hp = DUMMY_HP
	dummy.speed = 0.0
	dummy.cd_left = INF
	battle.enemies.append(dummy)


## Takes every enemy away.
func clear_enemies() -> void:
	battle.enemies.clear()
	battle.boss = null


## Adds a rank of an upgrade, ignoring what it requires.
func grant(id: StringName) -> void:
	if battle.progression.rank(id) < Upgrades.DATA[id].max:
		battle.pending = [id]
		battle.choose(id)
		battle.pending.clear()
	_build_upgrades()


## Damage dealt each second, on average, over the last few.
func damage_per_second() -> float:
	var total := 0.0
	for hit in _hits:
		total += hit.amount
	return total / WINDOW


## Advances as many steps as the speed asks for.
func _physics_process(delta: float) -> void:
	if not frozen:
		var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		for i in speed:
			_step(delta, move)
	hud.queue_redraw()
	_stats.text = "Damage/s %d\nEnemies %d\nFPS %d" % [
		roundi(damage_per_second()), battle.enemies.size(), Engine.get_frames_per_second()]
	if battle.outcome == Battle.Outcome.LOST:
		_stats.text += "\nDead: press R"


## Advances one step and undoes what would stop the test.
func _step(delta: float, move: Vector2) -> void:
	if battle.outcome != Battle.Outcome.RUNNING:
		return
	battle.tick(delta, move)
	battle.pending.clear()
	if immortal:
		battle.hero.hp = battle.hero.max_hp
	if immortal or battle.outcome == Battle.Outcome.WON:
		battle.outcome = Battle.Outcome.RUNNING
	for event in battle.events:
		if event.type == &"hit":
			_hits.append({time = battle.time, amount = event.amount})
	_hits = _hits.filter(func(hit: Dictionary) -> bool: return hit.time > battle.time - WINDOW)
	view.advance(delta, move)


## Freezes, starts over and gives orders with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		frozen = not frozen
	elif event.is_action_pressed("restart"):
		reset(battle.character)
	elif event.is_action_pressed("toggle_order"):
		battle.toggle_order()


## Creates the buttons for enemies, time and settings.
func _build_tools() -> void:
	_add(_tools, func() -> String: return "Warrior: %s" % Characters.DATA[battle.character].name,
			func() -> void: reset(_next(Characters.DATA.keys(), battle.character)))
	_add(_tools, func() -> String: return "Amount: %d" % _amount,
			func() -> void: _amount = _next(AMOUNTS, _amount))
	for kind: StringName in Enemies.DATA:
		_add(_tools, func() -> String: return "+ %s" % kind, func() -> void: spawn(kind, _amount))
	_add(_tools, func() -> String: return "+ dummy", spawn_dummy)
	_add(_tools, func() -> String: return "Clear enemies", clear_enemies)
	_add(_tools, func() -> String: return "Waves: %s" % _on_off(battle.spawning),
			func() -> void: battle.spawning = not battle.spawning)
	_add(_tools, func() -> String: return "Skip a minute", func() -> void: battle.time += 60.0)
	_add(_tools, func() -> String: return "Immortal: %s" % _on_off(immortal),
			func() -> void: immortal = not immortal)
	_add(_tools, func() -> String: return "Speed: x%d" % speed,
			func() -> void: speed = _next(SPEEDS, speed))


## Creates a button for each upgrade of the warrior, with its rank.
func _build_upgrades() -> void:
	for old in _upgrades.get_children():
		_upgrades.remove_child(old)
		old.queue_free()
	var path: StringName = Characters.DATA[battle.character].path
	for id in Upgrades.of_path(path):
		var data := Upgrades.DATA[id]
		_add(_upgrades, func() -> String: return "%s %d/%d" % [data.name, battle.progression.rank(id), data.max],
				func() -> void: grant(id))


## Adds a button whose text is worked out again after every press.
func _add(column: Container, text: Callable, action: Callable) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func() -> void:
		action.call()
		button.text = text.call())
	button.text = text.call()
	column.add_child(button)


## The option after the current one, going around.
func _next(options: Array, current: Variant) -> Variant:
	return options[(options.find(current) + 1) % options.size()]


## Reads a setting aloud.
func _on_off(value: bool) -> String:
	return "on" if value else "off"


## The game's look with thinner buttons, so they all fit.
func _make_theme() -> Theme:
	var theme := GameUi.make_theme()
	for style in ["normal", "hover", "pressed"]:
		var box: StyleBoxFlat = theme.get_stylebox(style, "Button")
		box.set_content_margin_all(3)
	return theme
