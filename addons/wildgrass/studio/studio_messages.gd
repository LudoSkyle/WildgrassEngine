## The words of Studio's events (feature 10 quater): a message or a choice
## that names a line of Studio's dialog files becomes a key, its words in
## each language written into a translation file; Studio's codes in them
## become the engine's tags and placeholders, read in the order Studio reads
## them. What the engine cannot show yet is counted, never kept as code.
extends RefCounted

const _DialogFiles := preload("res://addons/wildgrass/studio/studio_dialog_files.gd")
const _Codes := preload("res://addons/wildgrass/studio/studio_codes.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _MarshalReader := preload("res://addons/wildgrass/studio/marshal_reader.gd")

## Studio's money sign, after a space that must not break.
const MONEY := " $"
## The flag Studio reads as the player's gender (switch 1: a girl).
const GIRL := _Codes.GIRL
## Studio's item messages (its text file 41): the lines the items' words
## say (found, given, a TM's, no room), and the one code the reference
## fills in them, the count and a space.
const ITEM_FILE := 100041
const ITEM_LINES: Array[int] = [0, 1, 3, 4, 6, 7]
const ITEM_COUNT := "[VAR 1402(0001)]"
## Studio's names of the keys, as Godot's input actions.
const KEYS: Dictionary[String, String] = {
	"a": "ui_accept",
	"b": "ui_cancel",
	"x": "ui_focus_next",
	"y": "ui_focus_prev",
	"up": "ui_up",
	"down": "ui_down",
	"left": "ui_left",
	"right": "ui_right",
	"start": "ui_menu",
	"select": "ui_select",
	"l": "button_l",
	"r": "button_r",
	"l2": "button_l2",
	"r2": "button_r2",
}
## The reference's picture caches a picture in the text names (`\img[name,
## icon]`), as their folders of the graphics.
const PICTURE_FOLDERS: Dictionary[String, String] = {
	"animation": "animations",
	"autotile": "autotiles",
	"b_icon": "pokedex/pokeicon",
	"ball": "ball",
	"battleback": "battlebacks",
	"battler": "battlers",
	"character": "characters",
	"fog": "fogs",
	"foot_print": "pokedex/footprints",
	"icon": "icons",
	"interface": "interface",
	"panorama": "panoramas",
	"particle": "particles",
	"pc": "pc",
	"picture": "pictures",
	"poke_back": "pokedex/pokeback",
	"poke_front": "pokedex/pokefront",
	"pokedex": "pokedex",
	"tileset": "tilesets",
	"title": "titles",
	"transition": "transitions",
	"windowskin": "windowskins",
}

## The Studio project's `Data` folder.
var data_folder := ""
## What could not be shown yet, by what it is: "message: a picture".
var counts: Dictionary[String, int] = {}
## The text variables scripts set (`[POKE]`): placeholders, `{poke}`.
var text_variables: Array[String] = []
## The column of Studio's text files for a Godot locale, where the two
## differ (`{"ja": "kana"}`): the game's `studio` config's, read when made.
var columns: Dictionary[String, String] = {}
## The words written so far: key -> {language: text}.
var translations: Dictionary[String, Dictionary] = {}
## The pictures the messages converted so far show, by their path in the
## graphics folder, without `.png`: `battlers/steven_sma`.
var pictures: Dictionary[String, bool] = {}

var _dialogs := _DialogFiles.new()
var _counting := true
var _colors: Image
var _big := -1
var _languages: Array[String] = []
var _actors: Dictionary[int, String] = {}
var _ref := RegEx.create_from_string("^([0-9]+),( |)([0-9]+)")
var _whole_text := RegEx.create_from_string("^\\\\t\\[([0-9]+), *([0-9]+)\\]$")
var _properties_pattern := RegEx.create_from_string(":\\[([^\\]]+)\\]:")
var _markers_pattern := RegEx.create_from_string(
	(
		"(?i)\\\\c\\[([0-9]+)\\]|\\[WAIT "
		+ "([0-9]+)\\]|\\\\s\\[([bir]+)\\]|\\\\\\^|\\\\spd\\[([0-9]+)\\]|"
		+ "\\\\img\\[([^\\]]+)\\]"
	)
)


func _init(data: String) -> void:
	data_folder = data
	columns = _game_columns()


## The game's `studio` config's `columns` (`res://config/studio.json`).
static func _game_columns() -> Dictionary[String, String]:
	var paths := _Paths.new()
	var registry := _ConfigRegistry.new(paths, _Log.new())
	registry.register(&"studio", WgStudioConfig, "studio")
	return (registry.get_config(&"studio") as WgStudioConfig).columns


## The languages Studio's dialog files give that Godot knows, in their
## order, a column `columns` maps as its locale (`kana` as `ja`).
func languages() -> Array[String]:
	if not _languages.is_empty():
		return _languages
	var folder := data_folder.path_join(_DialogFiles.FOLDER)
	for file in (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	):
		if not file.ends_with(".csv") or not file.get_basename().is_valid_int():
			continue
		var header: PackedStringArray = _file(file.get_basename().to_int()).get(
			"header", PackedStringArray()
		)
		for column: String in header:
			var code := _DialogFiles.locale_of(column, columns)
			if not code in _languages and TranslationServer.get_all_languages().has(code):
				_languages.append(code)
		if not _languages.is_empty():
			break
	return _languages


## What a message or a choice of an event says: a key when it names a line
## of Studio's files (its words written for each language), else its words.
func text_of(raw: String) -> String:
	var found := _ref.search(raw)
	if found != null:
		return _key(found.get_string(1).to_int(), found.get_string(3).to_int())
	found = _whole_text.search(raw.strip_edges())
	if found != null:
		return _key(100000 + found.get_string(1).to_int(), found.get_string(2).to_int())
	var lines := _lines_of(raw)
	if not lines.is_empty():
		return _joined_key(lines)
	return convert_text(raw, _default_language())


## A message of nothing but Studio's lines, one a row (`\t[38,0]` then
## `\t[38,1]`): each [file, line]; empty if it is not one.
func _lines_of(raw: String) -> Array:
	var rows := raw.strip_edges().split("\n")
	if rows.size() < 2:
		return []
	var lines := []
	for row in rows:
		var found := _whole_text.search(row.strip_edges())
		if found == null:
			return []
		lines.append([100000 + found.get_string(1).to_int(), found.get_string(2).to_int()])
	return lines


## The key of Studio's `lines` said one a row (`dialogs.100038.0+1`), their
## words joined in each language.
func _joined_key(lines: Array) -> String:
	var parts: Array[String] = []
	for each: Array in lines:
		parts.append(("%d" % each[1]) if each[0] == lines[0][0] else "%d.%d" % [each[0], each[1]])
	var key := "dialogs.%d.%s" % [lines[0][0], "+".join(parts)]
	if not translations.has(key):
		var words := {}
		for code in languages():
			var said: Array[String] = []
			for each: Array in lines:
				said.append(convert_text(line(each[0], each[1], code), code))
			words[code] = "\n".join(said)
		translations[key] = words
	return key


## Studio's `text`, in `language`, as the engine shows it.
func convert_text(text: String, language: String) -> String:
	text = text.replace("\\\\", "\u0001")
	text = _sub(
		text,
		"(?i)\\\\v\\[([0-9]+)\\]",
		func(m: RegExMatch) -> String: return "{value:variable_%s}" % m.get_string(1)
	)
	text = _sub(text, "(?i)\\\\n\\[([0-9]+)\\]", _actor_name)
	text = _sub(
		text,
		"(?i)\\\\p\\[([0-9]+)\\]",
		func(m: RegExMatch) -> String: return "{party:%s}" % m.get_string(1)
	)
	text = _sub(
		text,
		"\\\\d\\[ *([0-9]+) *, *([0-9]+) *\\]",
		func(m: RegExMatch) -> String:
			return "{daycare:variable_%s,%s}" % [m.get_string(1), m.get_string(2)]
	)
	text = _sub(
		text,
		"\\\\d\\[[^\\]]*\\]",
		func(_m: RegExMatch) -> String: return _count("message: a day care's Pokémon", "")
	)
	text = _sub(text, "(?i)\\\\k\\[([^\\]]+)\\]", _key_name)
	text = text.replace("\\E", "{flag:%s?e|}" % GIRL)
	text = _sub(text, "(?i)\\\\f\\[([^\\]]+)\\]", _gendered)
	text = _sub(
		text,
		"(?i)\\\\t\\[([0-9]+), *([0-9]+)\\]",
		func(m: RegExMatch) -> String:
			return line(100000 + m.get_string(1).to_int(), m.get_string(2).to_int(), language)
	)
	text = text.replace("...", "…").replace(" $", MONEY)
	for token in text_variables:
		text = text.replace(token, "{%s}" % token.trim_prefix("[").trim_suffix("]").to_lower())
	text = _Codes.values(_Codes.genders(_Codes.plurals(text)))
	var tags := ""
	if text.contains("\\G") or text.contains("\\g"):
		tags += "[money]"
		text = text.replace("\\G", "").replace("\\g", "")
	for found: RegExMatch in _properties_pattern.search_all(text):
		tags += _properties(found.get_string(1))
	text = _properties_pattern.sub(text, "", true)
	return tags + _markers(text).replace("\u0001", "\\")


## The words of line `at` of Studio's file `file` in `language`, Studio's
## codes left in: the cell, else the fallback language's, else the first.
func line(file: int, at: int, language: String) -> String:
	var data := _file(file)
	if not _DialogFiles.has_line(data, at):
		_count("message: no line %d in Studio's file %d" % [at, file], "")
		return ""
	return _DialogFiles.pick(data, at, language, columns)


## Writes the words of every key into `path`, a translation file Godot reads
## (`keys`, then a column per language), and sets its import to take the
## words as written: Godot would read `\v` in Studio's own words as a code.
## `keep_others`: the file's keys not written now stay, with their words (a
## part of the maps imported). Returns false if it cannot.
func write_translations(path: String, keep_others := false) -> bool:
	var codes := languages()
	var rows: Dictionary = _rows_of(path) if keep_others else {}
	rows.merge(translations, true)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var header := PackedStringArray(["keys"])
	header.append_array(PackedStringArray(codes))
	file.store_csv_line(header)
	var keys := rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for key: String in keys:
		var row := PackedStringArray([key])
		for code in codes:
			row.append(str((rows[key] as Dictionary).get(code, "")))
		file.store_csv_line(row)
	file.close()
	return _keep_words_as_written(path + ".import")


## The words of each key of the translation file at `path`, by language
## code; {} if there is none.
static func _rows_of(path: String) -> Dictionary:
	var rows := {}
	var file := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if file == null:
		return rows
	var header := file.get_csv_line()
	while file.get_position() < file.get_length():
		var line := file.get_csv_line()
		if line.is_empty() or line[0].is_empty():
			continue
		var words := {}
		for column in range(1, mini(line.size(), header.size())):
			words[header[column]] = line[column]
		rows[line[0]] = words
	return rows


## The import settings of the translation file at `import_path`: its words
## not unescaped. An existing file keeps its other settings.
static func _keep_words_as_written(import_path: String) -> bool:
	var settings := ConfigFile.new()
	if FileAccess.file_exists(import_path):
		settings.load(import_path)
	else:
		settings.set_value("remap", "importer", "csv_translation")
		settings.set_value("remap", "type", "Translation")
	settings.set_value("params", "unescape_keys", false)
	settings.set_value("params", "unescape_translations", false)
	return settings.save(import_path) == OK


## The key of line `at` of Studio's text file `file`, its words written
## with the others (`ext_text()` in a script).
func text_key(file: int, at: int) -> String:
	return _key(file, at)


## The lines of Studio's item messages as keys, the count kept as
## `{count_1}`.
func item_keys() -> void:
	for at in ITEM_LINES:
		_key(ITEM_FILE, at, {ITEM_COUNT: "{count_1}"})


## The key of line `at` of `file`, its words written in each language;
## `replaced`: Studio's codes given another text first.
func _key(file: int, at: int, replaced := {}) -> String:
	var key := "dialogs.%d.%d" % [file, at]
	if not translations.has(key):
		var words := {}
		for code in languages():
			# What cannot be shown is counted once, in the first language.
			_counting = code == languages()[0]
			var said := line(file, at, code)
			for code_text: String in replaced:
				said = said.replace(code_text, replaced[code_text])
			words[code] = convert_text(said, code)
		_counting = true
		translations[key] = words
	return key


func _default_language() -> String:
	var codes := languages()
	return codes[0] if not codes.is_empty() else "en"


## `\N[1]`, the player's name; another actor's, its name in the project
## (`Actors.rxdata`), as the game starts; one it has not is counted.
func _actor_name(found: RegExMatch) -> String:
	if found.get_string(1) == "1":
		return "{player}"
	var named := str(_actor_names().get(found.get_string(1).to_int(), ""))
	if named.is_empty():
		return _count("message: an actor's name", "")
	return named


## Studio's names of keys (`\k[L]`) as `{key:action}`; one without an
## action (L3, R3, Home) counted.
func _key_name(found: RegExMatch) -> String:
	var key := found.get_string(1).to_lower()
	if not KEYS.has(key):
		return _count("message: the key %s" % key, "")
	return "{key:%s}" % KEYS[key]


## The project's actors' names by their number, read once.
func _actor_names() -> Dictionary[int, String]:
	if _actors.is_empty():
		_actors[0] = ""
		var listed: Variant = _MarshalReader.new().read_file(data_folder.path_join("Actors.rxdata"))
		for actor: Variant in listed if listed is Array else []:
			var fields: Dictionary = actor if actor is Dictionary else {}
			if fields.get("name") is String:
				_actors[int(fields.get("id", 0))] = fields["name"]
	return _actors


## `\f[girl§boy]`: the form for the player's gender.
func _gendered(found: RegExMatch) -> String:
	var forms := found.get_string(1).split("§")
	return "{flag:%s?%s|%s}" % [GIRL, forms[0], forms[1] if forms.size() > 1 else ""]


## The properties of `:[name=…;align=…]:` as the engine's tags.
func _properties(properties: String) -> String:
	var tags := ""
	for property in properties.split(";"):
		var key := property.get_slice("=", 0)
		var value := property.substr(key.length() + 1)
		match key:
			"name":
				var parts := value.split(",")
				tags += "[speaker=%s]" % _escaped(parts[0])
				if parts.size() > 1 and parts[1].is_valid_int():
					tags += "[speaker_color=#%s]" % _color(parts[1].to_int()).to_html(false)
			"align":
				tags += "[align=%s]" % value
			"lookto":
				tags += "[look_to=%s]" % value
			"face":
				tags += _portrait(value)
			"city":
				tags += _inset(value)
			"can_skip":
				tags += "[walk_away]"
			"windowskin":
				tags += (
					"[style=%s]" % _escaped(value.strip_edges())
					if not value.strip_edges().is_empty()
					else _count("message: a windowskin without a name", "")
				)
			_:
				_count("message: %s" % key, "")
	return tags


## The reference's city picture, a name in its `pictures` folder, as the
## engine's inset: `[inset=pictures/name]`, the picture kept in `pictures`.
func _inset(city: String) -> String:
	var named := city.strip_edges()
	if named.is_empty():
		return _count("message: a city without a picture", "")
	pictures["pictures/" + named] = true
	return "[inset=pictures/%s]" % _escaped(named)


## The reference's picture in the text, `name[,cache[,dx,dy]]`, `cache` one
## of `PICTURE_FOLDERS` (`picture` if none), as the engine's
## `[picture=folder/name[,dx,dy]]`; the picture kept in `pictures`.
func _picture(marker: String) -> String:
	var parts := marker.split(",")
	var named := parts[0].strip_edges()
	var cache := parts[1].strip_edges() if parts.size() > 1 else "picture"
	if named.is_empty() or not PICTURE_FOLDERS.has(cache):
		return _count("message: a picture from %s" % cache, "")
	var picture := PICTURE_FOLDERS[cache] + "/" + named
	pictures[picture] = true
	var shift := ""
	if parts.size() > 2:
		shift = ",%d,%d" % [parts[2].to_int(), parts[3].to_int() if parts.size() > 3 else 0]
	return "[picture=%s%s]" % [_escaped(picture), shift]


## The reference's face, `x,name,opacity,mirror`, as the engine's portrait,
## its name first: `battlers/name,x[,opacity[,mirror]]`; the picture kept
## in `pictures`. Its mirror is "true".
func _portrait(face: String) -> String:
	var parts := face.split(",")
	var named := parts[1].strip_edges() if parts.size() > 1 else ""
	if named.is_empty():
		return _count("message: a face without a picture", "")
	var picture := "battlers/" + named
	pictures[picture] = true
	var asked: Array[String] = [picture, str(parts[0].to_int())]
	if parts.size() > 2:
		asked.append(str(clampi(parts[2].to_int(), 0, 255)))
	if parts.size() > 3 and parts[3].strip_edges() == "true":
		asked.append("mirror")
	return "[portrait=%s]" % ",".join(asked)


## Studio's markers as the engine's tags; the rest escaped.
func _markers(text: String) -> String:
	var result := ""
	var from := 0
	var colored := false
	var color_tag := ""
	var big := false
	var styles: Array[String] = []
	for found: RegExMatch in _markers_pattern.search_all(text):
		result += _escaped(text.substr(from, found.get_start() - from))
		from = found.get_end()
		if not found.get_string(1).is_empty():
			if colored:
				result += "[/color]"
			colored = found.get_string(1).to_int() != 0
			if colored:
				color_tag = "[color=#%s]" % _color(found.get_string(1).to_int()).to_html(false)
				result += color_tag
		elif not found.get_string(2).is_empty():
			result += _Codes.pause(found.get_string(2).to_int())
		elif not found.get_string(3).is_empty():
			while not styles.is_empty():
				result += "[/%s]" % styles.pop_back()
			var style := found.get_string(3).to_lower()
			if not "r" in style:
				for tag: String in ["b", "i"]:
					if tag in style:
						result += "[%s]" % tag
						styles.append(tag)
		elif found.get_string() == "\\^":
			if big:
				continue
			if _big_size() <= 0:
				_count("message: big text", "")
				continue
			# Big to the end of the message: around the colour and styles open.
			for at in range(styles.size() - 1, -1, -1):
				result += "[/%s]" % styles[at]
			result += ("[/color]" if colored else "") + "[font_size=%d]" % _big_size()
			result += color_tag if colored else ""
			for tag in styles:
				result += "[%s]" % tag
			big = true
		elif not found.get_string(4).is_empty():
			# The reference's speed, its letters a second whatever the player's.
			var speed := found.get_string(4).to_int() * _Studio.LETTERS_PER_SECOND
			result += "[speed=%d/s]" % speed if speed > 0.0 else "[speed]"
		else:
			result += _picture(found.get_string(5))
	result += _escaped(text.substr(from))
	while not styles.is_empty():
		result += "[/%s]" % styles.pop_back()
	if colored:
		result += "[/color]"
	if big:
		result += "[/font_size]"
	return result


## The size of the reference's big text (`\^`): its font 1's in
## `configs/texts_config.json`, read once; 0 without one.
func _big_size() -> int:
	if _big < 0:
		_big = 0
		var path := data_folder.path_join("configs/texts_config.json")
		var texts: Variant = (
			JSON.parse_string(FileAccess.get_file_as_string(path))
			if FileAccess.file_exists(path)
			else null
		)
		var fonts: Variant = (texts as Dictionary).get("fonts") if texts is Dictionary else null
		var files: Variant = (fonts as Dictionary).get("ttfFiles") if fonts is Dictionary else null
		for font: Variant in files if files is Array else []:
			if font is Dictionary and int((font as Dictionary).get("id", -1)) == 1:
				_big = int((font as Dictionary).get("size", 0))
	return _big


## Studio's text colour `index`: the fill row of its colour picture.
## Studio's text colors, by number, as `#rrggbb`: its palette's second row
## (`graphics/windowskins/_colors.png`); empty without one.
func palette() -> Array[String]:
	var colors: Array[String] = []
	if not FileAccess.file_exists(_palette_file()):
		return colors
	for index in _colors_image().get_width():
		colors.append("#" + _color(index).to_html(false))
	return colors


func _color(index: int) -> Color:
	var image := _colors_image()
	return image.get_pixel(clampi(index, 0, image.get_width() - 1), 1)


## Studio's palette, read once; white without one.
func _colors_image() -> Image:
	if _colors == null:
		var path := _palette_file()
		_colors = Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if _colors == null:
			_colors = Image.create(1, 3, false, Image.FORMAT_RGBA8)
			_colors.fill(Color.WHITE)
	return _colors


func _palette_file() -> String:
	return data_folder.path_join("../graphics/windowskins/_colors.png").simplify_path()


## `[` written as text, never read as a tag.
static func _escaped(text: String) -> String:
	return text.replace("[", "[lb]")


func _count(what: String, shown: String) -> String:
	if _counting:
		counts[what] = counts.get(what, 0) + 1
	return shown


static func _sub(text: String, pattern: String, fill: Callable) -> String:
	var found := RegEx.create_from_string(pattern)
	var result := ""
	var from := 0
	for each: RegExMatch in found.search_all(text):
		result += text.substr(from, each.get_start() - from) + str(fill.call(each))
		from = each.get_end()
	return result + text.substr(from)


func _file(file: int) -> Dictionary:
	return _dialogs.read(data_folder.path_join(_DialogFiles.FOLDER + "%d.csv" % file))
