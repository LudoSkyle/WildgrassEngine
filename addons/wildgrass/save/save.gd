## Games kept in slots: the state of every part, written as JSON, read back.
class_name WgSaveService
extends RefCounted

signal written(slot: int)
## A quiet write's (`write_quietly`, the autosave's; a mystery gift's), its
## file in place: no sound follows it.
signal written_quietly(slot: int)
signal loaded(slot: int)
signal new_game_started(slot: int)
signal erased(slot: int)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")

## The engine's layout of a game file.
const FORMAT := 1

@warning_ignore("shadowed_global_identifier") var log: _Log
## The slot of the game played; 0: none yet.
var slot := 0
## True while the game may not be written: a battle open (the engine sets
## it). A parallel list goes on under the battle screen; the reference runs
## none during a battle, so none saves one half fought.
var refused_now: Callable = func() -> bool: return false
## True while a game is restored (`load_game`): its own warp is no change of
## map for the autosave.
var is_loading := false
## How many times the game played was written (RPG Maker's save count): a
## file holds its count, its own write counted; a load reads it back, a new
## game starts at 0.
var writes := 0
## False: a quiet write is made at once, not on a thread. Off where
## threads cannot run (a web export without them: no `threads` feature).
var threaded := OS.has_feature("threads")

var _paths: _Paths
var _config: _ConfigRegistry
var _hooks: _Hooks
## Each {"name", "state", "restore", "reset", "check"}, in the order added.
var _parts: Array[Dictionary] = []
## Parts of the game played that no one added: written back as they were.
var _kept: Dictionary = {}
## Each slot's summary as last read, `[file time, summary]`: a card shown,
## asked about and acted on reads its file once (the reference reads each
## file once an opening; the slots screen read each twice, then again).
var _summaries: Dictionary[int, Array] = {}
## The quiet write under way, on its thread; null when none.
var _writer: Thread
## The slot of the quiet write under way.
var _writing_slot := 0


