class_name MainMenu
extends Control
## The title and the save slots. Shows what it is given and tells what was
## picked: it never touches the files.

signal chosen(slot: int)
signal erase(slot: int)
signal quit

const CARD := Vector2(140, 150)
const GAP := 10.0
const TOP := 88.0
const ZOOM := 2.0
## Distance between the warriors of a slot, and their height in it.
const WARRIOR_GAP := 38.0
const WARRIOR_HEIGHT := 58.0
const SHADE := Color(0.05, 0.03, 0.08, 0.6)
const ABSENT := Color(0.25, 0.25, 0.32)
## Slots that cannot be played, by state.
const PROBLEMS: Dictionary[SaveSlots.State, String] = {
	SaveSlots.State.DAMAGED: "Damaged",
	SaveSlots.State.UNSUPPORTED: "Not supported",
}

var selected := 0

var _slots: Array[Dictionary] = []
var _time := 0.0
var _floor: Texture2D
## Which answer is at hand while asking: deleting, or keeping.
var _deleting := false

@onready var _question: Control = %DeleteQuestion
@onready var _keep: Button = %Keep
@onready var _delete: Button = %Delete
@onready var _ask: Button = %AskDelete


## Starts hidden and connects the buttons.
func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_floor = BattleView.make_floor()
	_keep.pressed.connect(_answer.bind(false))
	_delete.pressed.connect(_answer.bind(true))
	_keep.mouse_entered.connect(_point_at.bind(false))
	_delete.mouse_entered.connect(_point_at.bind(true))
	_ask.pressed.connect(_ask_delete)
	%Quit.pressed.connect(func() -> void: quit.emit())
	_question.hide()
	hide()


## Shows the slots, as given by [method SaveSlots.summary], with one selected.
func open(slots: Array[Dictionary], slot: int) -> void:
	_slots = slots
	_question.hide()
	_select(slot)
	show()


## Area of the screen taken by a slot.
func place(slot: int) -> Rect2:
	var width := SaveSlots.COUNT * (CARD.x + GAP) - GAP
	var left := (size.x - width) / 2.0
	return Rect2(Vector2(left + slot * (CARD.x + GAP), TOP), CARD)


## True while it waits for an answer about deleting.
func is_asking() -> bool:
	return _question.visible


## Keeps the warriors walking.
func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


## Selects, enters and deletes with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var side := int(event.is_action_pressed("move_right")) - int(event.is_action_pressed("move_left"))
	if is_asking():
		if side != 0:
			_point_at(not _deleting)
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_answer(_deleting)
		elif event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_answer(false)
	elif side != 0:
		_select(posmod(selected + side, SaveSlots.COUNT))
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_enter()
	elif event.is_action_pressed("delete_save"):
		_ask_delete()


## Selects what the mouse points at and enters with a click.
func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse or is_asking():
		return
	# Godot repeats the position when a screen opens under a still mouse.
	if event is InputEventMouseMotion and event.relative.is_zero_approx():
		return
	for slot in SaveSlots.COUNT:
		if place(slot).has_point(event.position):
			_select(slot)
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_enter()
			return


## Selects a slot. Only those with a file can be deleted.
func _select(slot: int) -> void:
	selected = slot
	_ask.disabled = _slots[slot].state == SaveSlots.State.EMPTY


## Goes into the selected slot, unless its file cannot be used.
func _enter() -> void:
	if not PROBLEMS.has(_slots[selected].state):
		chosen.emit(selected)


## Asks before deleting, with "Keep" at hand.
func _ask_delete() -> void:
	if _slots[selected].state == SaveSlots.State.EMPTY:
		return
	_question.show()
	_point_at(false)


## Highlights one of the two answers.
func _point_at(deleting: bool) -> void:
	_deleting = deleting
	_keep.add_theme_color_override("font_color", GameUi.PAPER.darkened(0.4) if deleting else GameUi.GOLD)
	_delete.add_theme_color_override("font_color", GameUi.RED if deleting else GameUi.PAPER.darkened(0.4))


## Closes the question and deletes the slot if that was the answer.
func _answer(deleting: bool) -> void:
	_question.hide()
	if deleting:
		erase.emit(selected)


## Draws the floor, the title and the slots.
func _draw() -> void:
	draw_texture_rect(_floor, Rect2(Vector2.ZERO, size), true)
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	GameUi.draw_centered(self, Vector2(size.x / 2.0, 62.0), "HYAKKI", GameUi.RED, GameUi.HUGE)
	for slot in _slots.size():
		_draw_slot(slot)
	GameUi.draw_centered(self, Vector2(size.x / 2.0, 340.0),
			tr("[A/D] choose     [Enter] play     [Del] delete"), GameUi.PAPER.darkened(0.3))


## Draws one slot with its three warriors, or why it has none.
func _draw_slot(slot: int) -> void:
	var data := _slots[slot]
	var card := place(slot)
	var is_selected := slot == selected
	draw_rect(card, Color(GameUi.INK, 0.85))
	draw_rect(card.grow(-0.5), GameUi.GOLD if is_selected else GameUi.PAPER.darkened(0.5), false, 1.0)
	var middle := card.get_center().x
	var color := GameUi.PAPER if is_selected else GameUi.PAPER.darkened(0.3)
	GameUi.draw_centered(self, Vector2(middle, TOP + 20.0), tr("Slot %d") % (slot + 1), color)
	if PROBLEMS.has(data.state):
		GameUi.draw_centered(self, Vector2(middle, TOP + 80.0), tr(PROBLEMS[data.state]), GameUi.RED)
		return
	if data.state == SaveSlots.State.EMPTY:
		GameUi.draw_centered(self, Vector2(middle, TOP + 80.0), tr("New game"), color)
		return
	var ids := Characters.DATA.keys()
	for i in ids.size():
		var column: float = i - (ids.size() - 1) / 2.0
		_draw_warrior(ids[i], Vector2(middle + column * WARRIOR_GAP, TOP + WARRIOR_HEIGHT),
				data.played.has(ids[i]), is_selected)
	GameUi.draw_centered(self, Vector2(middle, TOP + 108.0), tr("Nights %d") % data.nights, color)
	GameUi.draw_centered(self, Vector2(middle, TOP + 126.0), tr("Dawns %d") % data.wins, GameUi.GOLD)


## Draws a warrior, dimmed until they finish a night.
func _draw_warrior(id: StringName, at: Vector2, has_played: bool, walking: bool) -> void:
	var frame := Sprites.frame(id, Vector2.DOWN, _time if walking else 0.0)
	var extent: Vector2 = frame.region.size * ZOOM
	draw_texture_rect_region(frame.texture, Rect2((at - extent / 2.0).round(), extent),
			frame.region, Color.WHITE if has_played else ABSENT)
