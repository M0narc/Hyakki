class_name CharacterSelect
extends Control
## Lines up the characters to pick who faces the night. The selected one
## steps forward, in color.

signal chosen(id: StringName)
signal back

const ZOOM := 4.0
## Distance between characters, and the height where they stand.
const GAP := 180.0
const GROUND := 180.0
## How far the selected one steps forward, and how fast (1 takes a second).
const STEP_FORWARD := 18.0
const STEP_SPEED := 6.0
## Area around each character that reacts to the mouse.
const HOTSPOT := Vector2(150, 130)
const SHADE := Color(0.05, 0.03, 0.08, 0.45)
const DIMMED := Color(0.32, 0.32, 0.42)

var selected: StringName = &"bushi"

var _ids: Array[StringName] = []
## Character to how far forward it is, from 0 to 1.
var _steps: Dictionary[StringName, float] = {}
var _time := 0.0
## Warrior to their progress, as given by [method SaveSlots.progress].
var _progress: Dictionary[StringName, Dictionary] = {}
var _floor: Texture2D


## Starts hidden, with everybody in line.
func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_floor = BattleView.make_floor()
	_ids.assign(Characters.DATA.keys())
	for id in _ids:
		_steps[id] = 0.0
	hide()


## Shows the characters and their progress, with one already selected.
func open(id: StringName, progress: Dictionary[StringName, Dictionary]) -> void:
	selected = id
	_progress = progress
	show()


## Point of the screen at the middle of a character, before stepping forward.
func place(id: StringName) -> Vector2:
	var column := _ids.find(id) - (_ids.size() - 1) / 2.0
	return Vector2(size.x / 2.0 + column * GAP, GROUND - 8.0 * ZOOM)


## Moves the characters towards their places.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for id in _ids:
		_steps[id] = move_toward(_steps[id], 1.0 if id == selected else 0.0, STEP_SPEED * delta)
	queue_redraw()


## Selects, begins and goes back with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("move_left"):
		_select_next(-1)
	elif event.is_action_pressed("move_right"):
		_select_next(1)
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		chosen.emit(selected)
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		back.emit()


## Selects what the mouse points at and begins with a click.
func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	# Godot repeats the position when a screen opens under a still mouse.
	if event is InputEventMouseMotion and event.relative.is_zero_approx():
		return
	var id := _at(event.position)
	if id == &"":
		return
	selected = id
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		chosen.emit(id)


## The character at a point of the screen, or an empty name.
func _at(point: Vector2) -> StringName:
	for id in _ids:
		if Rect2(place(id) - HOTSPOT / 2.0, HOTSPOT).has_point(point):
			return id
	return &""


## Selects the neighbour on that side, going around the ends.
func _select_next(side: int) -> void:
	selected = _ids[posmod(_ids.find(selected) + side, _ids.size())]


## Draws the floor, the characters and what the selected one is like.
func _draw() -> void:
	var middle := size.x / 2.0
	draw_texture_rect(_floor, Rect2(Vector2.ZERO, size), true)
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	GameUi.draw_centered(self, Vector2(middle, 48.0), tr("Choose your warrior"), GameUi.PAPER, GameUi.LARGE)
	for id in _ids:
		_draw_character(id)
	var data := Characters.DATA[selected]
	GameUi.draw_centered(self, Vector2(middle, 290.0), tr(data.text), GameUi.PAPER)
	GameUi.draw_centered(self, Vector2(middle, 308.0), _summary(data), GameUi.GOLD)
	GameUi.draw_centered(self, Vector2(middle, 340.0),
			tr("[A/D] choose     [Enter] begin     [Esc] back"), GameUi.PAPER.darkened(0.3))


## Draws one character with its shadow and its name.
func _draw_character(id: StringName) -> void:
	var is_selected := id == selected
	var at := place(id) + Vector2(0.0, STEP_FORWARD * _steps[id])
	var frame := Sprites.frame(id, Vector2.DOWN, _time if is_selected else 0.0)
	var extent: Vector2 = frame.region.size * ZOOM
	var shadow := Vector2(12.0, 7.0) * ZOOM
	var feet := at + Vector2(0.0, extent.y / 2.0)
	draw_texture_rect(Sprites.texture("Actor/Character/Shadow.png"),
			Rect2((feet - Vector2(shadow.x / 2.0, shadow.y * 0.7)).round(), shadow), false)
	draw_texture_rect_region(frame.texture, Rect2((at - extent / 2.0).round(), extent),
			frame.region, DIMMED.lerp(Color.WHITE, _steps[id]))
	var data := Characters.DATA[id]
	var color: Color = GameUi.PATH_COLORS[data.path] if is_selected else GameUi.PAPER.darkened(0.45)
	GameUi.draw_centered(self, feet + Vector2(0.0, 24.0), tr(data.name), color)
	var lines := _progress_lines(id)
	for i in lines.size():
		GameUi.draw_centered(self, feet + Vector2(0.0, 40.0 + 14.0 * i), lines[i],
				GameUi.PAPER if is_selected else GameUi.PAPER.darkened(0.45))


## What a warrior has achieved in this session.
func _progress_lines(id: StringName) -> Array[String]:
	var done: Dictionary = _progress.get(id, SaveSlots.NO_PROGRESS)
	if done.nights == 0:
		return [tr("No nights yet")]
	return [
		tr("Best %s   Kills %d") % [GameUi.clock(done.best_time), done.best_kills],
		tr("Dawns %d/%d") % [done.wins, done.nights],
	]


## Health and what the character brings to the night.
func _summary(data: Dictionary) -> String:
	var gear: Array[String] = []
	if data.damage > 0.0:
		gear.append(tr("Katana"))
	for id: StringName in data.ranks:
		gear.append(tr(Upgrades.DATA[id].name))
	return tr("Health %d     Starts with: %s") % [data.hp, ", ".join(gear)]
