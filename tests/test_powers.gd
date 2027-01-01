extends TestCase

const STEP := 0.05


## A quiet night for a mage with only one power, at the given rank.
func _battle(power: StringName, rank: int) -> Battle:
	var battle := Battle.new(1, &"onmyoji")
	battle.progression.ranks.clear()
	battle.spawning = false
	battle.hero.max_hp = 100000.0
	battle.hero.hp = 100000.0
	battle.progression.ranks[power] = rank
	return battle


## Places an enemy that stays where it is.
func _add(battle: Battle, kind: StringName, position: Vector2) -> Unit:
	var enemy := Enemies.make(kind, position)
	enemy.speed = 0.0
	battle.enemies.append(enemy)
	return enemy


## Advances the night by that many seconds.
func _run(battle: Battle, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		battle.tick(STEP, Vector2.ZERO)


## Without upgrades there are no powers.
func test_nothing_at_rank_zero() -> void:
	var battle := _battle(&"ofuda", 0)
	var oni := _add(battle, &"oni", Vector2(40, 0))
	_run(battle, 5.0)
	near(oni.hp, 160.0)


## Each rank throws one more talisman, for 10 damage each.
func test_ofuda_count_and_damage() -> void:
	var battle := _battle(&"ofuda", 2)
	var oni := _add(battle, &"oni", Vector2(60, 0))
	_run(battle, 0.9)
	near(oni.hp, 140.0)


## Talismans thrown together go for different enemies when they can.
func test_ofuda_spreads() -> void:
	var battle := _battle(&"ofuda", 2)
	var a := _add(battle, &"oni", Vector2(60, 0))
	var b := _add(battle, &"oni", Vector2(-80, 0))
	_run(battle, 0.9)
	near(a.hp, 150.0, "nearest")
	near(b.hp, 150.0, "second nearest")


## A talisman whose target dies looks for another one, or vanishes.
func test_ofuda_retargets() -> void:
	var battle := _battle(&"ofuda", 1)
	var first := _add(battle, &"chochin", Vector2(100, 0))
	var second := _add(battle, &"oni", Vector2(150, 0))
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.powers.projectiles.size(), 1, "talismans in flight")
	battle.damage_enemy(first, 99.0)
	_run(battle, 0.9)
	near(second.hp, 150.0, "second target")

	battle = _battle(&"ofuda", 1)
	var only := _add(battle, &"chochin", Vector2(100, 0))
	battle.tick(STEP, Vector2.ZERO)
	battle.damage_enemy(only, 99.0)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.powers.projectiles.size(), 0, "talismans without a target")


## An enemy that never leaves a fox fire is burnt every 0.5 s, not every tick.
func test_kitsunebi_hits_every_half_second() -> void:
	var battle := _battle(&"kitsunebi", 1)
	var oni := _add(battle, &"oni", Vector2(40, 0))
	var burns := 0
	for i in 39:
		oni.position = battle.powers.orbit_positions(battle)[0]
		battle.tick(STEP, Vector2.ZERO)
		burns += battle.events.filter(func(event: Dictionary) -> bool:
			return event.type == &"hit" and event.amount > 0.0).size()
	eq(burns, 4, "burns in 1.95 s")
	near(oni.hp, 136.0, "hp")


## Each rank adds a fire, all of them 40 px from the hero.
func test_kitsunebi_orbits() -> void:
	var battle := _battle(&"kitsunebi", 3)
	battle.hero.position = Vector2(100, 50)
	var fires := battle.powers.orbit_positions(battle)
	eq(fires.size(), 3, "fires")
	for fire in fires:
		ok(absf(fire.distance_to(battle.hero.position) - 40.0) < 0.01, "fire at %s" % fire)


