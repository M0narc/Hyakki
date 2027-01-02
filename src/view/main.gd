class_name Main
extends Node
## Runs the game: reads the keys, advances the night, opens the menus and
## saves what each warrior achieves.

## Null until a character is chosen.
var battle: Battle
## Where the sessions are kept. Tests put theirs before the game opens.
var saves: SaveSlots

var _paused := false
## The slot being played.
var _slot := 0

@onready var view: BattleView = $BattleView
@onready var hud: Hud = %Hud
@onready var menu: UpgradeMenu = %UpgradeMenu
@onready var end_screen: EndScreen = %EndScreen
@onready var select: CharacterSelect = %CharacterSelect
@onready var main_menu: MainMenu = %MainMenu
## Says when something could not be saved.
@onready var notice: Label = %Notice
@onready var _pause_screen: Control = %PauseScreen


## Prepares the menus and opens the main one.
func _ready() -> void:
	if saves == null:
		saves = SaveSlots.new()
	_slot = saves.last_played()
	%Screen.theme = GameUi.make_theme()
	main_menu.chosen.connect(_on_slot_chosen)
	main_menu.erase.connect(_on_slot_erased)
	main_menu.quit.connect(func() -> void: get_tree().quit())
	menu.chosen.connect(_on_upgrade_chosen)
	select.chosen.connect(func(id: StringName) -> void: start(randi(), id))
	select.back.connect(open_main_menu)
	end_screen.restart.connect(func() -> void: start(randi(), battle.character))
	end_screen.change.connect(change_warrior)
	end_screen.leave.connect(open_main_menu)
	%ChangePaused.pressed.connect(change_warrior)
	%LeavePaused.pressed.connect(open_main_menu)
	open_main_menu()


## Leaves the night, if any, and goes back to the slots.
func open_main_menu() -> void:
	end_screen.hide()
	select.hide()
	set_paused(false)
	_show_slots(_slot)


## Starts a new night from the beginning.
func start(night_seed: int, character: StringName) -> void:
	_warn_unless(saves.begin_night(_slot, character, _now()))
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
	var progress: Dictionary[StringName, Dictionary] = {}
	for id in Characters.DATA:
		progress[id] = saves.progress(_slot, id)
	select.open(saves.last_character(_slot), progress)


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
	elif event.is_action_pressed("main_menu") and _paused:
		open_main_menu()
	elif event.is_action_pressed("toggle_order") and not _paused:
		battle.toggle_order()


## Pauses when the player switches to another window.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and _is_playing():
		set_paused(true)


## False while a menu waits for an answer.
func _is_playing() -> bool:
	if main_menu.visible or select.visible:
		return false
	return battle.outcome == Battle.Outcome.RUNNING and battle.pending.is_empty()


## Opens the end screen or the upgrade menu when one is due.
func _open_menus() -> void:
	if battle.outcome != Battle.Outcome.RUNNING:
		var won := battle.outcome == Battle.Outcome.WON
		var records := saves.end_night(_slot, battle.character, won, battle.time, battle.kills)
		_warn_unless(records.saved)
		end_screen.open(won, battle.time, battle.kills, records)
	elif not battle.pending.is_empty():
		menu.open(battle.pending, battle.progression.ranks)


## Shows the slots, with one selected.
func _show_slots(selected: int) -> void:
	var slots: Array[Dictionary] = []
	for slot in SaveSlots.COUNT:
		slots.append(saves.summary(slot))
	main_menu.open(slots, selected)


## Goes into a session, starting it if the slot was free.
func _on_slot_chosen(slot: int) -> void:
	_slot = slot
	if saves.state(slot) == SaveSlots.State.EMPTY:
		_warn_unless(saves.create(slot, _now()))
	main_menu.hide()
	change_warrior()


## Deletes a session and stays in the menu.
func _on_slot_erased(slot: int) -> void:
	_warn_unless(saves.erase(slot), tr("Could not delete"))
	_show_slots(slot)


## Shows a notice if something failed, and hides it once it works again.
func _warn_unless(worked: bool, text := tr("Could not save")) -> void:
	notice.text = text
	notice.visible = not worked


## Current time, in seconds.
func _now() -> int:
	return int(Time.get_unix_time_from_system())


## Takes the upgrade and goes on, or offers the next one.
func _on_upgrade_chosen(id: StringName) -> void:
	menu.hide()
	battle.choose(id)
	hud.queue_redraw()
	_open_menus()
