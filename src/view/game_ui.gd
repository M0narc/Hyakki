class_name GameUi
extends RefCounted
## Look shared by the menus and the HUD.

const FONT_FILE: FontFile = preload("res://assets/ninja_adventure/Ui/Font/NormalFont.ttf")
## The pixel font only keeps its shape at multiples of 11.
const SMALL := 11
const LARGE := 22
const HUGE := 44
## Its space is a single pixel wide, which runs the words together.
const EXTRA_SPACE := 3

const INK := Color("1b1420")
const PAPER := Color("f4e4c1")
const RED := Color("d8433b")
const GOLD := Color("f2b84b")
const PATH_COLORS: Dictionary[StringName, Color] = {
	&"bushi": Color("d8433b"),
	&"onmyodo": Color("4fb6c8"),
	&"army": Color("f2b84b"),
}
const PATH_NAMES: Dictionary[StringName, String] = {
	&"bushi": "Bushi",
	&"onmyodo": "Onmyōdō",
	&"army": "Army",
}


static var _font: FontVariation


## The game's font, created the first time it is needed.
static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = FONT_FILE
		_font.spacing_space = EXTRA_SPACE
		# The pack's font has no macrons, as in "Onmyōdō".
		_font.fallbacks = [ThemeDB.fallback_font]
	return _font


## Fonts and colors for every menu.
static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = font()
	theme.default_font_size = SMALL
	theme.set_color("font_color", "Label", PAPER)
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", PAPER.darkened(0.7))
	theme.set_stylebox("disabled", "Button", box(INK, PAPER.darkened(0.7)))
	theme.set_stylebox("normal", "Button", box(INK, PAPER.darkened(0.4)))
	theme.set_stylebox("hover", "Button", box(INK.lightened(0.15), GOLD))
	theme.set_stylebox("pressed", "Button", box(INK, GOLD))
	return theme


## Flat panel with a thin border.
static func box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	style.anti_aliasing = false
	return style


## Centered text that lets clicks through.
static func label(text: String, size := SMALL, color := PAPER) -> Label:
	var made := Label.new()
	made.text = text
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## Draws outlined text on a control, centered on a point of its baseline.
static func draw_centered(on: Control, at: Vector2, text: String, color: Color, font_size := SMALL) -> void:
	var left := Vector2(roundf(at.x - on.size.x / 2.0), roundf(at.y))
	on.draw_string_outline(font(), left, text, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, font_size, 3, INK)
	on.draw_string(font(), left, text, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, font_size, color)


## Turns seconds into minutes and seconds, as in 02:05.
static func clock(time: float) -> String:
	return "%02d:%02d" % [int(time) / 60, int(time) % 60]
