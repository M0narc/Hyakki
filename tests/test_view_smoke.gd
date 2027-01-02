extends TestCase

const FRAME := 1.0 / 60.0


## Its own for each run, so two at once do not mix.
static var folder := "user://test_game_saves_%d" % OS.get_process_id()


## Opens the real game scene at the main menu, with its saves in a temporary
## folder. Close it with _close().
func _opened() -> Main:
	var game: Main = load("res://src/view/main.tscn").instantiate()
	game.saves = SaveSlots.new(folder)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(game)
	return game


## Opens the game at the character selection, in the first slot.
func _selecting() -> Main:
	var game := _opened()
	game.main_menu.chosen.emit(0)
	return game


## Opens the game with a night already started.
func _game(character := &"bushi") -> Main:
	var game := _selecting()
	game.start(1, character)
	return game


## Closes the game and deletes its saves.
func _close(game: Main) -> void:
	game.free()
	preload("res://tests/test_save_slots.gd").wipe(folder)


## Ends the night with the hero's death.
func _die(game: Main) -> void:
	game.battle.hero.hp = 1.0
	game.battle.enemies.append(Enemies.make(&"oni", game.battle.hero.position))
	game._physics_process(FRAME)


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
	_close(game)


## The menu shows 3 cards and tells which one was clicked.
func test_menu_offers_three_and_reports_the_choice() -> void:
	var game := _game()
	var picked: Array[StringName] = []
	game.menu.chosen.connect(func(id: StringName) -> void: picked.append(id))
	game.menu.open([&"edge", &"iai", &"hara"], {})
	eq(game.menu.buttons.size(), 3, "buttons")
	game.menu.buttons[1].pressed.emit()
	eq(picked, [&"iai"] as Array[StringName], "picked")
	_close(game)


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
	_close(game)


## Two levels at once open the menu twice.
func test_two_levels_show_two_menus() -> void:
	var game := _game()
	game.battle.progression.xp = 18
	game._physics_process(FRAME)
	game.menu.buttons[0].pressed.emit()
	ok(game.menu.visible, "second menu is closed")
	game.menu.buttons[0].pressed.emit()
	ok(not game.menu.visible, "menu stays open")
	_close(game)


## Time stands still while paused.
func test_pause_stops_time() -> void:
	var game := _game()
	game.set_paused(true)
	game._physics_process(FRAME)
	eq(game.battle.time, 0.0, "time while paused")
	game.set_paused(false)
	game._physics_process(FRAME)
	ok(game.battle.time > 0.0, "time after resuming")
	_close(game)


## Dying shows the end screen and restarting begins a fresh night.
func test_death_shows_end_and_restart_begins_again() -> void:
	var game := _game()
	_die(game)
	ok(game.end_screen.visible, "end screen is closed")
	game.end_screen.restart.emit()
	ok(not game.end_screen.visible, "end screen stays open")
	eq(game.battle.outcome, Battle.Outcome.RUNNING, "outcome")
	near(game.battle.hero.hp, 100.0, "hp")
	_close(game)


## The order key switches the army between escorting and charging.
func test_order_key_switches() -> void:
	var game := _game(&"taisho")
	var key := _press(&"toggle_order")
	game._unhandled_input(key)
	eq(game.battle.army.order, Army.Order.CHARGE, "order")
	game.set_paused(true)
	game._unhandled_input(key)
	eq(game.battle.army.order, Army.Order.CHARGE, "order while paused")
	_close(game)


## The game opens at the main menu, with no night going on.
func test_opens_at_menu() -> void:
	var game := _opened()
	ok(game.main_menu.visible, "menu is closed")
	ok(not game.select.visible, "selection is open")
	game._physics_process(FRAME)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(game.battle == null, "a night has started")
	_close(game)


## The keys go through the three characters and begin with the chosen one.
func test_keys_choose_and_begin() -> void:
	var game := _selecting()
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
	_close(game)


## Pointing at a character selects it and clicking begins.
func test_mouse_chooses_and_begins() -> void:
	var game := _selecting()
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(3, 0)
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
	_close(game)


## Trying again keeps the character.
func test_restart_keeps_character() -> void:
	var game := _game(&"onmyoji")
	game.end_screen.restart.emit()
	eq(game.battle.character, &"onmyoji", "character")
	_close(game)


## The end screen can go back to the selection, on the last character played.
func test_change_after_dying() -> void:
	var game := _game(&"taisho")
	_die(game)
	game.end_screen._unhandled_input(_press(&"change_warrior"))
	ok(game.select.visible, "selection is closed")
	ok(not game.end_screen.visible, "end screen stays open")
	eq(game.select.selected, &"taisho", "selected")
	_close(game)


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
	_close(game)


