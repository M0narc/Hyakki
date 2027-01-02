class_name BattleView
extends Node2D
## Draws a battle. Only reads it: nothing here changes the night.

const TILE := 16
const FLOOR_TILES := 32
const GRASS := Vector2i(176, 192)
const TUFTS: Array[Vector2i] = [Vector2i(192, 192), Vector2i(208, 192), Vector2i(224, 192), Vector2i(240, 192)]
const TUFT_CHANCE := 0.12

const OFUDA_SIZE := Vector2(12, 12)
const FIRE_FRAMES := 12
## Frames of the fire sheet where it burns steadily.
const FIRE_LOOP := Vector2i(2, 7)
const FIRE_FPS := 10.0
const BOLT_ZOOM := 2.0
const SWING_ZOOM := 2.0
const BARRIER_COLOR := Color("8fe8ff")
const BARRIER_RADIUS := 14.0
const BOLT_GLOW := Color(1.0, 0.95, 0.6, 0.35)

## Ring under the soldiers, so they are not mistaken for enemies.
const RING_COLOR := Color("ffd75e")
const HEALTH_COLOR := Color("7ee05a")
const ARROW := "Items/WeaponCharacter/Bow/Arrow.png"
## How each soldier's weapon is drawn. "angle" turns the picture to point
## right.
const WEAPONS: Dictionary[StringName, Dictionary] = {
	&"yari": {path = "Items/WeaponCharacter/Lance/Sprite.png", angle = PI / 2.0},
	&"yumi": {path = "Items/WeaponCharacter/Bow/Sprite.png", angle = -PI / 2.0},
	&"samurai": {path = "Items/WeaponCharacter/Katana/SpriteInHand.png", angle = -PI / 2.0},
}

const MARK_COLOR := Color("ff4a3d")

const FLASH_TIME := 0.12
const FLASH_COLOR := Color(4.0, 4.0, 4.0)
const HURT_COLOR := Color(4.0, 0.6, 0.6)
## Older numbers are dropped, or they would hide the horde.
const MAX_NUMBERS := 40
const NUMBER_COLOR := Color("fff3c9")
const HERO_NUMBER_COLOR := Color("ff6b5e")

## Effect type to how long it lasts, in seconds.
const LIFETIMES: Dictionary[StringName, float] = {
	&"swing": 0.2,
	&"death": 0.35,
	&"ally_death": 0.35,
	&"ally_attack": 0.2,
	&"bolt": 0.35,
	&"block": 0.3,
	&"slam": 0.4,
	&"hit": 0.5,
	&"hero_hit": 0.6,
}

var _battle: Battle
var _effects: Array[Dictionary] = []
## Unit to seconds of flash left.
var _flashes: Dictionary[Unit, float] = {}
## Soldier to {position, facing, walking}, worked out from how they move.
var _soldiers: Dictionary[Unit, Dictionary] = {}
var _hero_facing := Vector2.DOWN
var _hero_walking := false
var _floor: Texture2D
var _fox_fire: Texture2D

@onready var _camera: Camera2D = $Camera


## Prepares the pictures that are not in the pack as they are.
func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_floor = make_floor()
	_fox_fire = _make_fox_fire()


## Starts drawing another battle, with no effects left from the last one.
func show_battle(battle: Battle) -> void:
	_battle = battle
	_effects.clear()
	_flashes.clear()
	_soldiers.clear()
	_hero_facing = Vector2.DOWN
	_hero_walking = false
	_follow_hero()


## Call once after every tick, with the same values.
func advance(delta: float, move: Vector2) -> void:
	_hero_walking = not move.is_zero_approx()
	if _hero_walking:
		_hero_facing = move
	for effect in _effects:
		effect.age += delta
	_effects = _effects.filter(func(effect: Dictionary) -> bool:
		return effect.age < LIFETIMES[effect.type])
	for unit: Unit in _flashes.keys():
		_flashes[unit] -= delta
		if _flashes[unit] <= 0.0:
			_flashes.erase(unit)
	_watch_soldiers()
	for event in _battle.events:
		_react_to(event)
	_follow_hero()


## Works out where each soldier is heading.
func _watch_soldiers() -> void:
	var seen: Dictionary[Unit, Dictionary] = {}
	for soldier in _battle.army.units:
		var before: Dictionary = _soldiers.get(soldier, {position = soldier.position, facing = Vector2.DOWN})
		var moved: Vector2 = soldier.position - before.position
		var walking := moved.length() > 0.2
		seen[soldier] = {
			position = soldier.position,
			facing = moved if walking else before.facing,
			walking = walking,
		}
	_soldiers = seen