func _init(
	paths: _Paths, logger: _Log, config_registry: _ConfigRegistry, hook_registry: _Hooks
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_hooks = hook_registry


func config() -> WgSaveConfig:
	return _config.get_config(&"save") as WgSaveConfig


## Adds a part of the game: `state()` returns a dictionary JSON holds, or null to
## write no part (loaded, `reset()` is called), `restore(state)`
## puts it back (it may be a coroutine), `reset()` is a new game; `check(state)`,
## if given, may refuse a load before anything is restored. False, logged, for
## a name already taken.
func add_part(
	part_name: StringName, state: Callable, restore: Callable, reset: Callable, check := Callable()
) -> bool:
	if has_part(part_name):
		log.error(&"save", "a part '%s' is already added" % part_name)
		return false
	_parts.append(
		{"name": part_name, "state": state, "restore": restore, "reset": reset, "check": check}
	)
	return true


func has_part(part_name: StringName) -> bool:
	return _parts.any(func(part: Dictionary) -> bool: return part["name"] == part_name)


## The parts' names, in the order they are restored.
func part_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for part: Dictionary in _parts:
		names.append(part["name"])
	return names


## The file of a slot.
func path_of(game_slot: int) -> String:
	var settings := config()
	var file := settings.file + ("" if settings.slots == 1 else "-%d" % game_slot) + ".json"
	return _paths.resolve(&"saves", ("test_" if _paths.testing else "") + file)


## True if the slot holds a game, readable or not.
func has(game_slot: int) -> bool:
	return _valid(game_slot) and FileAccess.file_exists(path_of(game_slot))


## The slots to show: every one up to `maximumSave`; with no maximum, those
## up to the last used, then a new one.
func slots() -> Array[int]:
	var count := config().slots
	if count == 0:
		count = 1
		for found in _used_numbers():
			count = maxi(count, found + 1)
	var shown: Array[int] = []
	for number in range(1, count + 1):
		shown.append(number)
	return shown


## The first slot holding no game, or 0 if every one is taken.
func first_empty() -> int:
	var number := 1
	while has(number):
		number += 1
	return number if _valid(number) else 0


## What a slot's card shows: `{}` for an empty slot, `{"damaged": true}` for
## a file that cannot be read.
func summary(game_slot: int) -> Dictionary:
	if not has(game_slot):
		_summaries.erase(game_slot)
		return {}
	# Read again only once its file changed.
	var time := FileAccess.get_modified_time(path_of(game_slot))
	var kept: Array = _summaries.get(game_slot, [])
	if not kept.is_empty() and kept[0] == time:
		return (kept[1] as Dictionary).duplicate(true)
	var game := _read(game_slot, false)
	var shown: Variant = game.get("summary", {}) if not game.is_empty() else {"damaged": true}
	var found: Dictionary = shown if shown is Dictionary else {}
	_summaries[game_slot] = [time, found]
	return found.duplicate(true)


## What the card of the game played would show, through the `save_summary`
## hook.
func summary_now(game_slot := slot) -> Variant:
	return _hooks.filter(&"save_summary", {}, [game_slot])


## Writes the game in `game_slot`, else in `slot`, else in the first empty
## one. False, logged, leaving the old file as it was, if it cannot, or
## while a battle is open (`refused_now`). A quiet write under way is
## finished first: never two writers at once. `quiet`: no sound,
## `written_quietly` in place of `written`, the answer still the file's.
func write(game_slot := 0, quiet := false) -> bool:
	finish_writing()
	var target := _target(game_slot)
	if target == 0:
		return false
	var problem := _write_game(path_of(target), _game(target))
	if not problem.is_empty():
		log.error(&"save", problem)
		return false
	_summaries.erase(target)
	slot = target
	writes += 1
	if quiet:
		written_quietly.emit(target)
	else:
		written.emit(target)
	return true


## Writes the game as `write` does, quietly (the autosave's): no sound, and
## `written_quietly` once the file is in place. The parts' states are read
## now; their check, their text and the file are made on a thread where
## threads can run (`threaded`), else at once. True once started; false,
## logged, if it cannot start. One quiet write at a time: a write under
## way is finished first.
func write_quietly(game_slot := 0) -> bool:
	finish_writing()
	var target := _target(game_slot)
	if target == 0:
		return false
	# A copy nothing else holds: the thread reads no part's own data.
	var game := _game(target).duplicate(true)
	_writing_slot = target
	if not threaded:
		_end_writing(_write_game(path_of(target), game))
		return true
	_writer = Thread.new()
	_writer.start(_write_game.bind(path_of(target), game))
	return true


## True while a quiet write runs on its thread.
func is_writing() -> bool:
	return _writer != null


## Waits for a quiet write under way, then says it (`written_quietly`, or
## its problem logged). A load, a new game, going back to the title, an
## erasure and the engine's end call it.
func finish_writing() -> void:
	if _writer == null:
		return
	var problem: String = _writer.wait_to_finish()
	_writer = null
	_end_writing(problem)


## Called each frame (by the engine's node): a quiet write whose thread is
## done is said.
func advance() -> void:
	if _writer != null and not _writer.is_alive():
		finish_writing()


## Plays the game of `game_slot`: reads it, upgrades it, restores every part.
## False, logged, restoring nothing, if it cannot.
func load_game(game_slot: int) -> bool:
	finish_writing()
	if not has(game_slot):
		log.error(&"save", "slot %d holds no game" % game_slot)
		return false
	var game := _read(game_slot, true)
	if game.is_empty():
		return false
	var upgraded: Variant = _hooks.filter(
		&"save_upgrade", game["parts"], [str(game.get("game_version", ""))]
	)
	if not upgraded is Dictionary:
		log.error(&"save", "save_upgrade must return the parts")
		return false
	var parts: Dictionary = upgraded
	for part: Dictionary in _parts:
		var check: Callable = part["check"]
		var key := str(part["name"])
		if check.is_valid() and parts.has(key) and not check.call(parts[key]):
			return false
	_kept = {}
	for key: Variant in parts:
		if not has_part(StringName(str(key))):
			_kept[key] = parts[key]
	slot = game_slot
	var count: Variant = game.get("writes", 0)
	writes = maxi(int(count), 0) if count is float or count is int else 0
	is_loading = true
	for part: Dictionary in _parts:
		var key := str(part["name"])
		if parts.has(key) and parts[key] is Dictionary:
			await (part["restore"] as Callable).call(parts[key])
		else:
			(part["reset"] as Callable).call()
	is_loading = false
	_hooks.run(&"game_loaded", [game_slot])
	loaded.emit(game_slot)
	return true


## Empties every part for a new game in `game_slot`, else the first empty
## slot, writing nothing.
func new_game(game_slot := 0) -> void:
	finish_writing()
	_kept = {}
	writes = 0
	for part: Dictionary in _parts:
		(part["reset"] as Callable).call()
	slot = game_slot if game_slot > 0 else first_empty()
	_hooks.run(&"new_game", [slot])
	new_game_started.emit(slot)


## Empties every part and forgets the game played: back to the title.
func reset() -> void:
	finish_writing()
	_kept = {}
	slot = 0
	writes = 0
	for part: Dictionary in _parts:
		(part["reset"] as Callable).call()


## Removes the game of a slot. The game played keeps its slot.
func erase(game_slot: int) -> bool:
	finish_writing()
	if not has(game_slot):
		return false
	var error := DirAccess.remove_absolute(path_of(game_slot))
	if error != OK:
		log.error(&"save", "cannot erase slot %d: %s" % [game_slot, error_string(error)])
		return false
	erased.emit(game_slot)
	return true


func _valid(game_slot: int) -> bool:
	var count := config().slots
	return game_slot >= 1 and (count == 0 or game_slot <= count)


## Slot numbers of the files in the saves folder, with no maximum.
func _used_numbers() -> Array[int]:
	var numbers: Array[int] = []
	var first := path_of(1)
	var prefix := first.get_file().trim_suffix("1.json")
	if not DirAccess.dir_exists_absolute(first.get_base_dir()):
		return numbers
	for file in DirAccess.get_files_at(first.get_base_dir()):
		if file.begins_with(prefix) and file.ends_with(".json"):
			var number := file.trim_prefix(prefix).trim_suffix(".json")
			if number.is_valid_int() and int(number) >= 1:
				numbers.append(int(number))
	return numbers


## The game of a slot, or {} if it cannot be read (logged when `report`).
func _read(game_slot: int, report: bool) -> Dictionary:
	var path := path_of(game_slot)
	var parser := JSON.new()
	var read: Variant = (
		parser.data if parser.parse(FileAccess.get_file_as_string(path)) == OK else null
	)
	var game: Dictionary = read if read is Dictionary else {}
	var problem := ""
	if (
		not read is Dictionary
		or not game.get("parts") is Dictionary
		or not (game.get("format") is float or game.get("format") is int)
	):
		problem = "not a saved game"
	elif int(game["format"]) > FORMAT:
		problem = (
			"written by a newer engine (format %d, this one reads %d)"
			% [int(game["format"]), FORMAT]
		)
	if problem.is_empty():
		return game
	if report:
		log.error(&"save", "%s: %s" % [path.get_file(), problem])
	return {}


## The slot to write in, or 0, logged, if none may be.
func _target(game_slot: int) -> int:
	if refused_now.call():
		log.warn(&"save", "the game is not written while a battle is open")
		return 0
	var target := game_slot if game_slot > 0 else (slot if slot > 0 else first_empty())
	if not _valid(target):
		log.error(&"save", "no slot %d to write in (slots %d)" % [target, config().slots])
		return 0
	return target


## The game as it is now: every part's state and the summary.
func _game(target: int) -> Dictionary:
	var parts := _kept.duplicate(true)
	for part: Dictionary in _parts:
		var state: Variant = (part["state"] as Callable).call()
		if state != null:
			parts[str(part["name"])] = state
	return {
		"format": FORMAT,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "")),
		"saved_at": Time.get_datetime_string_from_system(),
		"summary": summary_now(target),
		"writes": writes + 1,
		"parts": parts,
	}


