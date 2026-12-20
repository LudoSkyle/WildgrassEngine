## The player's options: what can be set, each applied as it changes and kept
## on the player's machine, apart from any saved game.
class_name WgOptionsService
extends RefCounted

signal changed(id: StringName, value: Variant)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## Where the options are kept.
var file_path: String

var _config: _ConfigRegistry
## id -> the option as added.
var _options: Dictionary[StringName, Dictionary] = {}
## id -> its value, kept or not yet.
var _values: Dictionary[StringName, Variant] = {}
## Values read from the file for options not added yet.
var _read: Dictionary = {}
var _dialogue: _Dialogue
var _texts: _Texts


func _init(paths: _Paths, logger: _Log, config_registry: _ConfigRegistry) -> void:
	log = logger
	_config = config_registry
	file_path = paths.user_file("options.json")


func config() -> WgOptionsConfig:
	return _config.get_config(&"options") as WgOptionsConfig


## Adds an option: `values` (an array, or a callable returning one),
## `default`, `apply` (a callable given the value), and for the screen
## `name`, `description`, `texts` (one per value), `slider`, `format`. Its
## kept value, if any, is applied at once. False, logged, without values or
## a default among them. An entry that opens a screen has `opens`, the
## screen's name, in place of values: shown with no value, confirm opens it.
func add_option(id: StringName, option: Dictionary) -> bool:
	if option.get("opens") is StringName and not str(option["opens"]).is_empty():
		_options[id] = option
		return true
	if not (option.get("values") is Array or option.get("values") is Callable):
		log.error(&"options", "option '%s' needs values" % id)
		return false
	_options[id] = option
	var values := values_of(id)
	if not values.is_empty() and option.get("default") not in values:
		log.error(
			&"options",
			"option '%s': its default %s is not among its values" % [id, option.get("default")]
		)
		_options.erase(id)
		return false
	var key := str(id)
	var kept: Variant = _read.get(key, option.get("default"))
	if _read.has(key) and not values.is_empty() and _index(values, kept) < 0:
		log.warn(
			&"options",
			"option '%s': %s is not among its values; using %s" % [id, kept, option.get("default")]
		)
		kept = option.get("default")
	_values[id] = (
		values[_index(values, kept)] if _index(values, kept) >= 0 else option.get("default")
	)
	_apply(id)
	return true


func has_option(id: StringName) -> bool:
	return _options.has(id)


func option(id: StringName) -> Dictionary:
	return _options.get(id, {})


## The values an option may take now.
func values_of(id: StringName) -> Array:
	var option: Dictionary = _options.get(id, {})
	var found: Variant = option.get("values", [])
	if found is Callable:
		found = (found as Callable).call()
	return found if found is Array else []


## True if the player's machine kept a value for `id`.
func was_kept(id: StringName) -> bool:
	return _read.has(str(id))


func value(id: StringName) -> Variant:
	return _values.get(id)


## Sets an option, applies it and keeps it; with `keep` false, kept by a
## later `write()` (the options screen writes once, as it closes). False,
## logged, for an unknown option or a value not among its values.
func set_value(id: StringName, new_value: Variant, keep := true) -> bool:
	if not _options.has(id):
		log.error(&"options", "no option '%s'" % id)
		return false
	var values := values_of(id)
	var at := _index(values, new_value)
	if at < 0:
		log.error(&"options", "option '%s': %s is not among its values" % [id, new_value])
		return false
	_values[id] = values[at]
	_apply(id)
	if keep:
		write()
	changed.emit(id, _values[id])
	return true


## The options shown, in the config's order: those added, with two values or
## more, and the entries that open a screen.
func shown() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: String in config().order:
		var id := StringName(key)
		if _options.has(id) and (values_of(id).size() >= 2 or not opens(id).is_empty()):
			ids.append(id)
	return ids


## The screen an entry opens; empty for an option with values.
func opens(id: StringName) -> StringName:
	var found: Variant = option(id).get("opens", &"")
	return found if found is StringName else &""


