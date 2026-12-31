class_name Battle
extends RefCounted
## One night. Advances with tick() and knows nothing about scenes, drawing or
## input, so tests and simulations can run it on its own.

enum Outcome { RUNNING, WON, LOST }

## Longer frames slow the night down instead of making units jump.
const MAX_DELTA := 0.05
## Absorbs rounding, so an attack is not one tick late.
const READY := 0.0001
const LARGEST_RADIUS := 20.0
const TOUCH_MARGIN := 1.0
const SEPARATION_SPEED := 60.0

var rng := RandomNumberGenerator.new()
var grid := SpatialGrid.new()
var spawner := Spawner.new()
var hero := Hero.make()
var progression := Progression.new()
var powers := Powers.new()
## Upgrades to choose from. The night waits while there are any.
var pending: Array[StringName] = []
var enemies: Array[Unit] = []
## Experience on the ground: {position, xp}.
var souls: Array[Dictionary] = []
## What happened during the last tick, for drawing and sound. Each one has a
## type and a position.
var events: Array[Dictionary] = []
var time := 0.0
var kills := 0
var outcome := Outcome.RUNNING
## Whether new enemies keep coming.
var spawning := true

var _has_dead := false


## The same seed always gives the same night.
func _init(night_seed: int) -> void:
	rng.seed = night_seed


## [param move] is the direction the player holds.
func tick(delta: float, move: Vector2) -> void:
	if outcome != Outcome.RUNNING or not pending.is_empty():
		return
	delta = minf(delta, MAX_DELTA)
	events.clear()
	time += delta
	spawner.tick(self, delta)
	hero.position += move.limit_length(1.0) * hero.speed * delta
	_rebuild_grid()
	_move_enemies(delta)
	_rebuild_grid()
	_swing_katana(delta)
	powers.tick(self, delta)
	_touch_hero(delta)
	_remove_dead()
	_collect_souls()
	if not hero.is_alive():
		outcome = Outcome.LOST
	else:
		_level_up()


## Takes one of the [member pending] upgrades. Ignores anything else.
func choose(id: StringName) -> void:
	if not pending.has(id):
		return
	pending.clear()
	progression.ranks[id] = progression.rank(id) + 1
	_apply_upgrade(id)
	_level_up()


## Returns null when nobody is within [param radius].
func nearest_enemy(from: Vector2, radius: float) -> Unit:
	var nearest: Unit = null
	var best := INF
	for enemy: Unit in grid.query(from, radius):
		var distance := from.distance_squared_to(enemy.position)
		if enemy.is_alive() and distance < best:
			best = distance
			nearest = enemy
	return nearest


## Every hit on an enemy goes through here, so each one is counted once.
func damage_enemy(enemy: Unit, amount: float) -> void:
	if not enemy.is_alive():
		return
	events.append({type = &"hit", position = enemy.position, amount = amount, unit = enemy})
	if not enemy.hurt(amount):
		return
	_has_dead = true
	kills += 1
	events.append({type = &"death", position = enemy.position, kind = enemy.kind})
	if enemy.xp > 0:
		souls.append({position = enemy.position, xp = enemy.xp})


## Picks up the souls near the hero and adds their experience.
func _collect_souls() -> void:
	var left: Array[Dictionary] = []
	for soul in souls:
		if hero.position.distance_to(soul.position) <= Hero.PICKUP_RADIUS:
			progression.xp += soul.xp
			events.append({type = &"soul", position = soul.position})
		else:
			left.append(soul)
	souls = left


## Stops at the first level that brings a choice. choose() goes on from there.
func _level_up() -> void:
	while pending.is_empty() and progression.try_level_up():
		events.append({type = &"level_up", position = hero.position})
		pending = progression.offer(rng, Upgrades.DATA)
		if pending.is_empty():
			_heal_hero(Upgrades.CONSOLATION_HEAL)


## Restores health, never above the maximum.
func _heal_hero(amount: float) -> void:
	hero.hp = minf(hero.hp + amount, hero.max_hp)


## Updates the hero's numbers for the current rank of an upgrade.
func _apply_upgrade(id: StringName) -> void:
	var base := Hero.make()
	var amount: float = Upgrades.DATA[id].amount
	var total := amount * progression.rank(id)
	match id:
		&"edge":
			hero.damage = base.damage * (1.0 + total)
		&"iai":
			hero.cooldown = base.cooldown * (1.0 - total)
		&"step":
			hero.speed = base.speed * (1.0 + total)
		&"hara":
			hero.max_hp += amount
			_heal_hero(amount)


## Puts every enemy in the grid at its current position.
func _rebuild_grid() -> void:
	grid.clear()
	for enemy in enemies:
		grid.insert(enemy, enemy.position)


## Moves enemies towards the hero, keeping them from piling up.
func _move_enemies(delta: float) -> void:
	for enemy in enemies:
		var to_hero := hero.position - enemy.position
		var gap := maxf(to_hero.length() - enemy.radius - hero.radius, 0.0)
		var advance := to_hero.normalized() * minf(enemy.speed * delta, gap)
		var push := _separation(enemy).limit_length(SEPARATION_SPEED * delta)
		enemy.position += advance + push


## How far to step to stop overlapping others. Small units give way to big ones.
func _separation(enemy: Unit) -> Vector2:
	var push := Vector2.ZERO
	for other: Unit in grid.query(enemy.position, enemy.radius + LARGEST_RADIUS):
		if other == enemy:
			continue
		var away := enemy.position - other.position
		var space := enemy.radius + other.radius
		var overlap := space - away.length()
		if overlap <= 0.0:
			continue
		if away.is_zero_approx():
			away = Vector2.from_angle(rng.randf() * TAU)
		push += away.normalized() * overlap * (other.radius / space)
	return push


## Strikes everyone in an arc towards the nearest enemy in reach.
func _swing_katana(delta: float) -> void:
	if not _is_ready(hero, delta):
		return
	var target := nearest_enemy(hero.position, hero.reach)
	if target == null:
		return
	hero.cd_left = hero.cooldown
	var direction := hero.position.direction_to(target.position)
	events.append({type = &"swing", position = hero.position, direction = direction})
	for enemy: Unit in grid.query(hero.position, hero.reach):
		var angle := direction.angle_to(enemy.position - hero.position)
		if absf(angle) <= Hero.KATANA_ARC / 2.0:
			damage_enemy(enemy, hero.damage)


## Hurts the hero with every enemy that touches them.
func _touch_hero(delta: float) -> void:
	for enemy in enemies:
		var ready := _is_ready(enemy, delta)
		if not ready or not enemy.is_alive():
			continue
		var touch := enemy.radius + hero.radius + TOUCH_MARGIN
		if enemy.position.distance_to(hero.position) > touch:
			continue
		enemy.cd_left = enemy.cooldown
		hero.hurt(enemy.damage)
		events.append({type = &"hero_hit", position = hero.position, amount = enemy.damage})


## Takes dead enemies out of the night.
func _remove_dead() -> void:
	if _has_dead:
		enemies = enemies.filter(func(enemy: Unit) -> bool: return enemy.is_alive())
		_has_dead = false


## Counts down to the next attack and tells whether it can happen now.
func _is_ready(unit: Unit, delta: float) -> bool:
	unit.cd_left = maxf(unit.cd_left - delta, 0.0)
	return unit.cd_left <= READY
