class_name EndScreen
extends Control
## Shown when the night is over, won or lost.

signal restart
signal change

@onready var _title: Label = %Title
@onready var _summary: Label = %Summary
@onready var _again: Button = %Again
@onready var _change: Button = %ChangeAfter


## Starts hidden and connects the buttons.
func _ready() -> void:
	hide()
	_again.pressed.connect(func() -> void: restart.emit())
	_change.pressed.connect(func() -> void: change.emit())


## Shows the result of the night.
func open(won: bool, time: float, kills: int) -> void:
	_title.text = tr("Dawn breaks") if won else tr("The night took you")
	_title.add_theme_color_override("font_color", GameUi.GOLD if won else GameUi.RED)
	_summary.text = tr("Survived %s, %d kills") % [GameUi.clock(time), kills]
	show()


## Restarts or goes back to the characters with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		restart.emit()
	elif event.is_action_pressed("change_warrior"):
		get_viewport().set_input_as_handled()
		change.emit()
