## The keys of words written in scripts and scenes, and what a word list
## owes them: the engine's tests read the engine's so, the Studio layer's
## its own.
extends RefCounted

## Every key the engine writes, with its line: the texts' spec page.
const LIST := "res://docs/spec/texts.md"


## The keys written in `folder`'s scripts and scenes, not in a folder of
## `skipped` (each ending with "/"), sorted, once each; a key built from a
## written start and an id (`"wg.debug.moment." + id`) shows as that start.
static func keys_in(folder: String, skipped: Array[String] = []) -> Array[String]:
	var found: Dictionary[String, bool] = {}
	var pattern := RegEx.create_from_string('"(wg(?:\\.[a-z0-9_]+)+\\.?)"')
	for path in _files_in(folder, skipped):
		for hit in pattern.search_all(FileAccess.get_file_as_string(path)):
			found[hit.get_string(1)] = true
	var keys: Array[String] = []
	keys.assign(found.keys())
	keys.sort()
	return keys


## What is wrong between the `keys` written and the words: a key that none
## of `own` and `others` gives in English, or that is not in the list; a
## word of `own` whose key is written nowhere.
static func missing(
	keys: Array[String], own: Translation, others: Array[Translation] = []
) -> Array[String]:
	var listed := FileAccess.get_file_as_string(LIST)
	var all: Array[Translation] = [own]
	all.append_array(others)
	var found: Array[String] = []
	for key: String in keys.filter(
		func(written: String) -> bool: return not written.ends_with(".")
	):
		var given := all.any(
			func(words: Translation) -> bool: return not String(words.get_message(key)).is_empty()
		)
		if not given:
			found.append("no English: " + key)
		if not listed.contains("`%s`" % key):
			found.append("not in the list: " + key)
	for key: String in own.get_message_list():
		var built := keys.any(
			func(start: String) -> bool: return start.ends_with(".") and key.begins_with(start)
		)
		if not key.is_empty() and key not in keys and not built:
			found.append("written nowhere: " + key)
	return found


static func _files_in(folder: String, skipped: Array[String]) -> Array[String]:
	var paths: Array[String] = []
	if (folder.trim_suffix("/") + "/") in skipped:
		return paths
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd") or file.ends_with(".tscn"):
			paths.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		paths.append_array(_files_in(folder.path_join(sub), skipped))
	return paths
