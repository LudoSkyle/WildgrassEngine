## The events of Studio's maps, for the map importer (feature 10 ter): the
## reader that builds them, their command lists, the common events written
## as the engine's, and the report of what the engine does not run yet.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioMapRecords := preload("res://addons/wildgrass/studio/studio_map_records.gd")
const _StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")

## Problems met, each a line: the importer's list, appended to.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""
## Where maps go; the report `events.txt` beside them.
var target_folder := ""

var _records: _StudioMapRecords


func _init(
	data: String, target: String, problems_list: Array[String], records: _StudioMapRecords
) -> void:
	data_folder = data
	target_folder = target
	problems = problems_list
	_records = records


## A reader of events that knows the text variables every script sets; it
## gives pictures with `texture_of` and finds the project's translations of
## scripts in `scripts_folder`.
func new_reader(texture_of: Callable, scripts_folder: String) -> _StudioEvents:
	var made := _StudioEvents.new(data_folder)
	# Its problems are the importer's: a script written but not taken shows.
	made.problems = problems
	made.texture_of = texture_of
	made.scripts_folder = scripts_folder
	# The events' panoramas and fogs beside the tilesets'.
	made.panoramas_folder = target_folder.path_join("panoramas")
	made.fogs_folder = target_folder.path_join("fogs")
	var lists: Array = []
	for symbol in _records.map_symbols():
		var record := _records.map_record(symbol)
		if record.has("id"):
			made.map_symbols[int(record["id"])] = StringName(symbol)
		for event in made.events_of(int(record.get("id", 0))):
			for page: Dictionary in event.get("pages", []):
				lists.append(page.get("list", []))
	var commons := made.common_events()
	for number: int in commons:
		lists.append(commons[number].get("list", []))
	made.gather_text_variables(lists)
	return made


## Every list of commands of the maps `symbols` and of the common events,
## as `events` reads them.
func all_lists(events: _StudioEvents, symbols: Array[String]) -> Array:
	var lists: Array = []
	for symbol in symbols:
		var record := _records.map_record(symbol)
		for event in events.events_of(int(record.get("id", 0))):
			for page: Dictionary in event.get("pages", []):
				lists.append(page.get("list", []))
				lists.append([{"code": 209, "parameters": [0, page.get("move_route", {})]}])
	var commons := events.common_events()
	for number: int in commons:
		lists.append(commons[number].get("list", []))
	return lists


## The events of the maps `symbols`, written into their scenes by
## `import_map`; here the report, `events.txt` beside the maps: how many events
## and commands, and each command the engine has no class for yet, with its
## count. Returns {events, commands, raw}.
func write_event_report(
	symbols: Array[String], texture_of: Callable, scripts_folder: String
) -> Dictionary[String, int]:
	var events := new_reader(texture_of, scripts_folder)
	var counts: Dictionary[String, int] = {"events": 0, "commands": 0, "raw": 0, "to_translate": 0}
	var raw: Dictionary[String, int] = {}
	for symbol in symbols:
		var record := _records.map_record(symbol)
		if record.is_empty():
			continue
		var before := events.raw_counts.duplicate()
		events.raw_counts.clear()
		for event in events.events_of(int(record.get("id", 0))):
			counts["events"] += 1
			for page: Dictionary in event.get("pages", []):
				var built := events.build_commands(page.get("list", []))
				counts["commands"] += built.size()
				# Its own route's scripts, waiting or not, as `build_page` reads them.
				if (
					int(page.get("move_type", 0)) == WgEventPage.MoveType.ROUTE
					and page.get("move_route") is Dictionary
				):
					events.build_route(page["move_route"])
		for what: String in events.raw_counts:
			raw[what] = raw.get(what, 0) + events.raw_counts[what]
		events.raw_counts = before
	for what: String in events.messages.counts:
		raw[what] = raw.get(what, 0) + events.messages.counts[what]
	var ordered := raw.keys()
	ordered.sort_custom(
		func(a: String, b: String) -> bool: return raw[a] > raw[b] or (raw[a] == raw[b] and a < b)
	)
	var lines: Array[String] = [
		"Studio events, as the importer writes them.",
		(
			"%d events on %d maps, %d commands."
			% [counts["events"], symbols.size(), counts["commands"]]
		),
		"What the engine does not run yet, by count:"
	]
	for what: String in ordered:
		counts["raw"] += raw[what]
		lines.append("  %d %s" % [raw[what], what])
	var waiting := scripts_folder.path_join("to_translate") if not scripts_folder.is_empty() else ""
	if not waiting.is_empty() and symbols.size() == _records.map_symbols().size():
		for common: Dictionary in events.common_events().values():
			events.build_commands(common.get("list", []))
		prune_to_translate(waiting, events.to_translate)
	if not waiting.is_empty():
		var to_translate := (
			Array(DirAccess.get_files_at(waiting)).filter(
				func(file: String) -> bool: return file.ends_with(".gd")
			)
			if DirAccess.dir_exists_absolute(waiting)
			else []
		)
		counts["to_translate"] = to_translate.size()
		lines.append(
			(
				"Scripts to translate: %d, in %s/ (each to fill, then move up a folder)."
				% [to_translate.size(), waiting]
			)
		)
	DirAccess.make_dir_recursive_absolute(target_folder)
	var file := FileAccess.open(target_folder.path_join("events.txt"), FileAccess.WRITE)
	if file == null:
		problems.append("events.txt cannot be written in %s" % target_folder)
	else:
		file.store_string("\n".join(lines) + "\n")
		file.close()
	return counts


## Removes from `folder` the files to translate of scripts no longer
## waiting (not in `waiting`: translated by the importer or by the project,
## or gone from the project), as long as nobody wrote in them: their
## function still `pass` or `return false`. A `.uid` left alone goes too.
static func prune_to_translate(folder: String, waiting: Dictionary[String, bool]) -> int:
	var removed := 0
	for file in (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	):
		if not file.ends_with(".gd") or waiting.has(file.get_basename()):
			continue
		var text := FileAccess.get_file_as_string(folder.path_join(file))
		if not _StudioEvents.untouched(text):
			continue
		DirAccess.remove_absolute(folder.path_join(file))
		removed += 1
	for file in (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	):
		if (
			file.ends_with(".gd.uid")
			and not FileAccess.file_exists(folder.path_join(file.trim_suffix(".uid")))
		):
			DirAccess.remove_absolute(folder.path_join(file))
	return removed


## Writes Studio's common events, as `events` reads them, as the engine's:
## `<number>.tres` in `folder`. Returns how many.
func write_common_events(events: _StudioEvents, folder: String) -> int:
	var count := 0
	DirAccess.make_dir_recursive_absolute(folder)
	var commons := events.common_events()
	for number: int in commons:
		var entry: Dictionary = commons[number]
		var common := WgCommonEvent.new()
		common.trigger = clampi(int(entry.get("trigger", 0)), 0, 2) as WgCommonEvent.Trigger
		common.switch = StringName("switch_%d" % int(entry.get("switch_id", 0)))
		common.commands = events.build_commands(entry.get("list", []))
		if _StudioSave.save(common, folder.path_join("%d.tres" % number)) == OK:
			count += 1
	return count
