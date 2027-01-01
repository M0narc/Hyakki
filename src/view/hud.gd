class_name Hud
extends Control
## Level, experience, health, clock, kills and the order of the army.

const BAR := Vector2(120, 7)

var _battle: Battle


## Starts showing another battle.
func show_battle(battle: Battle) -> void:
	_battle = battle
	queue_redraw()


## Draws the bars and the texts.
func _draw() -> void:
	if _battle == null:
		return
	var progression := _battle.progression
	var needed := Progression.xp_needed(progression.level)
	_text(Vector2(8, 15), tr("Lv %d") % progression.level)
	_bar(Vector2(44, 8), progression.xp / float(needed), GameUi.GOLD)
	_text(Vector2(8, 28), tr("HP"))
	_bar(Vector2(44, 21), _battle.hero.hp / _battle.hero.max_hp, GameUi.RED)
	_text(Vector2(172, 28), "%d/%d" % [ceili(maxf(_battle.hero.hp, 0.0)), roundi(_battle.hero.max_hp)])
	_text(Vector2(0, 24), GameUi.clock(_battle.time), GameUi.LARGE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_text(Vector2(0, 15), tr("Kills %d") % _battle.kills, GameUi.SMALL, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8.0)

	var army := _battle.army
	if not (army.units.is_empty() and army.fallen.is_empty()):
		var order := tr("CHARGE") if army.order == Army.Order.CHARGE else tr("ESCORT")
		_text(Vector2(0, size.y - 8.0), tr("Order: %s [Space]") % order, GameUi.SMALL,
				HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8.0)


## Draws a bar filled from 0 to 1.
func _bar(at: Vector2, fraction: float, color: Color) -> void:
	draw_rect(Rect2(at, BAR).grow(1.0), GameUi.INK)
	draw_rect(Rect2(at, Vector2(roundf(BAR.x * clampf(fraction, 0.0, 1.0)), BAR.y)), color)


## Draws outlined text, so it can be read over anything.
func _text(at: Vector2, text: String, font_size := GameUi.SMALL,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(GameUi.font(), at, text, align, width, font_size, 3, GameUi.INK)
	draw_string(GameUi.font(), at, text, align, width, font_size, GameUi.PAPER)