## Checks `game` and writes it at `path`: its problem, or "". It reads
## nothing of the service's: a quiet write runs it on a thread.
func _write_game(path: String, game: Dictionary) -> String:
	var parts: Dictionary = game["parts"]
	for key: String in parts:
		var state: Variant = parts[key]
		var problem := _not_json(state) if state is Dictionary else "it is not a dictionary"
		if not problem.is_empty():
			return "part '%s' cannot be written: %s" % [key, problem]
	var shown: Variant = game["summary"]
	var unwritable := _not_json(shown) if shown is Dictionary else "it is not a dictionary"
	if not unwritable.is_empty():
		return "the summary cannot be written: %s" % unwritable
	return _write_file(path, JSON.stringify(game, "\t", false))


func _end_writing(problem: String) -> void:
	if not problem.is_empty():
		log.error(&"save", problem)
		return
	_summaries.erase(_writing_slot)
	slot = _writing_slot
	writes += 1
	written_quietly.emit(_writing_slot)


## Writes `text` beside the file, then puts it in its place: a quit or a
## crash meanwhile leaves the old file whole. Its problem, or "".
static func _write_file(path: String, text: String) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return "cannot write %s: %s" % [temporary, error_string(FileAccess.get_open_error())]
	file.store_string(text)
	file.close()
	var error := DirAccess.rename_absolute(temporary, path)
	if error != OK:
		DirAccess.remove_absolute(temporary)
		return "cannot replace %s: %s" % [path, error_string(error)]
	return ""


## Why JSON cannot hold `value` as it is, or "".
static func _not_json(value: Variant, at := "") -> String:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return ""
		TYPE_ARRAY:
			for index in (value as Array).size():
				var problem := _not_json(value[index], "%s[%d]" % [at, index])
				if not problem.is_empty():
					return problem
			return ""
		TYPE_DICTIONARY:
			for key: Variant in value:
				if not key is String:
					return (
						"%s has a key that is not a text: %s"
						% [at if not at.is_empty() else "it", key]
					)
				var problem := _not_json(value[key], "%s.%s" % [at, key])
				if not problem.is_empty():
					return problem
			return ""
	return "%s is a %s" % [at if not at.is_empty() else "it", type_string(typeof(value))]
