extends TestCase

const STEP := 0.05
## Too far to touch the hero, whom it reaches in no test.
const FAR := Vector2(2000, 0)


## A night without waves, with the boss already there.
func _night(who: StringName = &"bushi", at := FAR) -> Battle:
	var battle := Battle.new(1, who)
	battle.spawning = false
	battle.hero.damage = 0.0
	battle.summon_boss(at)
	return battle


## Advances until the boss marks the ground.
func _until_mark(battle: Battle) -> void:
	for i in 200:
		if not battle.boss.slam.is_empty():
			return
		battle.tick(STEP, Vector2.ZERO)
	ok(false, "the boss never marked the ground")


## Advances that many seconds with the hero standing still.
func _wait(battle: Battle, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		battle.tick(STEP, Vector2.ZERO)


## At ten minutes the boss comes, alone, and nobody else appears after it.
func test_boss_arrives_at_ten() -> void:
	var battle := Battle.new(1)
	battle.time = 599.9
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.boss, null, "early")
	battle.enemies.clear()
	battle.tick(STEP, Vector2.ZERO)
	battle.tick(STEP, Vector2.ZERO)
	ok(battle.boss != null, "no boss")
	if battle.boss == null:
		return
	eq(battle.boss.unit.kind, &"shuten", "kind")
	_wait(battle, 3.0)
	eq(battle.enemies, [battle.boss.unit] as Array[Unit], "enemies")


## The boss comes even if the horde is at its limit.
func test_boss_arrives_over_the_cap() -> void:
	var battle := Battle.new(1)
	battle.time = 599.99
	for i in Waves.MAX_ALIVE:
		battle.enemies.append(Enemies.make(&"chochin", Vector2(400, 0).rotated(i)))
	battle.tick(STEP, Vector2.ZERO)
	ok(battle.boss != null, "no boss")


## Without waves, as in the sandbox, the boss does not come by itself.
func test_no_boss_without_waves() -> void:
	var battle := Battle.new(1)
	battle.spawning = false
	battle.time = 700.0
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.boss, null)


## The mark warns for a second without hurting, then hits for 30.
func test_slam_warns_then_hits() -> void:
	var battle := _night()
	_until_mark(battle)
	_wait(battle, 0.95)
	near(battle.hero.hp, 100.0, "during the warning")
	_wait(battle, 0.05)
	near(battle.hero.hp, 70.0, "after it")
	ok(battle.boss.slam.is_empty(), "the mark stays")
	_wait(battle, 1.0)
	near(battle.hero.hp, 70.0, "it hit twice")


## There is a mark every five seconds.
func test_slam_repeats() -> void:
	var battle := _night()
	_until_mark(battle)
	near(battle.time, 5.0, "first")
	_wait(battle, 1.0)
	_until_mark(battle)
	near(battle.time, 10.0, "second")


## The mark stays where the hero was, so walking away avoids the hit.
func test_slam_can_be_dodged() -> void:
	var battle := _night()
	_until_mark(battle)
	var marked: Vector2 = battle.boss.slam.position
	eq(marked, battle.hero.position, "where the hero was")
	battle.hero.position += Vector2(0, 57)
	_wait(battle, 0.5)
	eq(battle.boss.slam.position, marked, "the mark moved")
	_wait(battle, 0.5)
	near(battle.hero.hp, 100.0, "hp")


## The slam hurts the soldiers inside it, and only them.
func test_slam_hurts_soldiers() -> void:
	var battle := _night()
	var inside := Allies.make(&"yari", Vector2(40, 0), 0, 0)
	var outside := Allies.make(&"yari", Vector2(200, 0), 0, 0)
	battle.army.units.append_array([inside, outside] as Array[Unit])
	_until_mark(battle)
	inside.position = Vector2(40, 0)
	outside.position = Vector2(200, 0)
	inside.speed = 0.0
	outside.speed = 0.0
	_wait(battle, 1.0)
	near(inside.max_hp - inside.hp, 30.0, "inside")
	near(outside.hp, outside.max_hp, "outside")


## The barrier stops the slam, and is spent on it.
func test_barrier_blocks_the_slam() -> void:
	var battle := _night(&"onmyoji")
	battle.progression.ranks[&"kekkai"] = 1
	_until_mark(battle)
	_wait(battle, 1.0)
	near(battle.hero.hp, battle.hero.max_hp, "hp")
	ok(not battle.powers.is_barrier_up(battle), "the barrier was not spent")


## The boss stands still while it prepares the slam, and then goes on.
func test_boss_stops_to_slam() -> void:
	var battle := _night()
	_until_mark(battle)
	var stood_at := battle.boss.unit.position
	_wait(battle, 0.95)
	eq(battle.boss.unit.position, stood_at, "during the warning")
	_wait(battle, 1.0)
	ok(battle.boss.unit.position != stood_at, "it never moves again")


## Unlike the others, the boss never jumps back near the hero.
func test_boss_is_not_relocated() -> void:
	var battle := _night()
	battle.tick(STEP, Vector2.ZERO)
	ok(battle.boss.unit.position.x > 1990.0, "at %s" % battle.boss.unit.position)


## Killing the boss wins the night, whoever else is left.
func test_boss_death_wins() -> void:
	var battle := _night()
	battle.enemies.append(Enemies.make(&"oni", Vector2(300, 0)))
	battle.damage_enemy(battle.boss.unit, 2999.0)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.outcome, Battle.Outcome.RUNNING, "almost")
	battle.damage_enemy(battle.boss.unit, 1.0)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.outcome, Battle.Outcome.WON, "dead")
	eq(battle.kills, 1, "kills")


## If both fall at once, the night is lost.
func test_draw_is_lost() -> void:
	var battle := _night()
	battle.damage_enemy(battle.boss.unit, 3000.0)
	battle.hero.hp = 0.0
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.outcome, Battle.Outcome.LOST)


## A boss killed during the warning never lands the slam.
func test_dead_boss_does_not_slam() -> void:
	var battle := _night()
	_until_mark(battle)
	_wait(battle, 0.95)
	battle.damage_enemy(battle.boss.unit, 3000.0)
	battle.tick(STEP, Vector2.ZERO)
	near(battle.hero.hp, 100.0, "hp")
	eq(battle.outcome, Battle.Outcome.WON, "outcome")
