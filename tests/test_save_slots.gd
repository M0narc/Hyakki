extends TestCase
## Uses a temporary folder, never the player's own saves.

## Its own for each run, so two at once do not mix.
static var folder := "user://test_saves_%d" % OS.get_process_id()


## Starts from an empty folder, made by earlier tests or not.
func _fresh() -> SaveSlots:
	wipe(folder)
	return SaveSlots.new(folder)


## Deletes a folder of saves made by a test.
static func wipe(which: String) -> void:
	if not DirAccess.dir_exists_absolute(which):
		return
	for file in DirAccess.get_files_at(which):
		DirAccess.remove_absolute(which.path_join(file))
	DirAccess.remove_absolute(which)


## Reads the folder again, as when the game opens.
func _reopened() -> SaveSlots:
	return SaveSlots.new(folder)


## Replaces a file of the folder with any text.
func _overwrite(file: String, text: String) -> void:
	var out := FileAccess.open(folder.path_join(file), FileAccess.WRITE)
	out.store_string(text)
	out.close()


## With no files, the four slots are empty.
func test_all_empty_at_first() -> void:
	var saves := _fresh()
	eq(SaveSlots.COUNT, 4, "slots")
	for slot in SaveSlots.COUNT:
		eq(saves.state(slot), SaveSlots.State.EMPTY, "slot %d" % slot)
	eq(saves.last_played(), 0, "selected at first")
	wipe(folder)


## A new session has the three warriors at zero and survives closing the game.
func test_create_and_reopen() -> void:
	ok(_fresh().create(1, 50), "not saved")
	var saves := _reopened()
	eq(saves.state(1), SaveSlots.State.READY, "state")
	eq(saves.state(0), SaveSlots.State.EMPTY, "the slot beside it")
	eq(saves.last_character(1), &"bushi", "warrior")
	for id in Characters.DATA:
		eq(saves.progress(1, id), {nights = 0, wins = 0, best_time = 0.0, best_kills = 0}, id)
	wipe(folder)


## Creating over a session in use does nothing.
func test_create_keeps_existing() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.end_night(0, &"bushi", false, 60.0, 9)
	ok(not saves.create(0, 2), "it was replaced")
	eq(saves.progress(0, &"bushi").nights, 1, "nights")
	wipe(folder)


## A night only changes the progress of the warrior who played it.
func test_progress_is_per_warrior() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.end_night(0, &"onmyoji", true, 600.5, 377)
	saves = _reopened()
	eq(saves.progress(0, &"onmyoji"), {nights = 1, wins = 1, best_time = 600.5, best_kills = 377}, "onmyoji")
	eq(saves.progress(0, &"bushi").nights, 0, "bushi")
	eq(saves.progress(0, &"taisho").best_kills, 0, "taisho")
	wipe(folder)


## Each record goes up on its own and never comes down.
func test_records_never_come_down() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.end_night(0, &"bushi", false, 100.0, 50)
	saves.end_night(0, &"bushi", false, 80.0, 70)
	eq(saves.progress(0, &"bushi"), {nights = 2, wins = 0, best_time = 100.0, best_kills = 70}, "progress")
	wipe(folder)


## New records are reported, but not on the warrior's first night.
func test_reports_new_records() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	eq(saves.end_night(0, &"bushi", false, 100.0, 50), {saved = true, new_time = false, new_kills = false}, "first")
	eq(saves.end_night(0, &"bushi", false, 120.0, 50), {saved = true, new_time = true, new_kills = false}, "second")
	eq(saves.end_night(0, &"bushi", false, 10.0, 51), {saved = true, new_time = false, new_kills = true}, "third")
	eq(saves.end_night(0, &"taisho", false, 999.0, 999).new_time, false, "first of another warrior")
	wipe(folder)


## The menu adds up the three warriors and knows who has played.
func test_summary_adds_up() -> void:
	var saves := _fresh()
	eq(saves.summary(0), {state = SaveSlots.State.EMPTY, nights = 0, wins = 0, played = []}, "free")
	saves.create(0, 1)
	saves.end_night(0, &"bushi", true, 60.0, 9)
	saves.end_night(0, &"taisho", false, 60.0, 9)
	saves.end_night(0, &"taisho", false, 60.0, 9)
	eq(saves.summary(0), {state = SaveSlots.State.READY, nights = 3, wins = 1, played = [&"bushi", &"taisho"]}, "in use")
	wipe(folder)


## Starting a night remembers the warrior and the slot, and counts nothing.
func test_begin_remembers_without_counting() -> void:
	var saves := _fresh()
	saves.create(0, 10)
	saves.create(2, 20)
	ok(saves.begin_night(0, &"taisho", 30), "not saved")
	saves = _reopened()
	eq(saves.last_played(), 0, "last slot")
	eq(saves.last_character(0), &"taisho", "last warrior")
	eq(saves.progress(0, &"taisho").nights, 0, "nights")
	wipe(folder)