## Starts the effect and the flash that go with an event.
func _react_to(event: Dictionary) -> void:
	if LIFETIMES.has(event.type):
		var effect := event.duplicate()
		effect.age = 0.0
		_effects.append(effect)
	match event.type:
		&"hit", &"ally_hit":
			_flashes[event.unit] = FLASH_TIME
		&"hero_hit":
			_flashes[_battle.hero] = FLASH_TIME
		&"swing":
			_hero_facing = event.direction
		&"ally_attack":
			if _soldiers.has(event.unit):
				_soldiers[event.unit].facing = event.to - event.position


## Centers the camera on the hero and redraws.
func _follow_hero() -> void:
	_camera.position = _battle.hero.position.round()
	queue_redraw()


## Draws the floor, then souls, units, powers and effects over it.
func _draw() -> void:
	if _battle == null:
		return
	var screen := get_viewport_rect().size
	var visible_area := Rect2(_camera.position - screen / 2.0, screen)
	draw_texture_rect_region(_floor, visible_area, visible_area)
	_draw_souls(visible_area)
	_draw_mark()
	_draw_units(visible_area.grow(48.0))
	_draw_mark_edge()
	_draw_powers()
	_draw_effects()


## Draws the souls on screen, bobbing.
func _draw_souls(area: Rect2) -> void:
	var gem := Sprites.texture("Items/Resource/GemPurple.png")
	for soul in _battle.souls:
		if area.has_point(soul.position):
			var bob := sin(_battle.time * 4.0 + soul.position.x) * 1.5
			var at: Vector2 = (soul.position + Vector2(0.0, bob)).round()
			draw_texture_rect(gem, Rect2(at - Vector2(5, 5), Vector2(10, 10)), false)


## Draws where the boss is about to strike. The inside fills up as the blow
## gets closer.
func _draw_mark() -> void:
	if not _is_marked():
		return
	var slam := _battle.boss.slam
	var center: Vector2 = slam.position.round()
	var progress: float = 1.0 - slam.left / Enemies.SLAM_WARNING
	draw_circle(center, Enemies.SLAM_RADIUS, Color(MARK_COLOR, 0.2))
	draw_circle(center, Enemies.SLAM_RADIUS * clampf(progress, 0.0, 1.0), Color(MARK_COLOR, 0.3))


## Draws the edge of the mark over the units, or the horde would hide it.
func _draw_mark_edge() -> void:
	if _is_marked():
		draw_arc(_battle.boss.slam.position.round(), Enemies.SLAM_RADIUS, 0.0, TAU, 48, MARK_COLOR, 2.0)


## Tells whether the boss is about to strike.
func _is_marked() -> bool:
	return _battle.boss != null and _battle.boss.is_slamming()


## What the boss is doing, as the {kind, time} of its picture: walking,
## preparing the blow or striking.
func boss_pose() -> Dictionary:
	var boss := _battle.boss
	if boss.is_slamming():
		var progress: float = 1.0 - boss.slam.left / Enemies.SLAM_WARNING
		return {kind = &"shuten_charge", time = Sprites.time_at(&"shuten_charge", progress)}
	for effect in _effects:
		if effect.type == &"slam":
			var progress: float = effect.age / LIFETIMES[&"slam"]
			return {kind = &"shuten_attack", time = Sprites.time_at(&"shuten_attack", progress)}
	return {kind = &"shuten", time = _battle.time}


## Draws shadows first, then units from back to front.
func _draw_units(area: Rect2) -> void:
	var units: Array[Unit] = []
	for enemy in _battle.enemies:
		if area.has_point(enemy.position):
			units.append(enemy)
	units.append_array(_battle.army.units)
	units.sort_custom(func(a: Unit, b: Unit) -> bool: return _feet(a) < _feet(b))
	# Always on top, so the player never loses sight of the hero in the horde.
	units.append(_battle.hero)
	var shadow := Sprites.texture("Actor/Character/Shadow.png")
	for unit in units:
		var width := unit.radius * 2.0
		var at := unit.position.round() + Vector2(-width / 2.0, unit.radius - 2.0)
		draw_texture_rect(shadow, Rect2(at.round(), Vector2(width, width * 0.55).round()), false)
	for soldier in _battle.army.units:
		_draw_ring(soldier)
	for unit in units:
		_draw_unit(unit)
	for soldier in _battle.army.units:
		_draw_health(soldier)


