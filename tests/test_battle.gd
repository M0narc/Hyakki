extends TestCase

const STEP := 0.05


func _battle() -> Battle:
	var battle := Battle.new(1)
	battle.spawning = false
	return battle


func _add(battle: Battle, kind: StringName, position: Vector2) -> Unit:
	var enemy := Enemies.make(kind, position)
	battle.enemies.append(enemy)
	return enemy


func _run(battle: Battle, seconds: float, move := Vector2.ZERO) -> void:
	for i in roundi(seconds / STEP):
		battle.tick(STEP, move)


func test_hero_moves_at_speed() -> void:
	var battle := _battle()
	_run(battle, 1.0, Vector2.RIGHT)
	near(battle.hero.position.x, 80.0)


func test_diagonal_is_not_faster() -> void:
	var battle := _battle()
	battle.tick(STEP, Vector2(1, 1))
	near(battle.hero.position.length(), 4.0)


func test_huge_delta_is_clamped() -> void:
	var battle := _battle()
	battle.tick(5.0, Vector2.RIGHT)
	near(battle.hero.position.x, 4.0, "position")
	near(battle.time, 0.05, "time")


func test_katana_hits_inside_arc_only() -> void:
	var battle := _battle()
	_add(battle, &"chochin", Vector2(30, 0))
	_add(battle, &"chochin", Vector2(-30, 0))
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.enemies.size(), 1, "enemies left")
	eq(battle.kills, 1, "kills")


func test_katana_waits_cooldown() -> void:
	var battle := _battle()
	var oni := _add(battle, &"oni", Vector2(30, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(oni.hp, 150.0, "first swing")
	_run(battle, 0.85)
	near(oni.hp, 150.0, "at 0.9 s")
	_run(battle, 0.15)
	near(oni.hp, 140.0, "at 1.05 s")


func test_kill_drops_soul_once() -> void:
	var battle := _battle()
	var enemy := _add(battle, &"chochin", Vector2(200, 0))
	battle.damage_enemy(enemy, 99.0)
	battle.damage_enemy(enemy, 99.0)
	eq(battle.kills, 1, "kills")
	eq(battle.souls.size(), 1, "souls")


func test_contact_damage_every_08s() -> void:
	var battle := _battle()
	_add(battle, &"oni", Vector2.ZERO)
	battle.tick(STEP, Vector2.ZERO)
	near(battle.hero.hp, 82.0, "first touch")
	_run(battle, 0.65)
	near(battle.hero.hp, 82.0, "at 0.7 s")
	_run(battle, 0.15)
	near(battle.hero.hp, 64.0, "at 0.85 s")


func test_overlapping_enemies_separate() -> void:
	var battle := _battle()
	var a := _add(battle, &"oni", Vector2(200, 0))
	var b := _add(battle, &"oni", Vector2(200, 0))
	_run(battle, 1.0)
	ok(a.position.distance_to(b.position) > 1.0, "still stacked")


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


func test_same_seed_same_night() -> void:
	var nights: Array[Array] = []
	for i in 2:
		var battle := Battle.new(7)
		_run(battle, 30.0)
		nights.append(battle.enemies.map(func(enemy: Unit) -> Vector2: return enemy.position))
	ok(not nights[0].is_empty(), "no enemies appeared")
	eq(nights[0], nights[1], "positions")
