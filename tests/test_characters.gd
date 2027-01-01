extends TestCase

const STEP := 0.05


## A night with that character where no enemies come on their own.
func _battle(character: StringName) -> Battle:
	var battle := Battle.new(1, character)
	battle.spawning = false
	return battle


## Every character has the numbers in the design document.
func test_characters_match_the_design() -> void:
	var want := {
		&"bushi": [&"bushi", 100.0, 80.0, 10.0, {}],
		&"onmyoji": [&"onmyodo", 70.0, 85.0, 0.0, {&"ofuda": 1}],
		&"taisho": [&"army", 90.0, 80.0, 8.0, {&"yari": 2}],
	}
	eq(Characters.DATA.keys(), want.keys(), "characters")
	for id: StringName in want:
		var battle := _battle(id)
		var hero := battle.hero
		var got := [Characters.DATA[id].path, hero.hp, hero.speed, hero.damage]
		eq(got, want[id].slice(0, 4), id)
		near(hero.max_hp, hero.hp, "%s max hp" % id)
		eq(battle.progression.ranks.size(), want[id][4].size(), "%s upgrades" % id)
		for upgrade: StringName in want[id][4]:
			eq(battle.progression.rank(upgrade), want[id][4][upgrade], upgrade)


## The commander begins with two spearmen at their side, the others alone.
func test_only_taisho_starts_with_soldiers() -> void:
	eq(_battle(&"taisho").army.units.map(func(unit: Unit) -> StringName: return unit.kind),
			[&"yari", &"yari"] as Array[StringName], "taisho")
	eq(_battle(&"bushi").army.units.size(), 0, "bushi")
	eq(_battle(&"onmyoji").army.units.size(), 0, "onmyoji")


## The mage never swings a sword but throws talismans from the start.
func test_onmyoji_fights_without_katana() -> void:
	var battle := _battle(&"onmyoji")
	var oni := Enemies.make(&"oni", Vector2(30, 0))
	oni.speed = 0.0
	battle.enemies.append(oni)
	var swings := 0
	for i in 18:
		battle.tick(STEP, Vector2.ZERO)
		swings += battle.events.filter(func(event: Dictionary) -> bool:
			return event.type == &"swing").size()
	eq(swings, 0, "swings")
	near(oni.hp, 150.0, "oni after one talisman")


## Nobody is ever offered the cards of another character.
func test_offers_only_own_cards() -> void:
	for id: StringName in Characters.DATA:
		var seen := {}
		for night_seed in 200:
			var battle := Battle.new(night_seed, id)
			battle.progression.xp = 5
			battle.tick(STEP, Vector2.ZERO)
			eq(battle.pending.size(), 3, "%s options" % id)
			for upgrade in battle.pending:
				seen[Upgrades.DATA[upgrade].path] = true
		eq(seen.keys(), [Characters.DATA[id].path], "%s paths" % id)


## Each character has six cards of their own.
func test_six_cards_each() -> void:
	for id: StringName in Characters.DATA:
		eq(Upgrades.of_path(Characters.DATA[id].path).size(), 6, id)


## Only the commander has an army to give orders to.
func test_only_taisho_gives_orders() -> void:
	for id: StringName in Characters.DATA:
		var battle := _battle(id)
		battle.toggle_order()
		eq(battle.army.order == Army.Order.CHARGE, id == &"taisho", id)