## Lightning hurts everyone around the point where it falls.
func test_raijin_area() -> void:
	var battle := _battle(&"raijin", 1)
	var a := _add(battle, &"oni", Vector2(100, 0))
	var b := _add(battle, &"oni", Vector2(110, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(a.hp, 135.0, "first")
	near(b.hp, 135.0, "second")
	eq(battle.events.filter(func(event: Dictionary) -> bool:
		return event.type == &"bolt").size(), 1, "bolts")


## The seal adds 15% to the damage of the powers per rank.
func test_seal_scales() -> void:
	var battle := _battle(&"ofuda", 1)
	battle.progression.ranks[&"seal"] = 2
	var oni := _add(battle, &"oni", Vector2(60, 0))
	_run(battle, 0.9)
	near(oni.hp, 147.0)


## With nobody in range powers wait, ready to strike at once.
func test_no_target_keeps_charge() -> void:
	var battle := _battle(&"raijin", 1)
	battle.progression.ranks[&"ofuda"] = 1
	var far := _add(battle, &"oni", Vector2(300, 0))
	_run(battle, 10.0)
	near(far.hp, 160.0, "out of range")
	eq(battle.powers.projectiles.size(), 0, "talismans")
	var oni := _add(battle, &"oni", Vector2(100, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(oni.hp, 135.0, "in range")
	eq(battle.powers.projectiles.size(), 1, "talismans at the first target")


## The menu can offer the four Onmyodo upgrades.
func test_onmyodo_is_offered() -> void:
	for id: StringName in [&"ofuda", &"kitsunebi", &"raijin", &"seal"]:
		ok(Upgrades.DATA.has(id), "%s is missing" % id)


## The seal is only offered to someone who already has a power to improve.
func test_seal_needs_a_power() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for power: StringName in [&"", &"edge", &"ofuda", &"kitsunebi", &"raijin"]:
		var progression := Progression.new()
		if power != &"":
			progression.ranks[power] = 1
		var times := 0
		for i in 200:
			times += progression.offer(rng, Upgrades.DATA).count(&"seal")
		var expected := power in [&"ofuda", &"kitsunebi", &"raijin"]
		eq(times > 0, expected, "offered with '%s'" % power)


## How many events of a type happen in that many seconds.
func _count(battle: Battle, type: StringName, seconds: float) -> int:
	var total := 0
	for i in roundi(seconds / STEP):
		battle.tick(STEP, Vector2.ZERO)
		total += battle.events.filter(func(event: Dictionary) -> bool:
			return event.type == type).size()
	return total


## With five ranks of Kuji-in lightning falls every 1.8 s instead of 3.
func test_kujiin_repeats_powers_sooner() -> void:
	for rank: int in [0, 5]:
		var battle := _battle(&"raijin", 1)
		battle.progression.ranks[&"kujiin"] = rank
		_add(battle, &"oni", Vector2(100, 0)).hp = 10000.0
		eq(_count(battle, &"bolt", 8.0), 5 if rank == 5 else 3, "bolts at rank %d" % rank)


## Kuji-in also shortens the wait of talismans and fox fires.
func test_kujiin_reaches_every_power() -> void:
	for power: StringName in [&"ofuda", &"kitsunebi"]:
		var hits: Array[int] = []
		for rank: int in [0, 5]:
			var battle := _battle(power, 5)
			battle.progression.ranks[&"kujiin"] = rank
			_add(battle, &"oni", Vector2(40, 0)).hp = 10000.0
			hits.append(_count(battle, &"hit", 10.0))
		ok(hits[1] > hits[0], "%s hits: %s" % [power, hits])


## The barrier stops one hit and is back after 20 s.
func test_kekkai_blocks_one_hit() -> void:
	var battle := _battle(&"kekkai", 1)
	battle.hero.hp = 1000.0
	_add(battle, &"oni", Vector2.ZERO)
	battle.tick(STEP, Vector2.ZERO)
	near(battle.hero.hp, 1000.0, "first hit")
	ok(not battle.powers.is_barrier_up(battle), "barrier still up")
	_run(battle, 0.8)
	near(battle.hero.hp, 982.0, "second hit")
	battle.enemies.clear()
	_run(battle, 19.0)
	ok(not battle.powers.is_barrier_up(battle), "barrier back before 20 s")
	_run(battle, 0.3)
	ok(battle.powers.is_barrier_up(battle), "barrier not back at 20 s")


## Each extra rank brings the barrier back 3 s sooner.
func test_kekkai_returns_sooner_with_ranks() -> void:
	var battle := _battle(&"kekkai", 5)
	_add(battle, &"oni", Vector2.ZERO)
	battle.tick(STEP, Vector2.ZERO)
	battle.enemies.clear()
	_run(battle, 7.9)
	ok(not battle.powers.is_barrier_up(battle), "barrier back before 8 s")
	_run(battle, 0.2)
	ok(battle.powers.is_barrier_up(battle), "barrier not back at 8 s")


## Without the card there is no barrier.
func test_no_barrier_at_rank_zero() -> void:
	var battle := _battle(&"kekkai", 0)
	ok(not battle.powers.is_barrier_up(battle))