## Deleting leaves no trace of the slot and keeps the others.
func test_erase_only_one() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.create(1, 2)
	saves.begin_night(0, &"bushi", 3)
	ok(saves.erase(0), "not deleted")
	eq(saves.state(0), SaveSlots.State.EMPTY, "state")
	eq(Array(DirAccess.get_files_at(folder)), ["slot_2.json"], "files left")
	eq(_reopened().state(1), SaveSlots.State.READY, "the other slot")
	wipe(folder)


## A broken file is replaced by its copy, which a later save does not lose.
func test_recovers_from_copy() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.end_night(0, &"bushi", false, 60.0, 9)
	saves.begin_night(0, &"bushi", 2)
	_overwrite("slot_1.json", "{ half a fi")
	saves = _reopened()
	eq(saves.state(0), SaveSlots.State.READY, "state")
	eq(saves.progress(0, &"bushi").best_kills, 9, "kills")
	saves.begin_night(0, &"bushi", 3)
	_overwrite("slot_1.json", "")
	eq(_reopened().progress(0, &"bushi").best_kills, 9, "kills after breaking it again")
	wipe(folder)


## If the game closed halfway through saving, the copy is used.
func test_recovers_when_file_is_missing() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.begin_night(0, &"bushi", 2)
	DirAccess.remove_absolute(folder.path_join("slot_1.json"))
	eq(_reopened().state(0), SaveSlots.State.READY, "state")
	wipe(folder)


## Files that make no sense are damaged: never played or replaced, but they
## can be deleted.
func test_damaged() -> void:
	var broken: Array[String] = [
		"", "[]", "{}", "nonsense", '{"version": "1"}', '{"version": 0}',
		'{"version": 1, "played_at": "now"}',
		'{"version": 1, "last_character": 7}',
		'{"version": 1, "characters": []}',
		'{"version": 1, "characters": {"bushi": 3}}',
		'{"version": 1, "characters": {"bushi": {"nights": -1}}}',
		'{"version": 1, "characters": {"bushi": {"best_time": "long"}}}',
		'{"version": 1, "characters": {"bushi": {"best_kills": 1e999}}}',
	]
	for text in broken:
		var saves := _fresh()
		saves.create(0, 1)
		_overwrite("slot_1.json", text)
		saves = _reopened()
		eq(saves.state(0), SaveSlots.State.DAMAGED, text)
		ok(not saves.create(0, 2), "replaced: " + text)
		ok(not saves.begin_night(0, &"bushi", 2), "played: " + text)
		eq(FileAccess.get_file_as_string(folder.path_join("slot_1.json")), text, "file")
		ok(saves.erase(0), "not deleted: " + text)
		eq(_reopened().state(0), SaveSlots.State.EMPTY, "after deleting: " + text)
	wipe(folder)


## A file from a newer game is left alone, even if there is an older copy.
func test_newer_version() -> void:
	var saves := _fresh()
	saves.create(0, 1)
	saves.begin_night(0, &"bushi", 2)
	_overwrite("slot_1.json", '{"version": 2, "characters": "new"}')
	saves = _reopened()
	eq(saves.state(0), SaveSlots.State.UNSUPPORTED, "state")
	ok(not saves.begin_night(0, &"bushi", 3), "it was played")
	wipe(folder)


## Missing data starts at zero and an unknown warrior is not selected.
func test_fills_what_is_missing() -> void:
	_fresh().create(0, 1)
	_overwrite("slot_1.json", '{"version": 1, "last_character": "ninja", "characters": {"bushi": {"nights": 4}}}')
	var saves := _reopened()
	eq(saves.state(0), SaveSlots.State.READY, "state")
	eq(saves.last_character(0), &"bushi", "warrior")
	eq(saves.progress(0, &"bushi"), {nights = 4, wins = 0, best_time = 0.0, best_kills = 0}, "bushi")
	eq(saves.progress(0, &"taisho").nights, 0, "taisho")
	wipe(folder)


## When the disk refuses, it says so and the progress stays until closing.
func test_failed_save() -> void:
	_fresh().create(0, 1)
	# A folder cannot be created inside a file. Godot complains, as expected.
	Engine.print_error_messages = false
	var saves := SaveSlots.new(folder.path_join("slot_1.json").path_join("inside"))
	ok(not saves.create(0, 1), "create claims it saved")
	eq(saves.state(0), SaveSlots.State.READY, "state")
	eq(saves.end_night(0, &"bushi", false, 60.0, 9).saved, false, "end_night claims it saved")
	Engine.print_error_messages = true
	eq(saves.progress(0, &"bushi").best_kills, 9, "kills")
	wipe(folder)


## The saves live in a folder of the game, not among the editor's projects.
func test_own_folder() -> void:
	eq(ProjectSettings.get_setting("application/config/use_custom_user_dir"), true, "own folder")
	eq(ProjectSettings.get_setting("application/config/custom_user_dir_name"), "Hyakki", "name")
