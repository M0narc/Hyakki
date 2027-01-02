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

## Who faces the night, as an id of [Characters].
var character: StringName
var rng := RandomNumberGenerator.new()
var grid := SpatialGrid.new()
var spawner := Spawner.new()
var hero: Unit
var progression := Progression.new()
var powers := Powers.new()
var army := Army.new()
## Upgrades to choose from. The night waits while there are any.
var pending: Array[StringName] = []
var enemies: Array[Unit] = []
## Null until the end of the night.
var boss: Boss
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


## The same seed and character always give the same night.
func _init(night_seed: int, who: StringName = &"bushi") -> void:
	rng.seed = night_seed
	character = who
	hero = Characters.make(who)
	var ranks: Dictionary = Characters.DATA[who].ranks
	for id: StringName in ranks:
		for i in ranks[id]:
			_take(id)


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
	army.tick(self, delta)
	_touch(delta)
	if boss != null:
		boss.tick(self, delta)
	_remove_dead()
	army.bury_fallen(self)
	_collect_souls()
	if not hero.is_alive():
		outcome = Outcome.LOST
	elif boss != null and not boss.unit.is_alive():
		outcome = Outcome.WON
	else:
		_level_up()


## Takes one of the [member pending] upgrades. Ignores anything else.
func choose(id: StringName) -> void:
	if not pending.has(id):
		return
	pending.clear()
	_take(id)
	_level_up()


## Switches the army between staying close and going after enemies. Only the
## commander gives orders.
func toggle_order() -> void:
	if _path() != &"army":
		return
	army.order = Army.Order.ESCORT if army.order == Army.Order.CHARGE else Army.Order.CHARGE


## Brings the boss in. There is never more than one alive.
func summon_boss(position: Vector2) -> void:
	if boss != null and boss.unit.is_alive():
		return
	boss = Boss.new(position)
	enemies.append(boss.unit)


## Tells the boss apart from the horde.
func is_boss(unit: Unit) -> bool:
	return boss != null and boss.unit == unit


## Living enemies at that distance or closer.
func alive_within(position: Vector2, radius: float) -> Array[Unit]:
	var alive: Array[Unit] = []
	for enemy: Unit in grid.query(position, radius):
		if enemy.is_alive():
			alive.append(enemy)
	return alive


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
	_heal_hero(Upgrades.DATA[&"zanshin"].amount * progression.rank(&"zanshin"))
	events.append({type = &"death", position = enemy.position, kind = enemy.kind})
	if enemy.xp > 0:
		souls.append({position = enemy.position, xp = enemy.xp})


## Every hit on the hero or a soldier goes through here.
func hurt_ally(ally: Unit, amount: float) -> void:
	ally.hurt(amount)
	var type := &"hero_hit" if ally == hero else &"ally_hit"
	events.append({type = type, position = ally.position, amount = amount, unit = ally})


## Picks up the souls near the hero and adds their experience.
func _collect_souls() -> void:
	var left: Array[Dictionary] = []
	for soul in souls:
		if hero.position.distance_to(soul.position) <= Characters.PICKUP_RADIUS:
			progression.xp += soul.xp
			events.append({type = &"soul", position = soul.position})
		else:
			left.append(soul)
	souls = left


## Stops at the first level that brings a choice. choose() goes on from there.
func _level_up() -> void:
	while pending.is_empty() and progression.try_level_up():
		events.append({type = &"level_up", position = hero.position})
		pending = progression.offer(rng, Upgrades.of_path(_path()))
		if pending.is_empty():
			_heal_hero(Upgrades.CONSOLATION_HEAL)


## Restores health, never above the maximum.
func _heal_hero(amount: float) -> void:
	hero.hp = minf(hero.hp + amount, hero.max_hp)


## The only path whose upgrades this character is offered.
func _path() -> StringName:
	return Characters.DATA[character].path


## Adds one rank of an upgrade.
func _take(id: StringName) -> void:
	progression.ranks[id] = progression.rank(id) + 1
	_apply_upgrade(id)


## Puts a rank that was just taken into effect. Powers read theirs directly.
func _apply_upgrade(id: StringName) -> void:
	var base := Characters.make(character)
	var amount: float = Upgrades.DATA[id].amount
	var total := amount * progression.rank(id)
	match id:
		&"edge":
			hero.damage = base.damage * (1.0 + total)
		&"iai":
			hero.cooldown = base.cooldown * (1.0 - total)
		&"step":
			hero.speed = base.speed * (1.0 + total)
		&"odachi":
			hero.reach = base.reach * (1.0 + total)
		&"hara":
			hero.max_hp += amount
			_heal_hero(amount)
		&"yari", &"yumi", &"samurai":
			army.recruit(id, self)
		&"sashimono", &"taiko":
			army.improve(self)


## Puts every enemy in the grid at its current position.
func _rebuild_grid() -> void:
	grid.clear()
	for enemy in enemies:
		grid.insert(enemy, enemy.position)


## Moves enemies towards whoever they are after, keeping them from piling up.
func _move_enemies(delta: float) -> void:
	for enemy in enemies:
		var prey := _prey_of(enemy)
		var to_prey := prey.position - enemy.position
		var gap := maxf(to_prey.length() - enemy.radius - prey.radius, 0.0)
		var advance := to_prey.normalized() * minf(enemy.speed * delta, gap)
		if is_boss(enemy) and boss.is_slamming():
			advance = Vector2.ZERO
		var push := _separation(enemy).limit_length(SEPARATION_SPEED * delta)
		enemy.position += advance + push


## Whoever is closest: the hero, or a soldier near enough to be noticed.
func _prey_of(enemy: Unit) -> Unit:
	var prey := hero
	var best := enemy.position.distance_squared_to(hero.position)
	for soldier in army.units:
		var distance := enemy.position.distance_squared_to(soldier.position)
		if distance < best and distance <= Allies.NOTICE_DISTANCE ** 2 and soldier.is_alive():
			best = distance
			prey = soldier
	return prey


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
	if hero.damage <= 0.0 or not is_ready(hero, delta):
		return
	var target := nearest_enemy(hero.position, hero.reach)
	if target == null:
		return
	hero.cd_left = hero.cooldown
	var direction := hero.position.direction_to(target.position)
	events.append({type = &"swing", position = hero.position, direction = direction})
	for enemy: Unit in grid.query(hero.position, hero.reach):
		var angle := direction.angle_to(enemy.position - hero.position)
		if absf(angle) <= Characters.KATANA_ARC / 2.0:
			damage_enemy(enemy, hero.damage)


## Makes every enemy hurt the hero or soldier it touches.
func _touch(delta: float) -> void:
	for enemy in enemies:
		var ready := is_ready(enemy, delta)
		if not ready or not enemy.is_alive():
			continue
		var prey := _prey_of(enemy)
		var touch := enemy.radius + prey.radius + TOUCH_MARGIN
		if enemy.position.distance_to(prey.position) > touch:
			continue
		enemy.cd_left = enemy.cooldown
		if prey == hero and powers.block_hit(self):
			continue
		hurt_ally(prey, enemy.damage)


## Takes dead enemies out of the night.
func _remove_dead() -> void:
	if _has_dead:
		enemies = enemies.filter(func(enemy: Unit) -> bool: return enemy.is_alive())
		_has_dead = false


## Counts down to the next attack and tells whether it can happen now.
static func is_ready(unit: Unit, delta: float) -> bool:
	unit.cd_left = maxf(unit.cd_left - delta, 0.0)
	return unit.cd_left <= READY
