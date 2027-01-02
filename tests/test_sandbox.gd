extends TestCase

const FRAME := 1.0 / 60.0


## Opens the sandbox. Close it with free().
func _opened() -> Sandbox:
	var sandbox: Sandbox = load("res://src/sandbox/sandbox.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(sandbox)
	return sandbox


## Nobody comes until asked, and enemies come by the amount chosen.
func test_enemies_on_demand() -> void:
	var sandbox := _opened()
	for i in 120:
		sandbox._physics_process(FRAME)
	eq(sandbox.battle.enemies.size(), 0, "at first")
	sandbox.spawn(&"kappa", 10)
	eq(sandbox.battle.enemies.size(), 10, "after asking")
	sandbox.spawn(&"kappa", 1000)
	eq(sandbox.battle.enemies.size(), Waves.MAX_ALIVE, "at most")
	sandbox.clear_enemies()
	eq(sandbox.battle.enemies.size(), 0, "after clearing")
	sandbox.free()


## Upgrades go up by hand, stopping at their maximum.
func test_grant_upgrades() -> void:
	var sandbox := _opened()
	for i in 10:
		sandbox.grant(&"edge")
	eq(sandbox.battle.progression.rank(&"edge"), Upgrades.DATA[&"edge"].max, "rank")
	ok(sandbox.battle.hero.damage > 10.0, "no effect")
	sandbox.free()


## Levels gained while testing never stop it to ask for an upgrade.
func test_levels_do_not_interrupt() -> void:
	var sandbox := _opened()
	sandbox.battle.progression.xp = 50
	sandbox._physics_process(FRAME)
	var before := sandbox.battle.time
	sandbox._physics_process(FRAME)
	ok(sandbox.battle.time > before, "time stops")
	ok(sandbox.battle.pending.is_empty(), "an upgrade is pending")
	sandbox.free()


## The immortal hero survives any hit. Without it, the night is lost.
func test_immortal() -> void:
	var sandbox := _opened()
	for immortal: bool in [true, false]:
		sandbox.immortal = immortal
		sandbox.battle.hero.hp = 0.5
		sandbox.battle.enemies.append(Enemies.make(&"oni", sandbox.battle.hero.position))
		sandbox._physics_process(FRAME)
		eq(sandbox.battle.hero.is_alive(), immortal, "alive")
		eq(sandbox.battle.outcome == Battle.Outcome.RUNNING, immortal, "running")
	sandbox.free()


## The dummy takes the blows without moving or hitting back, and the damage
## is measured.
func test_dummy_measures_damage() -> void:
	var sandbox := _opened()
	sandbox.immortal = false
	sandbox.spawn_dummy()
	var dummy := sandbox.battle.enemies[0]
	sandbox.battle.hero.position = dummy.position + Vector2(dummy.radius + 8.0, 0.0)
	var stood_at := dummy.position
	eq(sandbox.damage_per_second(), 0.0, "before")
	for i in 600:
		sandbox._physics_process(FRAME)
	near(dummy.position.distance_to(stood_at), 0.0, "moved")
	near(sandbox.battle.hero.hp, 100.0, "hp")
	# The katana hits for 10 once a second.
	ok(absf(sandbox.damage_per_second() - 10.0) <= 2.0, "got %s per second" % sandbox.damage_per_second())
	sandbox.free()


## Changing warrior starts over with theirs.
func test_reset_with_another_warrior() -> void:
	var sandbox := _opened()
	sandbox.spawn(&"oni", 1)
	sandbox.reset(&"taisho")
	eq(sandbox.battle.character, &"taisho", "warrior")
	eq(sandbox.battle.enemies.size(), 0, "enemies")
	eq(sandbox.battle.army.units.size(), 2, "soldiers")
	sandbox.free()


## The speed multiplies the time and freezing stops it.
func test_speed_and_freeze() -> void:
	var sandbox := _opened()
	sandbox.speed = 4
	sandbox._physics_process(FRAME)
	near(sandbox.battle.time, 4.0 * FRAME, "four times")
	sandbox.frozen = true
	sandbox._physics_process(FRAME)
	near(sandbox.battle.time, 4.0 * FRAME, "frozen")
	sandbox.free()


## Every button of the panels can be pressed.
func test_buttons_work() -> void:
	var sandbox := _opened()
	var buttons := sandbox.find_children("*", "Button", true, false)
	ok(buttons.size() > 15, "only %d buttons" % buttons.size())
	for button: Button in buttons:
		if is_instance_valid(button):
			button.pressed.emit()
	sandbox._physics_process(FRAME)
	ok(sandbox.battle != null, "no battle")
	sandbox.free()


## The boss comes whole, one at a time, and beating it does not stop the test.
func test_boss_on_demand() -> void:
	var sandbox := _opened()
	sandbox.spawn(&"shuten", 10)
	sandbox.spawn(&"shuten", 1)
	eq(sandbox.battle.enemies.size(), 1, "bosses")
	ok(sandbox.battle.boss != null, "it is a common enemy")
	if sandbox.battle.boss == null:
		sandbox.free()
		return
	sandbox.battle.damage_enemy(sandbox.battle.boss.unit, 3000.0)
	sandbox._physics_process(FRAME)
	eq(sandbox.battle.outcome, Battle.Outcome.RUNNING, "after beating it")
	sandbox.spawn(&"shuten", 1)
	ok(sandbox.battle.boss.unit.is_alive(), "another one")
	sandbox.clear_enemies()
	eq(sandbox.battle.boss, null, "after clearing")
	sandbox.free()
