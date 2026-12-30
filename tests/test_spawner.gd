extends TestCase

const STEP := 0.05
const LATE := 500.0


## More enemies come per second every two minutes.
func test_rates() -> void:
	var rates := [0.0, 120.0, 240.0, 360.0, 480.0].map(Spawner.rate_at)
	eq(rates, [1.0, 2.0, 3.0, 4.5, 6.0])


## New kinds of enemy join as the night goes on.
func test_kinds_unlock() -> void:
	eq(Spawner.kinds_at(119.0), [&"chochin"] as Array[StringName], "at 1:59")
	eq(Spawner.kinds_at(300.0),
			[&"chochin", &"kappa", &"hitodama", &"oni"] as Array[StringName], "at 5:00")


## There are never more than 300 enemies alive.
func test_cap_300() -> void:
	var battle := Battle.new(1)
	battle.time = LATE
	for i in 300:
		var direction := Vector2.from_angle(TAU * i / 300.0)
		battle.enemies.append(Enemies.make(&"chochin", direction * 400.0))
	for i in 20:
		battle.tick(STEP, Vector2.ZERO)
	eq(battle.enemies.size(), 300)


## Enemies appear 380 px away, and those left behind return to that distance.
func test_spawn_distance_and_relocation() -> void:
	var battle := Battle.new(1)
	battle.time = LATE
	battle.hero.position = Vector2(1000, -500)
	var spawner := Spawner.new()
	for i in 20:
		spawner.tick(battle, STEP)
	ok(not battle.enemies.is_empty(), "nothing appeared")
	for enemy in battle.enemies:
		_at_distance(battle, enemy, 380.0, "spawned")

	battle.enemies.clear()
	var far := Enemies.make(&"kappa", battle.hero.position + Vector2(601, 0))
	var near_enough := Enemies.make(&"kappa", battle.hero.position + Vector2(599, 0))
	battle.enemies.append_array([far, near_enough] as Array[Unit])
	spawner.tick(battle, 0.0)
	_at_distance(battle, far, 380.0, "too far")
	_at_distance(battle, near_enough, 599.0, "in range")


## Checks how far an enemy is from the hero.
func _at_distance(battle: Battle, enemy: Unit, want: float, msg: String) -> void:
	var distance := battle.hero.position.distance_to(enemy.position)
	ok(absf(distance - want) <= 0.01, "%s: at %s, want %s" % [msg, distance, want])
