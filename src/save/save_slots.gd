class_name SaveSlots
extends RefCounted
## The saved sessions, one JSON file per slot. A session holds the three
## warriors, each with their own progress. Slots count from 0, files from 1.
##
## Every save keeps the previous file as a copy, so a power cut or a broken
## file costs one save at most.

enum State { EMPTY, READY, DAMAGED, UNSUPPORTED }

const COUNT := 4
const VERSION := 1
const FIRST_CHARACTER := &"bushi"
## What is kept for each warrior, as it is before their first night.
const NO_PROGRESS := {nights = 0, wins = 0, best_time = 0.0, best_kills = 0}

var _folder: String
var _states: Array[State] = []
## One per slot, with last_character, played_at and characters. Empty when
## the slot cannot be played.
var _sessions: Array[Dictionary] = []


## Reads every slot of a folder, which does not need to exist.
func _init(folder := "user://saves") -> void:
	_folder = folder
	for slot in COUNT:
		_states.append(State.EMPTY)
		_sessions.append({})
		_load(slot)


## Whether a slot is free, can be played or has a file it cannot use.
func state(slot: int) -> State:
	return _states[slot]


## Nights, wins and records of one warrior in a session.
func progress(slot: int, character: StringName) -> Dictionary:
	var characters: Dictionary = _sessions[slot].get("characters", {})
	return characters.get(character, NO_PROGRESS).duplicate()


## What the menu shows of a slot: {state, nights, wins, played}, adding up
## the three warriors. "played" has those with at least one night.
func summary(slot: int) -> Dictionary:
	var total := {state = _states[slot], nights = 0, wins = 0, played = []}
	for id in Characters.DATA:
		var done := progress(slot, id)
		total.nights += done.nights
		total.wins += done.wins
		if done.nights > 0:
			total.played.append(id)
	return total


## The warrior of the last night, to offer them first.
func last_character(slot: int) -> StringName:
	return _sessions[slot].get("last_character", FIRST_CHARACTER)


## The slot used most recently, or the first one if all are free.
func last_played() -> int:
	var latest := 0
	for slot in COUNT:
		if _played_at(slot) > _played_at(latest):
			latest = slot
	return latest


## Starts a session in a free slot. Returns false if it could not be saved.
## [param now] is the current time in seconds.
func create(slot: int, now: int) -> bool:
	if _states[slot] != State.EMPTY:
		return false
	_sessions[slot] = _read_session({played_at = now})
	_states[slot] = State.READY
	return _save(slot)


## Remembers who is about to play. The night counts once it ends.
func begin_night(slot: int, character: StringName, now: int) -> bool:
	if _states[slot] != State.READY:
		return false
	_sessions[slot].last_character = character
	_sessions[slot].played_at = now
	return _save(slot)


## Adds a finished night to a warrior. Returns {saved, new_time, new_kills}.
## The first night beats no record.
func end_night(slot: int, character: StringName, won: bool, time: float, kills: int) -> Dictionary:
	if _states[slot] != State.READY:
		return {saved = false, new_time = false, new_kills = false}
	var before := progress(slot, character)
	_sessions[slot].characters[character] = {
		nights = before.nights + 1,
		wins = before.wins + int(won),
		best_time = maxf(before.best_time, time),
		best_kills = maxi(before.best_kills, kills),
	}
	return {
		saved = _save(slot),
		new_time = before.nights > 0 and time > before.best_time,
		new_kills = before.nights > 0 and kills > before.best_kills,
	}


## Deletes a session and its copies for good. Returns false if it could not.
func erase(slot: int) -> bool:
	# The copies go first: left alone, they would bring the session back.
	for suffix: String in [".tmp", ".bak", ""]:
		var path := _path(slot) + suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return false
	_sessions[slot] = {}
	_states[slot] = State.EMPTY
	return true


## When a slot was last used. Slots that cannot be played come last.
func _played_at(slot: int) -> int:
	return _sessions[slot].get("played_at", -1)


## The file of a slot.
func _path(slot: int) -> String:
	return _folder.path_join("slot_%d.json" % (slot + 1))


## Reads a slot, or its copy if the file is missing or broken.
func _load(slot: int) -> void:
	var found := _read(_path(slot))
	if found.state == State.EMPTY or found.state == State.DAMAGED:
		var copy := _read(_path(slot) + ".bak")
		if copy.state != State.EMPTY and (found.state == State.EMPTY or copy.state == State.READY):
			found = copy
	_states[slot] = found.state
	_sessions[slot] = found.session


## Reads one file. Returns {state, session}.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {state = State.EMPTY, session = {}}
	var json := JSON.new()
	var data: Variant = null
	if json.parse(FileAccess.get_file_as_string(path)) == OK:
		data = json.data
	if not data is Dictionary or not _is_amount(data.get("version")) or data.version < 1:
		return {state = State.DAMAGED, session = {}}
	if data.version > VERSION:
		return {state = State.UNSUPPORTED, session = {}}
	var session := _read_session(data)
	return {state = State.DAMAGED if session.is_empty() else State.READY, session = session}


## Turns the contents of a file into a session, with what is missing at its
## first value. Returns an empty one if anything makes no sense.
func _read_session(data: Dictionary) -> Dictionary:
	var played_at: Variant = data.get("played_at", 0)
	var last: Variant = data.get("last_character", String(FIRST_CHARACTER))
	var saved: Variant = data.get("characters", {})
	if not _is_amount(played_at) or not last is String or not saved is Dictionary:
		return {}
	var characters: Dictionary[StringName, Dictionary] = {}
	for id in Characters.DATA:
		var values: Variant = saved.get(String(id), {})
		if not values is Dictionary:
			return {}
		var read := NO_PROGRESS.duplicate()
		for field: String in NO_PROGRESS:
			var value: Variant = values.get(field, 0)
			if not _is_amount(value):
				return {}
			# JSON only has decimals, and most of these are whole numbers.
			read[field] = type_convert(value, typeof(NO_PROGRESS[field]))
		characters[id] = read
	return {
		played_at = int(played_at),
		last_character = StringName(last) if Characters.DATA.has(last) else FIRST_CHARACTER,
		characters = characters,
	}


## True for a number that is neither negative nor infinite.
func _is_amount(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0


## Writes a slot next to its file and then swaps them, so there is always a
## complete one. Returns false if the disk refuses.
func _save(slot: int) -> bool:
	if DirAccess.make_dir_recursive_absolute(_folder) != OK:
		return false
	var path := _path(slot)
	var out := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if out == null:
		return false
	var data := _sessions[slot].duplicate()
	data.version = VERSION
	var written := out.store_string(JSON.stringify(data, "\t"))
	out.close()
	if not written:
		return false
	# A broken file must not take the place of a good copy.
	if _read(path).state == State.READY and DirAccess.rename_absolute(path, path + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
