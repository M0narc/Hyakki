class_name UpgradeMenu
extends Control
## Asks for one of the upgrades offered on level-up, by click or by number.

signal chosen(id: StringName)

const CARD := Vector2(160, 150)

var buttons: Array[Button] = []

@onready var _cards: HBoxContainer = %Cards


## Starts hidden.
func _ready() -> void:
	hide()


## Shows a card for each upgrade.
func open(ids: Array[StringName], ranks: Dictionary) -> void:
	for button in buttons:
		_cards.remove_child(button)
		button.queue_free()
	buttons.clear()
	for id in ids:
		var button := _make_card(id, ranks.get(id, 0), buttons.size() + 1)
		_cards.add_child(button)
		buttons.append(button)
	show()


## Chooses a card with the number keys.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for i in buttons.size():
		if event.is_action_pressed("choose_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			buttons[i].pressed.emit()
			return


## Builds the button for one upgrade.
func _make_card(id: StringName, rank: int, number: int) -> Button:
	var data := Upgrades.DATA[id]
	var color := GameUi.PATH_COLORS[data.path]
	var card := Button.new()
	card.custom_minimum_size = CARD
	# Without focus, Space and Enter cannot pick a card by accident.
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(func() -> void: chosen.emit(id))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	column.add_child(GameUi.label(tr(GameUi.PATH_NAMES[data.path]), GameUi.SMALL, color))
	column.add_child(_wrapped(tr(data.name), Color.WHITE))
	var text := _wrapped(tr(data.text), GameUi.PAPER)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(text)
	column.add_child(GameUi.label(tr("Rank %d of %d") % [rank + 1, data.max]))
	column.add_child(GameUi.label("[%d]" % number, GameUi.SMALL, GameUi.GOLD))
	card.add_child(column)
	return card


## Text that continues on the next line when it does not fit.
func _wrapped(text: String, color: Color) -> Label:
	var made := GameUi.label(text, GameUi.SMALL, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made
