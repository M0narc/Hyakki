extends TestCase

const FRAME := 1.0 / 60.0


## Opens the real game scene. Close it with free().
func _game() -> Main:
	var game: Main = load("res://src/view/main.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(game)
	game.start(1)
	return game


## The game opens and time advances.
func test_night_starts() -> void:
	var game := _game()
	eq(game.battle.outcome, Battle.Outcome.RUNNING, "outcome")
	game._physics_process(FRAME)
	ok(game.battle.time > 0.0, "time does not advance")
	game.free()


## The menu shows 3 cards and tells which one was clicked.
func test_menu_offers_three_and_reports_the_choice() -> void:
	var game := _game()
	var picked: Array[StringName] = []
	game.menu.chosen.connect(func(id: StringName) -> void: picked.append(id))
	game.menu.open([&"edge", &"iai", &"hara"], {})
	eq(game.menu.buttons.size(), 3, "buttons")
	game.menu.buttons[1].pressed.emit()
	eq(picked, [&"iai"] as Array[StringName], "picked")
	game.free()


## Leveling up opens the menu and choosing resumes the night.
func test_level_up_opens_menu_and_choice_resumes() -> void:
	var game := _game()
	game.battle.progression.xp = 5
	game._physics_process(FRAME)
	ok(game.menu.visible, "menu is closed")
	var paused_at := game.battle.time
	game.menu.buttons[0].pressed.emit()
	ok(not game.menu.visible, "menu stays open")
	eq(game.battle.progression.ranks.size(), 1, "upgrades taken")
	game._physics_process(FRAME)
	ok(game.battle.time > paused_at, "night does not go on")
	game.free()


## Two levels at once open the menu twice.
func test_two_levels_show_two_menus() -> void:
	var game := _game()
	game.battle.progression.xp = 18
	game._physics_process(FRAME)
	game.menu.buttons[0].pressed.emit()
	ok(game.menu.visible, "second menu is closed")
	game.menu.buttons[0].pressed.emit()
	ok(not game.menu.visible, "menu stays open")
	game.free()


## Time stands still while paused.
func test_pause_stops_time() -> void:
	var game := _game()
	game.set_paused(true)
	game._physics_process(FRAME)
	eq(game.battle.time, 0.0, "time while paused")
	game.set_paused(false)
	game._physics_process(FRAME)
	ok(game.battle.time > 0.0, "time after resuming")
	game.free()


## Dying shows the end screen and restarting begins a fresh night.
func test_death_shows_end_and_restart_begins_again() -> void:
	var game := _game()
	game.battle.hero.hp = 1.0
	game.battle.enemies.append(Enemies.make(&"oni", Vector2.ZERO))
	game._physics_process(FRAME)
	ok(game.end_screen.visible, "end screen is closed")
	game.end_screen.restart.emit()
	ok(not game.end_screen.visible, "end screen stays open")
	eq(game.battle.outcome, Battle.Outcome.RUNNING, "outcome")
	near(game.battle.hero.hp, 100.0, "hp")
	game.free()


## The order key switches the army between escorting and charging.
func test_order_key_switches() -> void:
	var game := _game()
	var key := InputEventAction.new()
	key.action = "toggle_order"
	key.pressed = true
	game._unhandled_input(key)
	eq(game.battle.army.order, Army.Order.CHARGE, "order")
	game.set_paused(true)
	game._unhandled_input(key)
	eq(game.battle.army.order, Army.Order.CHARGE, "order while paused")
	game.free()
