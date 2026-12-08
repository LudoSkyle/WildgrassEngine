## The engine's calls and properties by a written name, found line by line:
## `call`, `callv`, `call_deferred`, `set`, and `get` with one argument (with
## two, it is a dictionary's). Shared by the engine's check and each
## module's.
extends RefCounted

const ROOT := "res://addons/wildgrass/"

static var _pattern := RegEx.create_from_string(
	'\\.(call|callv|call_deferred|set)\\(&"|\\.get\\(&"[^"]*"\\)'
)


## Every line of the scripts under `folder` calling by name, as `file: line`,
## the file relative to the engine's folder; the folders of `skipped` left
## out.
static func places(folder: String, skipped: Array[String] = []) -> Array[String]:
	var found: Array[String] = []
	for path: String in _scripts(folder, skipped):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if _pattern.search(line) != null:
				found.append("%s: %s" % [path.trim_prefix(ROOT), line.strip_edges()])
	return found


## The kept places of `entries` (`[file, line, why]`), as `places()` names
## them, each with why.
static func kept(entries: Array[Array]) -> Dictionary[String, String]:
	var named: Dictionary[String, String] = {}
	for entry in entries:
		named["%s: %s" % [entry[0], entry[1]]] = str(entry[2])
	return named


static func _scripts(folder: String, skipped: Array[String]) -> Array[String]:
	var found: Array[String] = []
	if folder in skipped:
		return found
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder + file)
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder + sub + "/", skipped))
	return found
