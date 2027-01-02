class_name Spawner
extends RefCounted
## Brings enemies in around the hero.

## Part of the next enemy still to come, as rates are not whole numbers.
var _due := 0.0


## Enemies per second at that moment of the night.
static func rate_at(time: float) -> float:
	var rate := 0.0
	for from: float in Waves.RATES:
		if time >= from:
			rate = Waves.RATES[from]
	return rate


## Kinds of enemy that can appear at that moment of the night.
static func kinds_at(time: float) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for kind: StringName in Enemies.DATA:
		var data := Enemies.DATA[kind]
		if data.weight > 0.0 and time >= data.from:
			kinds.append(kind)
	return kinds


## Brings in the enemies due since the last tick. Once it is time for the
## boss, only the boss.
func tick(battle: Battle, delta: float) -> void:
	_bring_back_lost(battle)
	if not battle.spawning:
		return
	if battle.time >= Enemies.DATA[&"shuten"].from:
		if battle.boss == null:
			battle.summon_boss(_spawn_point(battle))
		return
	_due += rate_at(battle.time) * delta
	while _due >= 1.0:
		_due -= 1.0
		if battle.enemies.size() < Waves.MAX_ALIVE:
			var kind := _pick_kind(battle)
			battle.enemies.append(Enemies.make(kind, _spawn_point(battle)))


## Moves enemies left far behind back around the hero, except the boss.
func _bring_back_lost(battle: Battle) -> void:
	for enemy in battle.enemies:
		if enemy.position.distance_to(battle.hero.position) > Waves.LOST_DISTANCE and not battle.is_boss(enemy):
			enemy.position = _spawn_point(battle)


## Random point at spawning distance from the hero.
func _spawn_point(battle: Battle) -> Vector2:
	var direction := Vector2.from_angle(battle.rng.randf() * TAU)
	return battle.hero.position + direction * Waves.SPAWN_DISTANCE


## Draws a kind of enemy, common ones more often.
func _pick_kind(battle: Battle) -> StringName:
	var kinds := kinds_at(battle.time)
	var weights := PackedFloat32Array()
	for kind in kinds:
		weights.append(Enemies.DATA[kind].weight)
	return kinds[battle.rng.rand_weighted(weights)]
