class_name EndScreen
extends Control
## Shown when the night is over, won or lost.

signal restart
signal change
signal leave

@onready var _title: Label = %Title
@onready var _summary: Label = %Summary
@onready var _records: Label = %Records
@onready var _again: Button = %Again
@onready var _change: Button = %ChangeAfter


## Starts hidden and connects the buttons.
func _ready() -> void:
	hide()
	_again.pressed.connect(func() -> void: restart.emit())
	_change.pressed.connect(func() -> void: change.emit())
	%LeaveAfter.pressed.connect(func() -> void: leave.emit())


## Shows the result of the night. [param records] comes from
## [method SaveSlots.end_night].
func open(won: bool, time: float, kills: int, records: Dictionary) -> void:
	_title.text = tr("Dawn breaks") if won else tr("The night took you")
	_title.add_theme_color_override("font_color", GameUi.GOLD if won else GameUi.RED)
	_summary.text = tr("Survived %s, %d kills") % [GameUi.clock(time), kills]
	var beaten: Array[String] = []
	if records.new_time:
		beaten.append(tr("New best time!"))
	if records.new_kills:
		beaten.append(tr("New best kills!"))
	_records.text = "   ".join(beaten)
	_records.visible = not beaten.is_empty()
	show()


## The records announced, or nothing.
func record_text() -> String:
	return _records.text


## Restarts, goes back to the characters or leaves with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		restart.emit()
	elif event.is_action_pressed("change_warrior"):
		get_viewport().set_input_as_handled()
		change.emit()
	elif event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		leave.emit()
