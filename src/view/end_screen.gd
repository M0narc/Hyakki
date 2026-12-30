class_name EndScreen
extends Control
## Shown when the night is over, won or lost.

signal restart

@onready var _title: Label = %Title
@onready var _summary: Label = %Summary
@onready var _again: Button = %Again


## Starts hidden and connects the button.
func _ready() -> void:
	hide()
	_again.pressed.connect(func() -> void: restart.emit())


## Shows the result of the night.
func open(won: bool, time: float, kills: int) -> void:
	_title.text = tr("Dawn breaks") if won else tr("The night took you")
	_title.add_theme_color_override("font_color", GameUi.GOLD if won else GameUi.RED)
	_summary.text = tr("Survived %s, %d kills") % [GameUi.clock(time), kills]
	show()


## Restarts with the keyboard.
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		restart.emit()
