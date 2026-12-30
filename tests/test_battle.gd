extends TestCase

const STEP := 0.05


## A night where no enemies come on their own.
func _battle() -> Battle:
	var battle := Battle.new(1)
	battle.spawning = false
	return battle


## Places an enemy in the night.
func _add(battle: Battle, kind: StringName, position: Vector2) -> Unit:
	var enemy := Enemies.make(kind, position)
	battle.enemies.append(enemy)
	return enemy


## Advances the night by that many seconds.
func _run(battle: Battle, seconds: float, move := Vector2.ZERO) -> void:
	for i in roundi(seconds / STEP):
		battle.tick(STEP, move)


## The hero covers 80 px in one second.
func test_hero_moves_at_speed() -> void:
	var battle := _battle()
	_run(battle, 1.0, Vector2.RIGHT)
	near(battle.hero.position.x, 80.0)


## Holding two directions moves the hero as fast as holding one.
func test_diagonal_is_not_faster() -> void:
	var battle := _battle()
	battle.tick(STEP, Vector2(1, 1))
	near(battle.hero.position.length(), 4.0)


## A long freeze advances the night by 0.05 s at most.
func test_huge_delta_is_clamped() -> void:
	var battle := _battle()
	battle.tick(5.0, Vector2.RIGHT)
	near(battle.hero.position.x, 4.0, "position")
	near(battle.time, 0.05, "time")


## The katana kills the enemy in front, not the one behind.
func test_katana_hits_inside_arc_only() -> void:
	var battle := _battle()
	_add(battle, &"chochin", Vector2(30, 0))
	_add(battle, &"chochin", Vector2(-30, 0))
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.enemies.size(), 1, "enemies left")
	eq(battle.kills, 1, "kills")


## The katana strikes once per second.
func test_katana_waits_cooldown() -> void:
	var battle := _battle()
	var oni := _add(battle, &"oni", Vector2(30, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(oni.hp, 150.0, "first swing")
	_run(battle, 0.85)
	near(oni.hp, 150.0, "at 0.9 s")
	_run(battle, 0.15)
	near(oni.hp, 140.0, "at 1.05 s")


## Hitting a dead enemy again gives no extra kill or soul.
func test_kill_drops_soul_once() -> void:
	var battle := _battle()
	var enemy := _add(battle, &"chochin", Vector2(200, 0))
	battle.damage_enemy(enemy, 99.0)
	battle.damage_enemy(enemy, 99.0)
	eq(battle.kills, 1, "kills")
	eq(battle.souls.size(), 1, "souls")


## An enemy that stays in contact hurts every 0.8 s.
func test_contact_damage_every_08s() -> void:
	var battle := _battle()
	_add(battle, &"oni", Vector2.ZERO)
	battle.tick(STEP, Vector2.ZERO)
	near(battle.hero.hp, 82.0, "first touch")
	_run(battle, 0.65)
	near(battle.hero.hp, 82.0, "at 0.7 s")
	_run(battle, 0.15)
	near(battle.hero.hp, 64.0, "at 0.85 s")


## Two enemies on the same spot move apart.
func test_overlapping_enemies_separate() -> void:
	var battle := _battle()
	var a := _add(battle, &"oni", Vector2(200, 0))
	var b := _add(battle, &"oni", Vector2(200, 0))
	_run(battle, 1.0)
	ok(a.position.distance_to(b.position) > 1.0, "still stacked")


## The night is lost and stops when the hero dies.
func test_death_is_lost_and_freezes() -> void:
	var battle := _battle()
	battle.hero.hp = 1.0
	_add(battle, &"oni", Vector2.ZERO)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.outcome, Battle.Outcome.LOST, "outcome")
	var time_of_death := battle.time
	battle.tick(STEP, Vector2.RIGHT)
	eq(battle.time, time_of_death, "time")
	eq(battle.hero.position, Vector2.ZERO, "hero position")


## Two nights with the same seed are identical.
func test_same_seed_same_night() -> void:
	var nights: Array[Array] = []
	for i in 2:
		var battle := Battle.new(7)
		_run(battle, 30.0)
		nights.append(battle.enemies.map(func(enemy: Unit) -> Vector2: return enemy.position))
	ok(not nights[0].is_empty(), "no enemies appeared")
	eq(nights[0], nights[1], "positions")
