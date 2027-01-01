extends TestCase

const FRAME := 1.0 / 60.0


## Opens the real game scene at the character selection. Close it with free().
func _opened() -> Main:
	var game: Main = load("res://src/view/main.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(game)
	return game


## Opens the game with a night already started.
func _game(character := &"bushi") -> Main:
	var game := _opened()
	game.start(1, character)
	return game


## Presses a key bound to an action.
func _press(action: StringName) -> InputEventAction:
	var key := InputEventAction.new()
	key.action = action
	key.pressed = true
	return key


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
	var game := _game(&"taisho")
	var key := _press(&"toggle_order")
	game._unhandled_input(key)
	eq(game.battle.army.order, Army.Order.CHARGE, "order")
	game.set_paused(true)
	game._unhandled_input(key)
	eq(game.battle.army.order, Army.Order.CHARGE, "order while paused")
	game.free()


## The game opens at the character selection, with no night going on.
func test_opens_at_selection() -> void:
	var game := _opened()
	ok(game.select.visible, "selection is closed")
	eq(game.select.selected, &"bushi", "selected")
	game._physics_process(FRAME)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(game.battle == null, "a night has started")
	game.free()


## The keys go through the three characters and begin with the chosen one.
func test_keys_choose_and_begin() -> void:
	var game := _opened()
	game.select._unhandled_input(_press(&"move_right"))
	eq(game.select.selected, &"onmyoji", "one to the right")
	game.select._unhandled_input(_press(&"move_right"))
	game.select._unhandled_input(_press(&"move_right"))
	eq(game.select.selected, &"bushi", "back to the first")
	game.select._unhandled_input(_press(&"move_left"))
	eq(game.select.selected, &"taisho", "one to the left")
	game.select._unhandled_input(_press(&"ui_accept"))
	ok(not game.select.visible, "selection stays open")
	eq(game.battle.character, &"taisho", "character")
	game.free()


## Pointing at a character selects it and clicking begins.
func test_mouse_chooses_and_begins() -> void:
	var game := _opened()
	var motion := InputEventMouseMotion.new()
	motion.position = game.select.place(&"onmyoji")
	game.select._gui_input(motion)
	eq(game.select.selected, &"onmyoji", "pointed at")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(2, 2)
	game.select._gui_input(click)
	ok(game.select.visible, "a click on the floor begins")
	click.position = game.select.place(&"taisho")
	game.select._gui_input(click)
	eq(game.battle.character, &"taisho", "character")
	game.free()


## Trying again keeps the character.
func test_restart_keeps_character() -> void:
	var game := _game(&"onmyoji")
	game.end_screen.restart.emit()
	eq(game.battle.character, &"onmyoji", "character")
	game.free()


## The end screen can go back to the selection, on the last character played.
func test_change_after_dying() -> void:
	var game := _game(&"taisho")
	game.battle.hero.hp = 1.0
	game.battle.enemies.append(Enemies.make(&"oni", Vector2.ZERO))
	game._physics_process(FRAME)
	game.end_screen._unhandled_input(_press(&"change_warrior"))
	ok(game.select.visible, "selection is closed")
	ok(not game.end_screen.visible, "end screen stays open")
	eq(game.select.selected, &"taisho", "selected")
	game.free()


## The night can be left for the selection only while paused.
func test_change_while_paused() -> void:
	var game := _game()
	game._unhandled_input(_press(&"change_warrior"))
	ok(not game.select.visible, "left without pausing")
	game.set_paused(true)
	game._unhandled_input(_press(&"change_warrior"))
	ok(game.select.visible, "selection is closed")
	var left_at := game.battle.time
	game._physics_process(FRAME)
	eq(game.battle.time, left_at, "the night goes on behind")
	game.start(2, &"bushi")
	game._physics_process(FRAME)
	ok(game.battle.time > 0.0, "the new night is paused")
	game.free()
