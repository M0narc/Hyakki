class_name Army
extends RefCounted
## The army path: soldiers that fight next to the hero and return when they
## fall.

enum Order { ESCORT, CHARGE }

var units: Array[Unit] = []
## Soldiers on their way back: {kind, left}, with the seconds left.
var fallen: Array[Dictionary] = []
var order := Order.ESCORT


## Adds a soldier next to the hero.
func recruit(kind: StringName, battle: Battle) -> void:
	var direction := Vector2.from_angle(battle.rng.randf() * TAU)
	var position := battle.hero.position + direction * Allies.POST_DISTANCE
	units.append(_make(kind, position, battle))


## Brings back the fallen, then moves the soldiers and makes them attack.
func tick(battle: Battle, delta: float) -> void:
	_return_fallen(battle, delta)
	if units.is_empty():
		return
	var enemies := battle.alive_within(battle.hero.position, _range())
	for i in units.size():
		var soldier := units[i]
		var target := _nearest(soldier, enemies)
		var ready := Battle.is_ready(soldier, delta)
		if target == null:
			var post := Vector2.from_angle(TAU * i / units.size()) * Allies.POST_DISTANCE
			_walk(soldier, battle.hero.position + post, 0.0, delta)
			continue
		var reach := maxf(soldier.reach, soldier.radius + target.radius + Battle.TOUCH_MARGIN)
		_walk(soldier, target.position, reach, delta)
		# The margin keeps rounding from leaving a soldier just out of reach.
		if ready and soldier.position.distance_to(target.position) <= reach + Battle.READY:
			_attack(battle, soldier, target)
	_spread(battle, delta)


## Takes the dead out of the army and starts their wait.
func bury_fallen(battle: Battle) -> void:
	var wait: float = Allies.RETURN_TIME - Upgrades.DATA[&"jinkai"].amount * battle.progression.rank(&"jinkai")
	for soldier in units:
		if not soldier.is_alive():
			fallen.append({kind = soldier.kind, left = wait})
			battle.events.append({type = &"ally_death", position = soldier.position})
	units = units.filter(func(soldier: Unit) -> bool: return soldier.is_alive())


## Gives the soldiers already here what the last rank of the banner or the
## drum adds.
func improve(battle: Battle) -> void:
	for soldier in units:
		var better := _make(soldier.kind, soldier.position, battle)
		soldier.hp += better.max_hp - soldier.max_hp
		soldier.max_hp = better.max_hp
		soldier.damage = better.damage
		soldier.cooldown = better.cooldown


## Creates a soldier with the improvements the army has now.
func _make(kind: StringName, position: Vector2, battle: Battle) -> Unit:
	var ranks := battle.progression
	return Allies.make(kind, position, ranks.rank(&"sashimono"), ranks.rank(&"taiko"))


## How far from the hero the current order lets the soldiers fight.
func _range() -> float:
	return Allies.CHARGE_RANGE if order == Order.CHARGE else Allies.ESCORT_RANGE


## Counts down the wait of the fallen and recruits those who are due.
func _return_fallen(battle: Battle, delta: float) -> void:
	var waiting: Array[Dictionary] = []
	for soldier in fallen:
		soldier.left -= delta
		if soldier.left <= Battle.READY:
			recruit(soldier.kind, battle)
		else:
			waiting.append(soldier)
	fallen = waiting


## The living enemy closest to a soldier, or null.
func _nearest(soldier: Unit, enemies: Array[Unit]) -> Unit:
	var nearest: Unit = null
	var best := INF
	for enemy in enemies:
		var distance := soldier.position.distance_squared_to(enemy.position)
		if distance < best and enemy.is_alive():
			best = distance
			nearest = enemy
	return nearest


## Walks towards a place and stops at the given distance from it.
func _walk(soldier: Unit, to: Vector2, stop_at: float, delta: float) -> void:
	var left := maxf(soldier.position.distance_to(to) - stop_at, 0.0)
	var advance := minf(soldier.speed * delta, left)
	soldier.position = soldier.position.move_toward(to, advance)


## Hurts the target and starts the wait until the next attack.
func _attack(battle: Battle, soldier: Unit, target: Unit) -> void:
	soldier.cd_left = soldier.cooldown
	battle.events.append({
		type = &"ally_attack",
		position = soldier.position,
		to = target.position,
		unit = soldier,
	})
	battle.damage_enemy(target, soldier.damage)


## Pushes apart soldiers that stand on each other.
func _spread(battle: Battle, delta: float) -> void:
	for soldier in units:
		var push := Vector2.ZERO
		for other in units:
			if other == soldier:
				continue
			var away := soldier.position - other.position
			var overlap := soldier.radius + other.radius - away.length()
			if overlap <= 0.0:
				continue
			if away.is_zero_approx():
				away = Vector2.from_angle(battle.rng.randf() * TAU)
			push += away.normalized() * overlap / 2.0
		soldier.position += push.limit_length(minf(soldier.speed, Battle.SEPARATION_SPEED) * delta)