## The text of an option's value: its `texts`, else `format`, else the value;
## empty for an entry that opens a screen.
func text_of(id: StringName) -> String:
	if not opens(id).is_empty():
		return ""
	var found := option(id)
	var values := values_of(id)
	var at := _index(values, value(id))
	var texts: Array = found.get("texts") if found.get("texts") is Array else []
	if at >= 0 and at < texts.size():
		return str(texts[at])
	if found.has("format"):
		return str(found["format"]) % value(id)
	return str(value(id))


## Reads the kept options; each option added since takes its value from them.
func read() -> void:
	_read = {}
	if not FileAccess.file_exists(file_path):
		return
	var parser := JSON.new()
	if (
		parser.parse(FileAccess.get_file_as_string(file_path)) != OK
		or not parser.data is Dictionary
	):
		log.error(&"options", "%s is not a JSON object; using the defaults" % file_path.get_file())
		return
	_read = parser.data


## What the player's machine keeps under `key`, beside the options (the
## controls' bindings); null if nothing.
func stored(key: String) -> Variant:
	return _read.get(key)


## Keeps `value` under `key`, beside the options, written by the next
## `write()`; null takes it away.
func store(key: String, value: Variant) -> void:
	if value == null:
		_read.erase(key)
	else:
		_read[key] = value


## Keeps every option's value, and those read for options not added.
func write() -> void:
	var kept := _read.duplicate()
	for id: StringName in _values:
		kept[str(id)] = _values[id]
	DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		log.error(
			&"options",
			"cannot write %s: %s" % [file_path, error_string(FileAccess.get_open_error())]
		)
		return
	file.store_string(JSON.stringify(kept, "\t"))
	_read = kept


## The engine's options: message speed, message frame, volume, language.
func add_engine_options(dialogue: _Dialogue, texts: _Texts) -> void:
	_dialogue = dialogue
	_texts = texts
	add_option(
		&"message_speed",
		{
			"name": "wg.options.text_speed",
			"description": "wg.options.text_speed_help",
			"values": range(1, config().message_speeds.size() + 1),
			# Slow, normal and fast name three speeds; others show their number.
			"texts":
			(
				["wg.options.slow", "wg.options.normal", "wg.options.fast"]
				if config().message_speeds.size() == 3
				else []
			),
			"default": config().message_speed,
			"apply": _apply_speed,
		}
	)
	add_option(
		&"message_frame",
		{
			"name": "wg.options.message_frame",
			"description": "wg.options.message_frame_help",
			"values": _frame_styles,
			"texts": _frame_names(),
			# The first frame listed: Studio's lists no plain one.
			"default": _frame_styles()[0] if not _frame_styles().is_empty() else "",
			"apply": _apply_frame,
		}
	)
	add_option(
		&"volume",
		{
			"name": "wg.options.volume",
			"description": "wg.options.volume_help",
			"values": range(0, 101),
			"slider": true,
			"format": "%d%%",
			"default": 100,
			"apply": _apply_volume,
		}
	)
	add_option(
		&"language",
		{
			"name": "wg.options.language",
			"description": "wg.options.language_help",
			"values": texts.languages,
			"texts": texts.languages().map(texts.language_name),
			"default":
			(
				texts.language
				if texts.language in texts.languages()
				else (texts.languages()[0] if not texts.languages().is_empty() else "")
			),
			"apply": _apply_language,
		}
	)


## The volumes of the music, the effects and the cries, each its bus's
## (`buses`: kind -> bus name, the `audio` config's).
func add_volume_options(buses: Dictionary) -> void:
	for spec: Array in [
		[&"music_volume", "wg.options.music", "wg.options.music_help", "music"],
		[&"effects_volume", "wg.options.effects", "wg.options.effects_help", "effects"],
		[&"cries_volume", "wg.options.cries", "wg.options.cries_help", "cries"],
	]:
		add_option(
			spec[0],
			{
				"name": spec[1],
				"description": spec[2],
				"values": range(0, 101),
				"slider": true,
				"format": "%d%%",
				"default": 100,
				"apply": _apply_bus_volume.bind(StringName(str(buses.get(spec[3], "Master")))),
			}
		)