## Draws the ring on the ground that marks a soldier.
func _draw_ring(soldier: Unit) -> void:
	var ground := Vector2(soldier.position.x, _feet(soldier)).round()
	draw_set_transform(ground, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, soldier.radius + 3.0, 0.0, TAU, 20, RING_COLOR, 2.0)
	draw_set_transform(Vector2.ZERO)


## Draws a small health bar over a wounded soldier.
func _draw_health(soldier: Unit) -> void:
	if soldier.hp >= soldier.max_hp:
		return
	var at := soldier.position.round() + Vector2(-6.0, -13.0)
	draw_rect(Rect2(at, Vector2(12, 2)).grow(1.0), GameUi.INK)
	draw_rect(Rect2(at, Vector2(ceilf(12.0 * soldier.hp / soldier.max_hp), 2)), HEALTH_COLOR)


## Height of the ground under a unit, used to sort them.
func _feet(unit: Unit) -> float:
	return unit.position.y + unit.radius


## Draws one unit standing on its feet, tinted if it was just hit.
func _draw_unit(unit: Unit) -> void:
	var is_hero := unit == _battle.hero
	var facing := _hero_facing if is_hero else _battle.hero.position - unit.position
	# Spreads the steps out, so the horde does not march in time.
	var time := _battle.time + (unit.get_instance_id() % 97) * 0.13
	if is_hero:
		time = _battle.time if _hero_walking else 0.0
	elif _soldiers.has(unit):
		facing = _soldiers[unit].facing
		time = time if _soldiers[unit].walking else 0.0
	var pose := {kind = unit.kind, time = time}
	if _battle.is_boss(unit):
		pose = boss_pose()
	var frame := Sprites.frame(pose.kind, facing, pose.time)
	var size: Vector2 = frame.region.size
	var feet := Vector2(unit.position.x, _feet(unit) + 2.0 + frame.margin)
	var target := Rect2((feet - Vector2(size.x / 2.0, size.y)).round(), size)
	if frame.flipped:
		target.size.x = -size.x
	var color := Color.WHITE
	if _flashes.has(unit):
		color = HURT_COLOR if is_hero or _soldiers.has(unit) else FLASH_COLOR
	draw_texture_rect_region(frame.texture, target, frame.region, color)


## Draws the barrier, the fox fires and the talismans in flight.
func _draw_powers() -> void:
	if _battle.powers.is_barrier_up(_battle):
		var glow := BARRIER_COLOR
		glow.a = 0.65 + 0.2 * sin(_battle.time * 4.0)
		draw_arc(_battle.hero.position.round(), BARRIER_RADIUS, 0.0, TAU, 28, glow, 1.5)
	var size := Vector2(_fox_fire.get_width() / float(FIRE_FRAMES), _fox_fire.get_height())
	var fires := _battle.powers.orbit_positions(_battle)
	for i in fires.size():
		var step := FIRE_LOOP.x + (int(_battle.time * FIRE_FPS) + i) % (FIRE_LOOP.y - FIRE_LOOP.x)
		var target := Rect2((fires[i] - size).round(), size * 2.0)
		draw_texture_rect_region(_fox_fire, target, Rect2(Vector2(step * size.x, 0.0), size))
	var paper := Sprites.texture("Items/Object/Paper.png")
	for ofuda in _battle.powers.projectiles:
		var to_target: Vector2 = ofuda.target.position - ofuda.position
		draw_set_transform(ofuda.position.round(), to_target.angle())
		draw_texture_rect(paper, Rect2(-OFUDA_SIZE / 2.0, OFUDA_SIZE), false)
	draw_set_transform(Vector2.ZERO)


