extends TestCase

const STEP := 0.05


## A quiet night for a commander with no soldiers yet and a harmless katana.
func _battle() -> Battle:
	var battle := Battle.new(1, &"taisho")
	battle.army.units.clear()
	battle.progression.ranks.clear()
	battle.spawning = false
	battle.hero.damage = 0.0
	return battle


## Places an enemy that stays where it is.
func _add(battle: Battle, kind: StringName, position: Vector2) -> Unit:
	var enemy := Enemies.make(kind, position)
	enemy.speed = 0.0
	battle.enemies.append(enemy)
	return enemy


## Takes an upgrade as if it had been offered.
func _take(battle: Battle, id: StringName) -> void:
	battle.pending = [id]
	battle.choose(id)


## Advances the night by that many seconds.
func _run(battle: Battle, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		battle.tick(STEP, Vector2.ZERO)


## How many times an upgrade comes up in 200 offers.
func _times_offered(id: StringName, ranks: Dictionary[StringName, int]) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var progression := Progression.new()
	progression.ranks = ranks
	var times := 0
	for i in 200:
		times += progression.offer(rng, Upgrades.DATA).count(id)
	return times


## Choosing a soldier upgrade adds that soldier.
func test_choose_yari_recruits() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	eq(battle.army.units.size(), 1, "soldiers")
	eq(battle.army.units[0].kind, &"yari", "kind")
	near(battle.army.units[0].hp, 60.0, "hp")


## Every soldier has the numbers in the design document.
func test_soldiers_match_the_design() -> void:
	var want := {
		&"yari": [60.0, 12.0, 0.9, 22.0],
		&"yumi": [35.0, 11.0, 1.4, 110.0],
		&"samurai": [130.0, 26.0, 1.0, 24.0],
	}
	eq(Allies.DATA.keys(), want.keys(), "kinds")
	for kind: StringName in want:
		var soldier := Allies.make(kind, Vector2(3, 4))
		eq([soldier.hp, soldier.damage, soldier.cooldown, soldier.reach], want[kind], kind)
		near(soldier.speed, 95.0, "%s speed" % kind)


## The retainer only comes once there are three spearmen.
func test_samurai_needs_three_yari() -> void:
	eq(_times_offered(&"samurai", {&"yari": 2}), 0, "with 2 yari")
	ok(_times_offered(&"samurai", {&"yari": 3}) > 0, "never offered with 3 yari")


## The banner is only offered to someone who already has soldiers.
func test_sashimono_needs_a_soldier() -> void:
	eq(_times_offered(&"sashimono", {&"edge": 1}), 0, "without soldiers")
	ok(_times_offered(&"sashimono", {&"yari": 1}) > 0, "never offered with a yari")
	ok(_times_offered(&"sashimono", {&"yumi": 1}) > 0, "never offered with a yumi")


## Escorting soldiers do not leave the hero to chase.
func test_escort_ignores_far_enemy() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	var oni := _add(battle, &"oni", Vector2(150, 0))
	_run(battle, 3.0)
	ok(battle.army.units[0].position.length() < 70.0, "soldier left the hero")
	near(oni.hp, 160.0, "oni hp")


## Escorting soldiers attack whoever comes close to the hero.
func test_escort_defends() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	var oni := _add(battle, &"oni", Vector2(60, 0))
	_run(battle, 2.0)
	ok(oni.hp < 160.0, "oni was not attacked")


## Charging soldiers go after enemies further away.
func test_charge_chases() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	var oni := _add(battle, &"oni", Vector2(150, 0))
	battle.toggle_order()
	eq(battle.army.order, Army.Order.CHARGE, "order")
	_run(battle, 3.0)
	ok(oni.hp < 160.0, "oni was not attacked")
	battle.toggle_order()
	eq(battle.army.order, Army.Order.ESCORT, "order after changing back")


## Soldiers attack as often as their cooldown says.
func test_soldier_waits_cooldown() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	battle.army.units[0].position = Vector2(20, 0)
	var oni := _add(battle, &"oni", Vector2(41, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(oni.hp, 148.0, "first thrust")
	_run(battle, 0.8)
	near(oni.hp, 148.0, "at 0.85 s")
	_run(battle, 0.1)
	near(oni.hp, 136.0, "at 0.95 s")


## Enemies hurt the soldiers they touch.
func test_enemy_hurts_soldier() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	var soldier := battle.army.units[0]
	soldier.position = Vector2(60, 0)
	soldier.speed = 0.0
	_add(battle, &"oni", Vector2(70, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(soldier.hp, 42.0, "soldier")
	near(battle.hero.hp, 90.0, "hero")


## Enemies turn to a soldier that is closer than the hero.
func test_enemy_goes_for_nearest() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	var soldier := battle.army.units[0]
	soldier.position = Vector2(100, 30)
	soldier.speed = 0.0
	var kappa := Enemies.make(&"kappa", Vector2(100, 0))
	battle.enemies.append(kappa)
	battle.tick(STEP, Vector2.ZERO)
	ok(kappa.position.y > 0.0, "went for the hero")


## A fallen soldier comes back after 7 s with full health.
func test_fallen_returns_after_7s() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	battle.army.units[0].hurt(99.0)
	battle.tick(STEP, Vector2.ZERO)
	eq(battle.army.units.size(), 0, "right after falling")
	eq(battle.army.fallen.size(), 1, "waiting to return")
	_run(battle, 6.9)
	eq(battle.army.units.size(), 0, "at 6.9 s")
	_run(battle, 0.2)
	eq(battle.army.units.size(), 1, "at 7.1 s")
	near(battle.army.units[0].hp, 60.0, "hp")
	eq(battle.army.fallen.size(), 0, "nobody waiting")


## The banner improves the soldiers already there and the ones to come.
func test_sashimono_scales_existing() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	_take(battle, &"sashimono")
	_take(battle, &"yari")
	for soldier in battle.army.units:
		near(soldier.max_hp, 69.0, "max hp")
		near(soldier.hp, 69.0, "hp")
		near(soldier.damage, 13.8, "damage")


## An archer without enemies waits with the bow ready.
func test_archer_without_target() -> void:
	var battle := _battle()
	_take(battle, &"yumi")
	_run(battle, 5.0)
	var oni := _add(battle, &"oni", Vector2(65, 0))
	battle.tick(STEP, Vector2.ZERO)
	near(oni.hp, 149.0)


## Soldiers that chase the same enemy do not stand on the same spot.
func test_soldiers_do_not_stack() -> void:
	var battle := _battle()
	for i in 4:
		_take(battle, &"yari")
	_add(battle, &"shuten", Vector2(150, 0))
	battle.toggle_order()
	_run(battle, 3.0)
	for a in battle.army.units:
		for b in battle.army.units:
			ok(a == b or a.position.distance_to(b.position) > 6.0, "two soldiers overlap")


## The drum and the conch are only offered to someone with soldiers.
func test_drum_and_conch_need_a_soldier() -> void:
	for id: StringName in [&"taiko", &"jinkai"]:
		eq(_times_offered(id, {}), 0, "%s without soldiers" % id)
		ok(_times_offered(id, {&"yari": 1}) > 0, "%s never offered" % id)


## The drum makes soldiers attack sooner, those already there and the new ones.
func test_taiko_speeds_up_soldiers() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	_take(battle, &"taiko")
	_take(battle, &"taiko")
	_take(battle, &"yari")
	for soldier in battle.army.units:
		near(soldier.cooldown, 0.72, "cooldown")


## With two ranks of the conch the fallen come back after 5.4 s.
func test_jinkai_brings_back_sooner() -> void:
	var battle := _battle()
	_take(battle, &"yari")
	_take(battle, &"jinkai")
	_take(battle, &"jinkai")
	battle.army.units[0].hurt(99.0)
	battle.tick(STEP, Vector2.ZERO)
	_run(battle, 5.3)
	eq(battle.army.units.size(), 0, "at 5.3 s")
	_run(battle, 0.2)
	eq(battle.army.units.size(), 1, "at 5.5 s")
