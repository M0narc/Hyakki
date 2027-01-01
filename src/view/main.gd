class_name Main
extends Node
## Runs the night: reads the keys, advances the battle and opens the menus.

## Null until a character is chosen.
var battle: Battle

var _paused := false

@onready var view: BattleView = $BattleView
@onready var hud: Hud = %Hud
@onready var menu: UpgradeMenu = %UpgradeMenu
@onready var end_screen: EndScreen = %EndScreen
@onready var select: CharacterSelect = %CharacterSelect
@onready var _pause_screen: Control = %PauseScreen


## Prepares the menus and asks for a character.
func _ready() -> void:
	%Screen.theme = GameUi.make_theme()
	menu.chosen.connect(_on_upgrade_chosen)
	select.chosen.connect(func(id: StringName) -> void: start(randi(), id))
	end_screen.restart.connect(func() -> void: start(randi(), battle.character))
	end_screen.change.connect(change_warrior)
	%ChangePaused.pressed.connect(change_warrior)
	change_warrior()


## Starts a new night from the beginning.
func start(night_seed: int, character: StringName) -> void:
	battle = Battle.new(night_seed, character)
	select.hide()
	menu.hide()
	end_screen.hide()
	set_paused(false)
	view.show_battle(battle)
	hud.show_battle(battle)


## Leaves the night, if any, and goes back to the characters.
func change_warrior() -> void:
	end_screen.hide()
	set_paused(false)
	select.open(battle.character if battle != null else select.selected)


## Pauses or resumes the night.
func set_paused(paused: bool) -> void:
	_paused = paused
	_pause_screen.visible = paused


## Advances the night one step, unless it is paused or waiting.
func _physics_process(delta: float) -> void:
	if _paused or not _is_playing():
		return
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	battle.tick(delta, move)
	view.advance(delta, move)
	hud.queue_redraw()
	_open_menus()


## Pauses, resumes and gives orders with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if not _is_playing():
		return
	if event.is_action_pressed("pause"):
		set_paused(not _paused)
	elif event.is_action_pressed("change_warrior") and _paused:
		change_warrior()
	elif event.is_action_pressed("toggle_order") and not _paused:
		battle.toggle_order()


## Pauses when the player switches to another window.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and _is_playing():
		set_paused(true)


## False while a menu waits for an answer.
func _is_playing() -> bool:
	if select.visible:
		return false
	return battle.outcome == Battle.Outcome.RUNNING and battle.pending.is_empty()


## Opens the end screen or the upgrade menu when one is due.
func _open_menus() -> void:
	if battle.outcome != Battle.Outcome.RUNNING:
		end_screen.open(battle.outcome == Battle.Outcome.WON, battle.time, battle.kills)
	elif not battle.pending.is_empty():
		menu.open(battle.pending, battle.progression.ranks)


## Takes the upgrade and goes on, or offers the next one.
func _on_upgrade_chosen(id: StringName) -> void:
	menu.hide()
	battle.choose(id)
	hud.queue_redraw()
	_open_menus()