## Draws sword swings, lightning, the blow of the boss and smoke, with damage numbers on top.
func _draw_effects() -> void:
	for effect in _effects:
		var progress: float = effect.age / LIFETIMES[effect.type]
		match effect.type:
			&"swing":
				var angle: float = effect.direction.angle()
				_draw_strip("FX/Attack/SlashCurved/SpriteSheet.png", 4, progress,
						_battle.hero.position + effect.direction * 6.0, angle, _swing_zoom())
			&"block":
				var ring := BARRIER_COLOR
				ring.a = 1.0 - progress
				draw_arc(_battle.hero.position.round(), BARRIER_RADIUS * (1.0 + progress), 0.0, TAU, 28, ring, 3.0)
			&"bolt":
				var glow := BOLT_GLOW
				glow.a *= 1.0 - progress
				draw_circle(effect.position.round(), Spells.RAIJIN_RADIUS, glow)
				# The sheet is 28 px tall: its lower end touches the target.
				_draw_strip("FX/Elemental/Thunder/SpriteSheet.png", 8, progress,
						effect.position + Vector2(0.0, -14.0 * BOLT_ZOOM), 0.0, BOLT_ZOOM)
			&"slam":
				var shock := MARK_COLOR.lightened(0.5)
				shock.a = 1.0 - progress
				draw_circle(effect.position.round(), Enemies.SLAM_RADIUS, Color(shock, shock.a * 0.5))
				draw_arc(effect.position.round(), Enemies.SLAM_RADIUS * (1.0 + 0.25 * progress), 0.0, TAU, 48, shock, 3.0)
			&"ally_attack":
				_draw_attack(effect, progress)
			&"death", &"ally_death":
				_draw_strip("FX/Smoke/Smoke/SpriteSheet.png", 6, progress, effect.position, 0.0, 1.0)
	var numbers := _effects.filter(func(effect: Dictionary) -> bool: return effect.has("amount"))
	for effect: Dictionary in numbers.slice(-MAX_NUMBERS):
		_draw_number(effect, NUMBER_COLOR if effect.type == &"hit" else HERO_NUMBER_COLOR)


## The sword stroke grows with its reach.
func _swing_zoom() -> float:
	return SWING_ZOOM * _battle.hero.reach / Characters.KATANA_REACH


## Draws a soldier's weapon thrust at the target, and the arrow of an archer.
func _draw_attack(effect: Dictionary, progress: float) -> void:
	var soldier: Unit = effect.unit
	var weapon := WEAPONS[soldier.kind]
	var picture := Sprites.texture(weapon.path)
	var direction := soldier.position.direction_to(effect.to)
	var is_archer := soldier.kind == &"yumi"
	var thrust := 8.0 if is_archer else 8.0 + 8.0 * sin(progress * PI)
	draw_set_transform((soldier.position + direction * thrust).round(), direction.angle() + weapon.angle)
	draw_texture(picture, -picture.get_size() / 2.0)
	if is_archer:
		var arrow := Sprites.texture(ARROW)
		var at: Vector2 = effect.position.lerp(effect.to, progress)
		draw_set_transform(at.round(), direction.angle())
		draw_texture(arrow, -arrow.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO)


## Draws one frame of an effect whose frames are side by side.
func _draw_strip(path: String, frames: int, progress: float, at: Vector2, angle: float, zoom: float) -> void:
	var sheet := Sprites.texture(path)
	var size := Vector2(sheet.get_width() / float(frames), sheet.get_height())
	var step := mini(int(progress * frames), frames - 1)
	draw_set_transform(at.round(), angle, Vector2(zoom, zoom))
	draw_texture_rect_region(sheet, Rect2(-size / 2.0, size), Rect2(Vector2(step * size.x, 0.0), size))
	draw_set_transform(Vector2.ZERO)


## Draws a damage number that rises and fades.
func _draw_number(effect: Dictionary, color: Color) -> void:
	var progress: float = effect.age / LIFETIMES[effect.type]
	var at: Vector2 = (effect.position + Vector2(-4.0, -12.0 - 12.0 * progress)).round()
	color.a = minf(1.0, 2.0 - 2.0 * progress)
	var text := str(roundi(effect.amount))
	draw_string_outline(GameUi.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameUi.SMALL, 2, Color(0, 0, 0, color.a))
	draw_string(GameUi.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameUi.SMALL, color)


## The pack's fire is orange. Swapping red and blue turns it ghostly.
func _make_fox_fire() -> Texture2D:
	var image := Sprites.texture("FX/Particle/Fire.png").get_image()
	image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	for x in image.get_width():
		for y in image.get_height():
			var color := image.get_pixel(x, y)
			image.set_pixel(x, y, Color(color.b, maxf(color.g, 0.6), color.r, color.a))
	return ImageTexture.create_from_image(image)


## One big picture of grass that repeats, so the floor costs a single draw.
static func make_floor() -> Texture2D:
	var tileset := Sprites.texture("Backgrounds/Tilesets/TilesetFloor.png").get_image()
	tileset.decompress()
	tileset.convert(Image.FORMAT_RGBA8)
	var side := FLOOR_TILES * TILE
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for x in FLOOR_TILES:
		for y in FLOOR_TILES:
			var tile := GRASS
			if rng.randf() < TUFT_CHANCE:
				tile = TUFTS[rng.randi() % TUFTS.size()]
			image.blit_rect(tileset, Rect2i(tile, Vector2i(TILE, TILE)), Vector2i(x, y) * TILE)
	return ImageTexture.create_from_image(image)