## Running without holding the run action (`walkers.auto_run`), as
## Studio's option: shown only when the config's order names it.
func add_run_option(walkers: WgWalkersService) -> void:
	add_option(
		&"auto_run",
		{
			"name": "wg.options.auto_run",
			"description": "wg.options.auto_run_help",
			# On first, as the reference lists them.
			"values": [true, false],
			"texts": ["wg.options.on", "wg.options.off"],
			"default": false,
			"apply": _apply_run.bind(walkers),
		}
	)


## Saving at each change of map (`WgAutosave`), off at first: added only
## when the game's `save` config turns `autosave` on. An `order` that does
## not name it hides it: warned.
func add_autosave_option(game_autosaves: bool) -> void:
	if not game_autosaves:
		return
	add_option(
		&"autosave",
		{
			"name": "wg.options.autosave",
			"description": "wg.options.autosave_help",
			"values": [true, false],
			"texts": ["wg.options.on", "wg.options.off"],
			"default": false,
		}
	)
	if not "autosave" in config().order:
		log.warn(&"options", "the game autosaves, but the options' order hides the option")


## The battle style, as Studio's option (feature 33, step 7c): "Switch",
## the player asked to switch when the trainer's Pokémon fainted, or "Set";
## `battles.offers_switch`.
func add_battle_style_option(battles: WgBattlesService) -> void:
	add_option(
		&"battle_style",
		{
			"name": "wg.options.battle_style",
			"description": "wg.options.battle_style_help",
			"values": [true, false],
			"texts": ["wg.options.switch", "wg.options.set"],
			"default": true,
			"apply": _apply_battle_style.bind(battles),
		}
	)


## The pause menu's style (`menu_style`): the scene `screens` opens as
## the menu, among the config's `menu_styles`. Added only when it lists two
## or more.
func add_menu_style_option(screens: WgScreensService) -> void:
	var styles := config().menu_styles
	if styles.size() < 2:
		return
	add_option(
		&"menu_style",
		{
			"name": "wg.options.menu_style",
			"description": "wg.options.menu_style_help",
			"values": styles.map(func(style: Dictionary) -> String: return str(style["scene"])),
			"texts":
			styles.map(func(style: Dictionary) -> String: return str(style.get("name", ""))),
			"default": str(styles[0]["scene"]),
			"apply": _apply_menu_style.bind(screens),
		}
	)


func _apply(id: StringName) -> void:
	var apply: Variant = _options[id].get("apply")
	if apply is Callable and (apply as Callable).is_valid():
		(apply as Callable).call(_values[id])


static func _index(values: Array, wanted: Variant) -> int:
	for at in values.size():
		if typeof(values[at]) == typeof(wanted) and values[at] == wanted:
			return at
		if (
			(values[at] is int or values[at] is float)
			and (wanted is int or wanted is float)
			and is_equal_approx(float(values[at]), float(wanted))
		):
			return at
	return -1


func _apply_speed(speed: Variant) -> void:
	var speeds := config().message_speeds
	_dialogue.letters_per_second = (
		_dialogue.config().letters_per_second * speeds[clampi(int(speed) - 1, 0, speeds.size() - 1)]
	)


func _apply_run(value: Variant, walkers: WgWalkersService) -> void:
	walkers.auto_run = bool(value)


func _apply_battle_style(value: Variant, battles: WgBattlesService) -> void:
	battles.offers_switch = bool(value)


func _apply_menu_style(scene: Variant, screens: WgScreensService) -> void:
	screens.set_scene(&"menu", str(scene))


func _frame_styles() -> Array:
	var styles := []
	for frame: Dictionary in _dialogue.config().frames:
		styles.append(frame["style"])
	return styles


func _frame_names() -> Array:
	var names := []
	for frame: Dictionary in _dialogue.config().frames:
		names.append(str(frame.get("name", frame["style"])))
	return names


func _apply_frame(style: Variant) -> void:
	_dialogue.style = str(style)


func _apply_volume(volume: Variant) -> void:
	_apply_bus_volume(volume, &"Master")


func _apply_bus_volume(volume: Variant, bus_name: StringName) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(volume) / 100.0, 0.0001)))
	AudioServer.set_bus_mute(bus, float(volume) <= 0.0)


func _apply_language(code: Variant) -> void:
	if not str(code).is_empty():
		_texts.language = str(code)
