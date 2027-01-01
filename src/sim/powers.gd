class_name Powers
extends RefCounted
## The Onmyodo path: talismans, fox fires, lightning and the barrier. How many
## of each comes from the upgrade ranks.

## Talismans in flight: {position, target, damage}.
var projectiles: Array[Dictionary] = []

var _ofuda_wait := 0.0
var _raijin_wait := 0.0
var _barrier_wait := 0.0
## For each fire, enemy to the moment it can be burnt again.
var _burns: Array[Dictionary] = []


## Advances every power by one step.
func tick(battle: Battle, delta: float) -> void:
	_fly(battle, delta)
	_throw_ofuda(battle, delta)
	_burn(battle)
	_strike_raijin(battle, delta)
	_barrier_wait = maxf(_barrier_wait - delta, 0.0)


## Tells whether the barrier is ready to stop a hit.
func is_barrier_up(battle: Battle) -> bool:
	return battle.progression.rank(&"kekkai") > 0 and _barrier_wait <= Battle.READY


## Spends the barrier on a hit. Returns false if it was not up.
func block_hit(battle: Battle) -> bool:
	if not is_barrier_up(battle):
		return false
	var extra_ranks := battle.progression.rank(&"kekkai") - 1
	_barrier_wait = Spells.KEKKAI_COOLDOWN - Upgrades.DATA[&"kekkai"].amount * extra_ranks
	battle.events.append({type = &"block", position = battle.hero.position})
	return true


## Where the fox fires are now, evenly spread around the hero.
func orbit_positions(battle: Battle) -> Array[Vector2]:
	var fires: Array[Vector2] = []
	var count := battle.progression.rank(&"kitsunebi")
	var turned := battle.time / Spells.KITSUNEBI_TURN
	for i in count:
		var direction := Vector2.from_angle(TAU * (turned + i / float(count)))
		fires.append(battle.hero.position + direction * Spells.KITSUNEBI_ORBIT)
	return fires


## Moves the talismans. One that loses its target looks for another nearby.
func _fly(battle: Battle, delta: float) -> void:
	var flying: Array[Dictionary] = []
	for ofuda in projectiles:
		if not ofuda.target.is_alive():
			ofuda.target = battle.nearest_enemy(ofuda.position, Spells.OFUDA_RANGE)
			if ofuda.target == null:
				continue
		var target: Unit = ofuda.target
		ofuda.position = ofuda.position.move_toward(target.position, Spells.OFUDA_SPEED * delta)
		if ofuda.position.distance_to(target.position) <= target.radius:
			battle.damage_enemy(target, ofuda.damage)
		else:
			flying.append(ofuda)
	projectiles = flying


## Throws a volley at the nearest enemies, sharing them out.
func _throw_ofuda(battle: Battle, delta: float) -> void:
	_ofuda_wait = maxf(_ofuda_wait - delta, 0.0)
	var count := battle.progression.rank(&"ofuda")
	if count == 0 or _ofuda_wait > Battle.READY:
		return
	var from := battle.hero.position
	var targets := battle.alive_within(from, Spells.OFUDA_RANGE)
	if targets.is_empty():
		return
	targets.sort_custom(func(a: Unit, b: Unit) -> bool:
		return from.distance_squared_to(a.position) < from.distance_squared_to(b.position))
	_ofuda_wait = _hastened(battle, Spells.OFUDA_COOLDOWN)
	for i in count:
		projectiles.append({
			position = from,
			target = targets[i % targets.size()],
			damage = _scaled(battle, Spells.OFUDA_DAMAGE),
		})


## Burns every enemy that touches a fox fire.
func _burn(battle: Battle) -> void:
	var fires := orbit_positions(battle)
	_burns.resize(fires.size())
	for i in fires.size():
		var burnt := _burns[i]
		for enemy: Unit in burnt.keys():
			if battle.time >= burnt[enemy] - Battle.READY:
				burnt.erase(enemy)
		var reach := Spells.KITSUNEBI_RADIUS + Battle.LARGEST_RADIUS
		for enemy in battle.alive_within(fires[i], reach):
			var touch := Spells.KITSUNEBI_RADIUS + enemy.radius
			if burnt.has(enemy) or fires[i].distance_to(enemy.position) > touch:
				continue
			burnt[enemy] = battle.time + _hastened(battle, Spells.KITSUNEBI_COOLDOWN)
			battle.damage_enemy(enemy, _scaled(battle, Spells.KITSUNEBI_DAMAGE))


## Drops lightning on random enemies in range, a different one each if possible.
func _strike_raijin(battle: Battle, delta: float) -> void:
	_raijin_wait = maxf(_raijin_wait - delta, 0.0)
	var count := battle.progression.rank(&"raijin")
	if count == 0 or _raijin_wait > Battle.READY:
		return
	var targets := battle.alive_within(battle.hero.position, Spells.RAIJIN_RANGE)
	if targets.is_empty():
		return
	_raijin_wait = _hastened(battle, Spells.RAIJIN_COOLDOWN)
	var left := targets.duplicate()
	for i in count:
		if left.is_empty():
			left = targets.duplicate()
		var target: Unit = left.pop_at(battle.rng.randi_range(0, left.size() - 1))
		battle.events.append({type = &"bolt", position = target.position})
		for enemy in battle.alive_within(target.position, Spells.RAIJIN_RADIUS):
			battle.damage_enemy(enemy, _scaled(battle, Spells.RAIJIN_DAMAGE))


## Damage of a power with the bonus of the seal.
func _scaled(battle: Battle, damage: float) -> float:
	return damage * (1.0 + Upgrades.DATA[&"seal"].amount * battle.progression.rank(&"seal"))


## Wait of a power with the bonus of Kuji-in.
func _hastened(battle: Battle, wait: float) -> float:
	return wait * (1.0 - Upgrades.DATA[&"kujiin"].amount * battle.progression.rank(&"kujiin"))
