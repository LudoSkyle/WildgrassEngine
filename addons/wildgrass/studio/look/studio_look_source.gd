## Reads Studio's look (feature 27) from a Studio project: its fonts
## (`texts_config.json`), its windowskins' builders and the message frames
## (`window.json`), its message box's lines and spacing, its types' rows in
## the types' sheet (`Studio/types/*.json`: each one's `id`).
extends RefCounted


## The `look` config's data of the Studio project whose `Data` folder is
## `data_folder`, its fonts in `fonts_folder` and its windowskins in
## `skins_folder`, its interface pictures in `interface_folder`.
static func read(
	data_folder: String, fonts_folder: String, skins_folder: String, interface_folder: String
) -> Dictionary:
	var made := {
		"fonts_folder": fonts_folder,
		"skins_folder": skins_folder,
		"interface_folder": interface_folder
	}
	var texts := _json(data_folder.path_join("configs/texts_config.json"))
	var fonts := {}
	for written: Variant in (texts.get("fonts", {}) as Dictionary).get("ttfFiles", []):
		if written is Dictionary:
			var given: Dictionary = written
			fonts[str(int(given.get("id", 0)))] = {
				"file": "%s.ttf" % given.get("name", ""),
				"size": int(given.get("size", 13)),
				"line": int(given.get("lineHeight", 16))
			}
	if not fonts.is_empty():
		made["fonts"] = fonts
	var messages: Dictionary = (texts.get("messages", {}) as Dictionary).get("any", {})
	if messages.has("lineCount"):
		made["message_lines"] = int(messages["lineCount"])
	if messages.has("borderSpacing"):
		made["border"] = int(messages["borderSpacing"])
	var window := _json(data_folder.path_join("configs/window.json"))
	if window.get("builders") is Dictionary:
		made["builders"] = window["builders"]
	if window.get("message_frames") is Dictionary:
		var frames := []
		for skin: String in window["message_frames"]:
			frames.append({"skin": skin, "name": str(window["message_frames"][skin])})
		made["frames"] = frames
	var rows := {}
	var types_folder := data_folder.path_join("Studio/types")
	if DirAccess.dir_exists_absolute(types_folder):
		for file: String in DirAccess.get_files_at(types_folder):
			if file.ends_with(".json"):
				var type := _json(types_folder.path_join(file))
				if type.has("dbSymbol") and type.has("id"):
					rows[str(type["dbSymbol"])] = int(type["id"])
	if not rows.is_empty():
		made["type_rows"] = rows
	return made


## The dialogue config's frames for the look's: a style per skin, named as
## Studio names it.
static func dialogue_frames(look: Dictionary) -> Array:
	var frames := []
	for frame: Variant in look.get("frames", []):
		frames.append({"style": str(frame["skin"]), "name": str(frame["name"])})
	return frames


## The skin the project gives its speakers' windows (`nameWindowSkin`), ""
## if none.
static func speaker_skin(data_folder: String) -> String:
	var texts := _json(data_folder.path_join("configs/texts_config.json"))
	var messages: Dictionary = (texts.get("messages", {}) as Dictionary).get("any", {})
	var skin: Variant = messages.get("nameWindowSkin")
	return skin if skin is String else ""


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