## The keys go around the slots and a free one starts a session.
func test_menu_keys_create_a_session() -> void:
	var game := _opened()
	eq(game.main_menu.selected, 0, "selected at first")
	game.main_menu._unhandled_input(_press(&"move_left"))
	eq(game.main_menu.selected, 3, "one to the left")
	game.main_menu._unhandled_input(_press(&"move_right"))
	game.main_menu._unhandled_input(_press(&"move_right"))
	game.main_menu._unhandled_input(_press(&"ui_accept"))
	eq(game.saves.state(1), SaveSlots.State.READY, "second slot")
	ok(game.select.visible, "selection is closed")
	ok(not game.main_menu.visible, "menu stays open")
	_close(game)


## Pointing at a slot selects it and clicking enters.
func test_menu_mouse() -> void:
	var game := _opened()
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(3, 0)
	motion.position = game.main_menu.place(2).get_center()
	game.main_menu._gui_input(motion)
	eq(game.main_menu.selected, 2, "pointed at")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(2, 2)
	game.main_menu._gui_input(click)
	ok(game.main_menu.visible, "a click outside enters")
	click.position = motion.position
	game.main_menu._gui_input(click)
	eq(game.saves.state(2), SaveSlots.State.READY, "third slot")
	_close(game)


## Opening the game again offers the last slot and its last warrior.
func test_continue_where_it_was() -> void:
	var game := _opened()
	game.main_menu.chosen.emit(2)
	game.start(1, &"taisho")
	game.free()
	game = _opened()
	eq(game.main_menu.selected, 2, "slot")
	game.main_menu._unhandled_input(_press(&"ui_accept"))
	eq(game.select.selected, &"taisho", "warrior")
	_close(game)


## A finished night is saved once, for whoever played it.
func test_finished_night_is_saved_once() -> void:
	var game := _game(&"onmyoji")
	_die(game)
	game._physics_process(FRAME)
	game._physics_process(FRAME)
	var saves := SaveSlots.new(folder)
	eq(saves.progress(0, &"onmyoji").nights, 1, "nights")
	near(saves.progress(0, &"onmyoji").best_time, game.battle.time, "time")
	eq(saves.progress(0, &"bushi").nights, 0, "nights of another warrior")
	_close(game)


## Changing warrior stays in the same session, and a night left halfway does
## not count.
func test_change_keeps_session() -> void:
	var game := _game()
	_die(game)
	game.end_screen.change.emit()
	game.select.chosen.emit(&"taisho")
	game.set_paused(true)
	game._unhandled_input(_press(&"change_warrior"))
	game.select.chosen.emit(&"onmyoji")
	_die(game)
	eq(game.saves.progress(0, &"bushi").nights, 1, "bushi")
	eq(game.saves.progress(0, &"taisho").nights, 0, "taisho, left halfway")
	eq(game.saves.progress(0, &"onmyoji").nights, 1, "onmyoji")
	eq(game.saves.state(1), SaveSlots.State.EMPTY, "second slot")
	_close(game)


## Beating a record is announced, but not on the first night.
func test_announces_records() -> void:
	var game := _game()
	_die(game)
	ok(not game.end_screen.record_text().contains("New best"), "first night")
	game.end_screen.restart.emit()
	game._physics_process(FRAME)
	_die(game)
	ok(game.end_screen.record_text().contains("New best time!"), "second night")
	_close(game)


## The menu can be reached from the pause, only while paused.
func test_menu_from_pause() -> void:
	var game := _game()
	game._unhandled_input(_press(&"main_menu"))
	ok(not game.main_menu.visible, "left without pausing")
	game.set_paused(true)
	game._unhandled_input(_press(&"main_menu"))
	ok(game.main_menu.visible, "menu is closed")
	var left_at := game.battle.time
	game._physics_process(FRAME)
	eq(game.battle.time, left_at, "the night goes on behind")
	eq(game.saves.progress(0, &"bushi").nights, 0, "nights")
	_close(game)


## The menu can be reached from the end screen and from the selection.
func test_menu_from_end_and_selection() -> void:
	var game := _game()
	_die(game)
	game.end_screen._unhandled_input(_press(&"main_menu"))
	ok(game.main_menu.visible, "closed after dying")
	ok(not game.end_screen.visible, "end screen stays open")
	game.main_menu.chosen.emit(0)
	game.select._unhandled_input(_press(&"pause"))
	ok(game.main_menu.visible, "closed after the selection")
	ok(not game.select.visible, "selection stays open")
	_close(game)


