class_name Hud
extends Control
## Level, experience, health, clock, kills, the order of the army and the
## boss.

const BAR := Vector2(120, 7)
const BOSS_BAR := Vector2(220, 7)
## How far from the edges the arrow to the boss stays, clear of its bar and
## the clock.
const EDGE := 40.0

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
	if _battle.boss != null:
		_draw_boss(_battle.boss.unit)


## Where to draw the arrow towards something that far from the hero, who is
## always at the center. [code]Vector2.INF[/code] if it is on screen.
static func edge_towards(offset: Vector2, screen: Vector2) -> Vector2:
	var half := screen / 2.0
	if absf(offset.x) <= half.x and absf(offset.y) <= half.y:
		return Vector2.INF
	var inner := half - Vector2(EDGE, EDGE)
	var zoom := INF
	if offset.x != 0.0:
		zoom = inner.x / absf(offset.x)
	if offset.y != 0.0:
		zoom = minf(zoom, inner.y / absf(offset.y))
	return half + offset * zoom


## Draws the name and health of the boss, and the way to it if it is out of
## sight.
func _draw_boss(boss: Unit) -> void:
	var at := Vector2(roundf((size.x - BOSS_BAR.x) / 2.0), size.y - 16.0)
	GameUi.draw_centered(self, Vector2(size.x / 2.0, at.y - 5.0), tr("Shuten-dōji"), GameUi.PAPER)
	_bar(at, boss.hp / boss.max_hp, GameUi.RED, BOSS_BAR)
	var offset := boss.position - _battle.hero.position
	var tip := edge_towards(offset, size)
	if tip == Vector2.INF:
		return
	draw_set_transform(tip.round(), offset.angle())
	draw_colored_polygon([Vector2(11, 0), Vector2(-8, -9), Vector2(-8, 9)], GameUi.INK)
	draw_colored_polygon([Vector2(8, 0), Vector2(-6, -6), Vector2(-6, 6)], GameUi.RED)
	draw_set_transform(Vector2.ZERO)


## Draws a bar filled from 0 to 1.
func _bar(at: Vector2, fraction: float, color: Color, bar := BAR) -> void:
	draw_rect(Rect2(at, bar).grow(1.0), GameUi.INK)
	draw_rect(Rect2(at, Vector2(roundf(bar.x * clampf(fraction, 0.0, 1.0)), bar.y)), color)


## Draws outlined text, so it can be read over anything.
func _text(at: Vector2, text: String, font_size := GameUi.SMALL,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(GameUi.font(), at, text, align, width, font_size, 3, GameUi.INK)
	draw_string(GameUi.font(), at, text, align, width, font_size, GameUi.PAPER)
