extends TestCase

const STEP := 0.05


## A night where no enemies come on their own.
func _battle() -> Battle:
	var battle := Battle.new(1)
	battle.spawning = false
	return battle


## Drops a soul on the ground.
func _soul(battle: Battle, position: Vector2, xp: int) -> void:
	battle.souls.append({position = position, xp = xp})


## A made-up upgrade, to test the draw without the real ones.
func _upgrade(path: StringName, requires := {}) -> Dictionary:
	return {name = "", path = path, max = 5, requires = requires, text = ""}


## Random numbers that are the same on every run.
func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return rng


## Levels up and takes the same upgrade, as if it had been offered.
func _take(battle: Battle, id: StringName, times := 1) -> void:
	for i in times:
		battle.pending = [id]
		battle.choose(id)


## Each level costs 8 more experience than the one before.
func test_xp_curve() -> void:
	eq([1, 2, 10].map(Progression.xp_needed), [5, 13, 77])


## Souls are picked up at 40 px, not from further away.
func test_soul_pickup_radius() -> void:
	var battle := _battle()
	_soul(battle, Vector2(39, 0), 1)
	_soul(battle, Vector2(41, 0), 2)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.progression.xp, 1, "xp")
	eq(battle.souls.size(), 1, "souls left")


## Leveling up offers 3 different upgrades and stops the night until one is taken.
func test_level_up_pauses() -> void:
	var battle := _battle()
	_soul(battle, Vector2.ZERO, 5)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.progression.level, 2, "level")
	eq(battle.pending.size(), 3, "options")
	var distinct := {}
	for id in battle.pending:
		distinct[id] = true
	eq(distinct.size(), 3, "distinct options")
	var paused_at := battle.time
	battle.tick(STEP, Vector2.RIGHT)
	eq(battle.time, paused_at, "time while choosing")
	battle.choose(battle.pending[0])
	battle.tick(STEP, Vector2.ZERO)
	near(battle.time, paused_at + STEP, "time after choosing")


## Experience for two levels gives two choices, one after the other.
func test_two_levels_at_once() -> void:
	var battle := _battle()
	_soul(battle, Vector2.ZERO, 18)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.progression.level, 2, "first level")
	battle.choose(battle.pending[0])
	eq(battle.progression.level, 3, "second level")
	eq(battle.pending.size(), 3, "second choice")
	battle.choose(battle.pending[0])
	eq(battle.pending.size(), 0, "nothing left to choose")
	eq(battle.progression.xp, 0, "xp left")


## An upgrade at its maximum is never offered.
func test_maxed_not_offered() -> void:
	var progression := Progression.new()
	progression.ranks[&"edge"] = 5
	var rng := _rng()
	var times := 0
	for i in 200:
		times += progression.offer(rng, Upgrades.DATA).count(&"edge")
	eq(times, 0)


## An upgrade is only offered once its requirement is met.
func test_requirement_blocks() -> void:
	var catalog := {
		&"spear": _upgrade(&"army"),
		&"veteran": _upgrade(&"army", {&"spear": 3}),
	}
	var progression := Progression.new()
	progression.ranks[&"spear"] = 2
	eq(progression.offer(_rng(), catalog), [&"spear"] as Array[StringName], "rank 2")
	progression.ranks[&"spear"] = 3
	eq(progression.offer(_rng(), catalog).size(), 2, "rank 3")


## Upgrades taken before are as likely as the rest.
func test_every_card_is_as_likely() -> void:
	var catalog := {
		&"a": _upgrade(&"bushi"),
		&"b": _upgrade(&"onmyodo"),
		&"c": _upgrade(&"army"),
		&"d": _upgrade(&"army"),
	}
	var progression := Progression.new()
	progression.ranks[&"a"] = 3
	var rng := _rng()
	var first := {&"a": 0, &"b": 0, &"c": 0, &"d": 0}
	for i in 2000:
		first[progression.offer(rng, catalog)[0]] += 1
	for id: StringName in first:
		ok(absf(first[id] / 2000.0 - 0.25) < 0.05, "first picks: %s" % first)


## With nothing left to offer, leveling up heals 20.
func test_empty_pool_heals() -> void:
	var battle := _battle()
	for id: StringName in Upgrades.DATA:
		battle.progression.ranks[id] = Upgrades.DATA[id].max
	battle.hero.hp = 50.0
	_soul(battle, Vector2.ZERO, 5)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.progression.level, 2, "level")
	near(battle.hero.hp, 70.0, "hp")
	eq(battle.pending.size(), 0, "options")


## Choosing an upgrade that was not offered does nothing.
func test_choose_rejects_unoffered() -> void:
	var battle := _battle()
	_soul(battle, Vector2.ZERO, 5)
	battle.tick(STEP, Vector2.ZERO)
	battle.choose(&"nothing")
	eq(battle.pending.size(), 3, "options")
	eq(battle.progression.ranks.size(), 0, "ranks")


## Each Bushi upgrade changes its number by the right amount.
func test_bushi_effects() -> void:
	var battle := _battle()
	battle.hero.hp = 50.0
	_take(battle, &"edge", 2)
	_take(battle, &"iai", 2)
	_take(battle, &"step")
	_take(battle, &"hara")
	_take(battle, &"odachi", 2)
	near(battle.hero.damage, 14.0, "damage")
	near(battle.hero.cooldown, 0.8, "cooldown")
	near(battle.hero.speed, 86.4, "speed")
	near(battle.hero.reach, 44.64, "reach")
	near(battle.hero.hp, 70.0, "hp")
	near(battle.hero.max_hp, 120.0, "max hp")


## Dying and leveling up at once ends the night, with no menu.
func test_no_choice_after_dying() -> void:
	var battle := _battle()
	battle.hero.hp = 1.0
	battle.enemies.append(Enemies.make(&"oni", Vector2.ZERO))
	_soul(battle, Vector2.ZERO, 5)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.outcome, Battle.Outcome.LOST, "outcome")
	eq(battle.pending.size(), 0, "options")


## Every ten kills give back one health per rank, up to the maximum.
func test_zanshin_heals_on_kills() -> void:
	var battle := _battle()
	_take(battle, &"zanshin", 2)
	battle.hero.hp = 50.0
	for i in 10:
		battle.damage_enemy(Enemies.make(&"chochin", Vector2(300, 0)), 99.0)
	near(battle.hero.hp, 52.0, "after ten kills")
	battle.hero.hp = battle.hero.max_hp
	battle.damage_enemy(Enemies.make(&"chochin", Vector2(300, 0)), 99.0)
	near(battle.hero.hp, battle.hero.max_hp, "at full health")