## Deleting asks first, and the answer at hand is to keep the session.
func test_delete_asks_first() -> void:
	var game := _selecting()
	game.open_main_menu()
	game.main_menu._unhandled_input(_press(&"delete_save"))
	ok(game.main_menu.is_asking(), "it does not ask")
	game.main_menu._unhandled_input(_press(&"ui_accept"))
	eq(game.saves.state(0), SaveSlots.State.READY, "after keeping it")
	ok(not game.main_menu.is_asking(), "it still asks")
	game.main_menu._unhandled_input(_press(&"delete_save"))
	game.main_menu._unhandled_input(_press(&"pause"))
	eq(game.saves.state(0), SaveSlots.State.READY, "after Esc")
	game.main_menu._unhandled_input(_press(&"delete_save"))
	game.main_menu._unhandled_input(_press(&"move_right"))
	game.main_menu._unhandled_input(_press(&"ui_accept"))
	eq(game.saves.state(0), SaveSlots.State.EMPTY, "after deleting it")
	ok(game.main_menu.visible, "menu is closed")
	game.main_menu._unhandled_input(_press(&"delete_save"))
	ok(not game.main_menu.is_asking(), "it asks about a free slot")
	_close(game)


## A damaged slot cannot be entered, but it can be deleted.
func test_damaged_slot_in_menu() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var out := FileAccess.open(folder.path_join("slot_1.json"), FileAccess.WRITE)
	out.store_string("broken")
	out.close()
	var game := _opened()
	game.main_menu._unhandled_input(_press(&"ui_accept"))
	ok(game.main_menu.visible, "it was entered")
	game.main_menu._unhandled_input(_press(&"delete_save"))
	game.main_menu._unhandled_input(_press(&"move_right"))
	game.main_menu._unhandled_input(_press(&"ui_accept"))
	eq(game.saves.state(0), SaveSlots.State.EMPTY, "state")
	_close(game)


## When the disk refuses, a notice says so and the game goes on.
func test_notice_when_not_saved() -> void:
	var game := _opened()
	ok(not game.notice.visible, "notice at first")
	game.main_menu.chosen.emit(0)
	ok(not game.notice.visible, "notice after saving")
	var file := folder.path_join("slot_1.json")
	game.saves = SaveSlots.new(file.path_join("inside"))
	# A folder cannot be created inside a file. Godot complains, as expected.
	Engine.print_error_messages = false
	game.main_menu.chosen.emit(0)
	Engine.print_error_messages = true
	ok(game.notice.visible, "no notice")
	ok(game.select.visible, "the game does not go on")
	_close(game)


## A mouse left still over a screen that opens does not change the selection.
func test_still_mouse_selects_nothing() -> void:
	var game := _opened()
	var still := InputEventMouseMotion.new()
	still.position = game.main_menu.place(2).get_center()
	game.main_menu._gui_input(still)
	eq(game.main_menu.selected, 0, "slot")
	game.main_menu.chosen.emit(0)
	still.position = game.select.place(&"taisho")
	game.select._gui_input(still)
	eq(game.select.selected, &"bushi", "warrior")
	_close(game)


## Clicking "Delete" in the question deletes the slot.
func test_delete_button() -> void:
	var game := _selecting()
	game.open_main_menu()
	(game.main_menu.get_node("%AskDelete") as Button).pressed.emit()
	(game.main_menu.get_node("%Delete") as Button).pressed.emit()
	eq(game.saves.state(0), SaveSlots.State.EMPTY, "state")
	_close(game)


## Going back to the menu leaves the slot just visited selected, so that a
## delete never lands on another one.
func test_back_keeps_slot() -> void:
	var game := _game()
	game.main_menu.chosen.emit(3)
	game.select.back.emit()
	eq(game.main_menu.selected, 3, "slot")
	_close(game)


## Beating the boss shows the dawn and adds it to the warrior's progress.
func test_beating_the_boss_wins() -> void:
	var game := _game()
	game.battle.summon_boss(Vector2(300, 0))
	game.battle.damage_enemy(game.battle.boss.unit, 3000.0)
	game._physics_process(FRAME)
	ok(game.end_screen.visible, "no end screen")
	eq(game.end_screen._title.text, "Dawn breaks", "title")
	eq(game.saves.progress(0, &"bushi").wins, 1, "dawns")
	_close(game)


## The boss walks, raises its sword during the warning and then strikes.
func test_boss_poses() -> void:
	var game := _game()
	game.battle.spawning = false
	game.battle.summon_boss(Vector2(2000, 0))
	var poses: Array[StringName] = []
	for i in 420:
		game._physics_process(FRAME)
		var pose: StringName = game.view.boss_pose().kind
		if poses.is_empty() or poses.back() != pose:
			poses.append(pose)
	eq(poses, [&"shuten", &"shuten_charge", &"shuten_attack", &"shuten"] as Array[StringName])
	_close(game)


## An arrow at the edge of the screen points at the boss while it is out of
## sight.
func test_arrow_to_the_boss() -> void:
	var screen := Vector2(640, 360)
	eq(Hud.edge_towards(Vector2(100, 50), screen), Vector2.INF, "in sight")
	var right := Hud.edge_towards(Vector2(2000, 0), screen)
	eq(right, Vector2(640 - Hud.EDGE, 180), "to the right")
	var up := Hud.edge_towards(Vector2(0, -900), screen)
	eq(up, Vector2(320, Hud.EDGE), "above")
