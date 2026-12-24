# gdlint: disable=max-public-methods
# The importer's face: one write per kind of data, called in turn.
## A Studio project's data written as a Godot project's own, so that the
## game reads no Studio file: its species, types, moves, abilities, natures
## and items as resources in the engine's folders (`res://pokemon/<id>.tres`,
## `res://moves/<id>.tres`, `res://items/<id>.tres`…), each text a key
## (`move.<id>.name`) whose words in each language go into one translation
## file; the species' pictures copied into the game's `graphics/` as Studio
## places them, their cries into `audio/cries/`, the items' icons into
## `graphics/icons/`; its highest level as the `pokemon` config. Run by
## `import_data.gd`.
extends RefCounted

const _StudioDevices := preload("res://addons/wildgrass/studio/studio_devices.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _StudioSpecies := preload("res://addons/wildgrass/studio/studio_species.gd")
const _StudioItems := preload("res://addons/wildgrass/studio/studio_items.gd")
const _StudioMessages := preload("res://addons/wildgrass/studio/studio_messages.gd")
const _StudioDaytime := preload("res://addons/wildgrass/studio/studio_daytime.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")
const _StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")
const _StudioEncounters := preload("res://addons/wildgrass/studio/studio_encounters.gd")
const _StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")
const _StudioRibbons := preload("res://addons/wildgrass/studio/studio_ribbons.gd")
const _StudioTrainers := preload("res://addons/wildgrass/studio/studio_trainers.gd")
const _StudioBattleConfig := preload("res://addons/wildgrass/studio/studio_battle_config.gd")
const _StudioExtras := preload("res://addons/wildgrass/studio/studio_extras.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
## The party screen as the reference's (feature 25): the Pokémon chosen into
## variable 43, an item to hold chosen among the items, balls, medicine and
## berries; poison on the map knocking out while switch 77 is on.
const PARTY_CONFIG := {
	"chosen_value": "variable_43",
	"hold_pockets": ["items", "balls", "medicine", "berries"],
	"evolution_checks": "res://addons/wildgrass/studio/studio_evolution_checks.gd",
	"stored_flag": "switch_9",
	"poison_faint_flag": "switch_77",
}
## What `write_party_config()` adds to a game's own `party` config, each
## unless it has it: the reference's switches.
const PARTY_SWITCHES: Array[String] = ["stored_flag", "poison_faint_flag"]
## The reference's switches of the weather shown: 56 rain (a storm too, the
## reference's rain), 57 sun, 58 sandstorm, 59 hail and snow, 60 fog.
const WEATHER_FLAGS := {
	"rain": ["switch_56"],
	"storm": ["switch_56"],
	"sunny": ["switch_57"],
	"sandstorm": ["switch_58"],
	"hail": ["switch_59"],
	"snow": ["switch_59"],
	"fog": ["switch_60"],
}
## A sound the design names without a file Godot plays: said only if its
## role is written.
const MISSING_SOUND := "?missing:"
const MISSING_FORMAT := "?format"

## The texts of each kind, by the field that holds them.
const TEXT_FIELDS: Dictionary[StringName, Array] = {
	&"move": [&"name", &"description", &"contest_description"],
	&"ability": [&"name", &"description"],
	&"nature": [&"name"],
	&"type": [&"name"],
	&"species": [&"name", &"genus", &"description"],
	&"item": [&"name", &"plural", &"description"],
	&"zone": [&"name"],
	&"world_map": [&"name"],
	&"quest": [&"name", &"description"],
	&"ribbon": [&"name", &"description", &"title"],
	&"encounters": [],
	&"trainer": [&"name", &"won_text", &"lost_text"],
}
## Where the cries go, in the game's `audio` folder.
const CRIES := "cries/"
## Each kind of sound's folder in the `audio` config.
const SOUND_FOLDERS: Dictionary[String, String] = {
	"effect": "effects", "jingle": "jingles", "music": "music", "ambience": "ambience"
}

## The boxes' names, Studio's fifteen lines (feature 33), and the current
## box's variable, as the reference's; its 16 battle boxes of 6 and the PC's
## keys (feature 37): R2 the next view, L2 the next way of choosing, X the
## marked Pokémon moved, L and R another battle box, Y the details.
const BOX_NAMES := 100016
const BOX_COUNT := 15
const BOXES_CONFIG := {
	"current_value": "variable_4",
	"battle_boxes": 16,
	"battle_size": 6,
	"actions":
	{
		"switch_view": "button_r2",
		"switch_mode": "button_l2",
		"move_marked": "ui_focus_next",
		"previous_battle": "button_l",
		"next_battle": "button_r",
		"details": "ui_focus_prev",
	},
}

## The Studio project's `Data` folder.
var data_folder := ""
## The translation file written.
var texts_file := "res://locale/data.csv"
## How many pictures and cries were copied.
var copied := 0
## What went wrong, to show.
var problems: Array[String] = []
## The game's own zone fields laid over Studio's (`studio_extras.gd`).
var extras: _StudioExtras

var _paths: _StudioPaths
var _reader: _StudioSpecies
var _items: _StudioItems
var _words: _StudioMessages
var _zones: _StudioZones
var _quests: _StudioQuests
var _groups: _StudioEncounters
var _ribbons: _StudioRibbons
var _trainers: _StudioTrainers
var _label := RegEx.create_from_string("^\\{text:([0-9]+):([0-9]+)\\}( \\{text:[0-9]+:[0-9]+\\})*$")
var _part := RegEx.create_from_string("\\{text:([0-9]+):([0-9]+)\\}")


## Paths whose `data`, `graphics` and `audio` folders are the Studio
## project's, the others the game's.
class _StudioPaths:
	extends _Paths
	var data := ""

	func root(kind: StringName) -> String:
		match kind:
			&"data":
				return data
			&"graphics", &"audio":
				return data.get_base_dir().get_base_dir() + "/%s/" % kind
		return super(kind)


func _init(data: String) -> void:
	data_folder = data
	_paths = _StudioPaths.new(false)
	_paths.data = data if data.ends_with("/") else data + "/"
	var logger := _Log.new()
	var found := problems
	logger.logged.connect(
		func(_level: _Log.Level, _channel: StringName, message: String) -> void:
			found.append(message)
	)
	_reader = _StudioSpecies.new(_paths, logger)
	_reader.config = _ConfigRegistry.new(_paths, logger)
	_reader.config.register(&"rules", WgRulesConfig, "rules")
	_items = _StudioItems.new(_paths, logger)
	_words = _StudioMessages.new(data)
	_zones = _StudioZones.new(_paths, logger)
	_quests = _StudioQuests.new(_paths, logger)
	_groups = _StudioEncounters.new(_paths, logger)
	_ribbons = _StudioRibbons.new(_paths)
	_trainers = _StudioTrainers.new(_paths, logger)
	extras = _StudioExtras.new()


## Writes every species, its pictures and cries copied; returns how many.
func write_species() -> int:
	var written := _write(&"pokemon", &"species", _reader.species_ids(), _species_with_files)
	var unread: Array[String] = []
	if not _SpeciesData.write_index(_paths.root(&"pokemon"), unread):
		problems.append("%sindex.json: cannot be written" % _paths.root(&"pokemon"))
	for path in unread:
		problems.append("%s: cannot be read, not in the index" % path)
	return written


## Writes every type; returns how many.
func write_types() -> int:
	return _write(&"types", &"type", _reader.type_ids(), _reader.read_type)


## Writes every move; returns how many.
func write_moves() -> int:
	return _write(&"moves", &"move", _reader.move_ids(), _reader.read_move)


## Writes every ability; returns how many.
func write_abilities() -> int:
	return _write(&"abilities", &"ability", _reader.ability_ids(), _reader.read_ability)


## Writes every nature; returns how many.
func write_natures() -> int:
	return _write(&"natures", &"nature", _reader.nature_ids(), _reader.read_nature)


## Writes every item, its icon copied; returns how many.
func write_items() -> int:
	return _write(&"items", &"item", _items.ids(), _item_with_icon)


## Writes every wild group as an encounter table (feature 31); returns how
## many.
func write_encounters() -> int:
	return _write(&"encounters", &"encounters", _groups.ids(), _groups.read)


## Writes every trainer (feature 33): its texts keyed (its class's once,
## `trainer_class.<class>.name`), its pictures copied into the game's
## `graphics/` and its musics into its music folder. Returns how many.
## Its pictures are named by their game's path: Godot reads them once it
## imported them.
func write_trainers() -> int:
	return _write(&"trainers", &"trainer", _trainers.ids(), _trainer_with_files)


## Writes every zone (feature 30), its name keyed, the game's own fields
## laid over it (`extras`, feature 42); returns how many.
func write_zones() -> int:
	var ids := _zones.ids()
	for id in extras.zone_ids():
		if id not in ids:
			problems.append("extras: no zone %s in the project; left out" % id)
	var written := _write(&"zones", &"zone", ids, _zone_with_extras)
	problems.append_array(extras.take_problems())
	return written


## Writes every world map (feature 38), its region's name keyed, its
## picture copied; returns how many.
func write_world_maps() -> int:
	return _write(&"world_maps", &"world_map", _zones.world_map_ids(), _world_map_with_picture)


## Writes every quest of the project (feature 7), its name and description
## keyed; returns how many.
func write_quests() -> int:
	return _write(&"quests", &"quest", _quests.ids(), _quests.read)


## Writes every ribbon of the reference (feature 26), its texts keyed (an
## empty title: none), its picture copied; returns how many.
func write_ribbons() -> int:
	return _write(&"ribbons", &"ribbon", _ribbons.ids(), _ribbon_with_picture)


## Writes the words of every text written so far into `texts_file`, a column
## per language. Returns its path, or "".
func write_translations() -> String:
	return texts_file if _words.write_translations(texts_file) else ""


## Writes the `pokemon` config with Studio's highest level and effort
## limits (`stats.json`), unless the game has one. Returns its path, or "".
func write_config() -> String:
	var path := _paths.resolve(&"config", "pokemon.json")
	var data := _studio_config("settings_config")
	if FileAccess.file_exists(path) or not data.has("pokemonMaxLevel"):
		return ""
	var given := {"max_level": int(data["pokemonMaxLevel"])}
	var stats := _studio_config("stats")
	var names := {"max_stat_ev": "max_ev", "max_total_ev": "max_ev_total"}
	for key: String in names:
		if stats.has(key):
			given[names[key]] = int(stats[key])
	return _write_config(path, given)


## Writes the `bag` config as Studio's bag, unless the game has one: its
## pockets in Studio's order (the engine's words), its limit, its info
## compact, its battle pockets; a game with its own gets the battle pockets
## if it lacks them (feature 33). Returns its path, or "".
func write_bag_config() -> String:
	var path := _paths.resolve(&"config", "bag.json")
	if FileAccess.file_exists(path):
		return _write_or_add(path, {"battle_pockets": _StudioItems.BATTLE_POCKETS.duplicate()})
	var pockets := []
	for pocket: Dictionary in _StudioItems.POCKETS:
		var kept := pocket.duplicate()
		kept.erase("socket")
		kept["name"] = "wg.pocket.%s" % pocket["id"]
		pockets.append(kept)
	var given := {
		"pockets": pockets,
		"info": "compact",
		"battle_pockets": _StudioItems.BATTLE_POCKETS.duplicate()
	}
	var settings := _studio_config("settings_config")
	if settings.has("maxBagItemCount"):
		given["max_count"] = int(settings["maxBagItemCount"])
	return _write_config(path, given)


## Writes the `audio` config as Studio's sound design: each sound's file
## found as Studio finds it (`Choose.wav` is `choose.wav`) and copied into
## the game's folder of its kind; one with no file, or none Godot plays,
## left out and said. A game with its own gets only the roles it lacks
## (feature 33's ball sounds) that have a file, nothing said, its own kept,
## a file it has already kept as it is, and its files an earlier import
## left in MS ADPCM written again decoded. Each file is named by its bytes'
## format (`game_file`: an MP3 named `.ogg` is written `.mp3`); a role an
## earlier import named as Studio's file is named so again. Returns its
## path, or "".
func write_audio_config() -> String:
	var path := _paths.resolve(&"config", "audio.json")
	var game := _Paths.new(false)
	var folders := WgAudioConfig.new().folders
	var sources: Dictionary[String, String] = {}
	var found := _StudioSounds.named_sounds(
		_studio_config("sound_design_config"),
		func(_kind: String, design_name: String) -> String:
			var source := _StudioSounds.design_file(data_folder, design_name)
			if source.is_empty() or not _StudioSounds.is_played(source):
				# Said only if the role is written.
				return MISSING_SOUND + design_name + ("" if source.is_empty() else MISSING_FORMAT)
			sources[_StudioSounds.game_file(source)] = source
			return _StudioSounds.game_file(source)
	)
	var given := {}
	var sounds := found
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			problems.append("%s: not a JSON object, the sound design not written" % path)
			return ""
		given = parsed
		var own: Dictionary = given.get("sounds", {}) if given.get("sounds") is Dictionary else {}
		sounds = {}
		for role: String in found:
			if not own.has(role):
				sounds[role] = found[role]
				continue
			# Its own kept, but named as its file's bytes where an earlier
			# import named it as Studio's file (an MP3 named `.ogg`).
			var name := str(found[role]["name"])
			var mine: Dictionary = own[role] if own[role] is Dictionary else {}
			if (
				sources.has(name)
				and str(mine.get("name", "")) == sources[name].get_file()
				and name != sources[name].get_file()
			):
				# Its own config named again, its file written below.
				mine["name"] = name
				sounds[role] = mine
				continue
			# A copy left as Godot cannot read it written again.
			var target := game.resolve(
				&"audio", folders[SOUND_FOLDERS[str(found[role]["kind"])]] + "/" + name
			)
			if (
				sources.has(name)
				and FileAccess.file_exists(target)
				and _StudioSounds.is_decoded(sources[name])
			):
				_copy(sources[name], target)
	var written := {}
	for role: String in sounds:
		var sound: Dictionary = sounds[role]
		var name := str(sound["name"])
		if name.begins_with(MISSING_SOUND):
			var missing := name.trim_prefix(MISSING_SOUND)
			# A game's own config: said the first time only, as before.
			if not given.is_empty():
				continue
			problems.append(
				(
					"sound %s: %s, left out"
					% [
						missing.trim_suffix(MISSING_FORMAT),
						"Godot does not play it" if missing.ends_with(MISSING_FORMAT) else "no file"
					]
				)
			)
			continue
		var target := game.resolve(
			&"audio", folders[SOUND_FOLDERS[str(sound["kind"])]] + "/" + name
		)
		if not given.is_empty() and FileAccess.file_exists(target) or _copy(sources[name], target):
			written[role] = sound
	if written.is_empty():
		return ""
	var all: Dictionary = given.get("sounds", {}) if given.get("sounds") is Dictionary else {}
	all.merge(written)
	given["sounds"] = all
	return _write_config(path, given)


## The `boxes` config as Studio's: its fifteen names (Studio's lines; keyed
## here, their words written with the translations) and the current box's
## variable. Written before `write_translations()`. A game with its own
## gets only what it lacks. Returns its path, or "".
func write_boxes_config() -> String:
	var names := []
	for number in BOX_COUNT:
		names.append(_keyed("{text:%d:%d}" % [BOX_NAMES, number], "box.%d.name" % (number + 1)))
	var given := BOXES_CONFIG.duplicate(true)
	given["names"] = names
	return _write_or_add(_paths.resolve(&"config", "boxes.json"), given)


## Studio's doll pictures (Substitute, `_StudioBattleConfig.SUBSTITUTE`)
## copied into the game's graphics and named in its battle config
## (`battle.json`), a field the game set kept; one Studio has not is left
## out. Returns its path, or "" if nothing was written.
func write_battle_pictures() -> String:
	return _write_pictures(_StudioBattleConfig.SUBSTITUTE, "battle.json")


## The Bait's and the Mud's pictures (`_StudioBattleConfig.SAFARI`), the
## same, named in the game's Safari config (`safari.json`).
func write_safari_pictures() -> String:
	return _write_pictures(_StudioBattleConfig.SAFARI, "safari.json")


func _write_pictures(pictures: Dictionary, file_name: String) -> String:
	var given := {}
	for field: String in pictures:
		var picture := str(pictures[field])
		var copied_to := _into_graphics(_paths.resolve(&"graphics", picture))
		if not copied_to.is_empty():
			given[field] = copied_to
	if given.is_empty():
		return ""
	return _write_or_add(_paths.resolve(&"config", file_name), given)


## A Studio config file, `Data/configs/<name>.json`; {} if missing or broken.
func _studio_config(file_name: String) -> Dictionary:
	var source := _paths.resolve(&"data", "configs/%s.json" % file_name)
	var data: Variant = (
		JSON.parse_string(FileAccess.get_file_as_string(source))
		if FileAccess.file_exists(source)
		else null
	)
	return data if data is Dictionary else {}


## `given` written into the config file at `path`; a file there keeps its
## own fields and gets only those it lacks. Returns its path, or "" if
## nothing was written.
func _write_or_add(path: String, given: Dictionary) -> String:
	if not FileAccess.file_exists(path):
		return _write_config(path, given)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		problems.append("%s: not a JSON object, left as it is" % path)
		return ""
	# JSON reads every number as a float: a whole one written back as it was.
	var data: Dictionary = _whole_numbers(parsed)
	var added := false
	for key: String in given:
		if not data.has(key):
			data[key] = given[key]
			added = true
	return _write_config(path, data) if added else ""


## `value` with its whole floats as ints, in its arrays and dictionaries too.
static func _whole_numbers(value: Variant) -> Variant:
	if value is float and is_equal_approx(value, roundf(value)) and absf(value) < 1e15:
		return int(value)
	if value is Array:
		return (value as Array).map(_whole_numbers)
	if value is Dictionary:
		var whole := {}
		for key: Variant in value:
			whole[key] = _whole_numbers((value as Dictionary)[key])
		return whole
	return value


func _write_config(path: String, given: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return ""
	file.store_string(JSON.stringify(given, "\t") + "\n")
	return path


## Writes the `party` config as the reference's party screen, unless the game
## has one. Returns its path, or "".
func write_party_config() -> String:
	var path := _paths.resolve(&"config", "party.json")
	if FileAccess.file_exists(path):
		var switches := {}
		for key: String in PARTY_SWITCHES:
			switches[key] = PARTY_CONFIG[key]
		return _write_or_add(path, switches)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		problems.append("%s: cannot be written" % path)
		return ""
	file.store_string(JSON.stringify(party_config(_studio_config("settings_config")), "\t") + "\n")
	return path


## Writes the `daytime` config as the reference's day and night
## (`_StudioDaytime.config()`), unless the game has one. Returns its path,
## or "".
func write_daytime_config() -> String:
	var path := _paths.resolve(&"config", "daytime.json")
	if FileAccess.file_exists(path):
		return ""
	return _write_config(path, _StudioDaytime.config())


## Writes Studio's vsync, its mouse turned off and its pointer picture,
## copied into the game's graphics, into the `display` config, a game's own
## fields kept: an imported game runs without the layer. Returns its path,
## or "" if nothing was written.
func write_display_config() -> String:
	var picture_of := func(skin: String) -> String:
		return _into_graphics(_paths.resolve(&"graphics", _StudioDevices.POINTERS + skin + ".png"))
	return _write_or_add(
		_paths.resolve(&"config", "display.json"),
		_StudioDevices.devices(_studio_config, picture_of)
	)


## Writes the `weather` config (`weather_config()`); a game with its own
## gets those it lacks. Returns its path, or "".
func write_weather_config() -> String:
	return _write_or_add(_paths.resolve(&"config", "weather.json"), weather_config())


## Writes the `summary` config's contest and ribbons pages and its
## conditions' limit as the project's settings say; a game with its own gets
## those it lacks. Returns its path, or "".
func write_summary_config() -> String:
	return _write_or_add(
		_paths.resolve(&"config", "summary.json"),
		summary_config(_studio_config("settings_config"), _studio_config("conditions"))
	)


## The `weather` config as the reference's: its weather drawn on every map,
## not only outside, a zone's own coming over 40 sixtieths of a second, and
## its switches 56 to 60 on while their weather shows (`WEATHER_FLAGS`).
static func weather_config() -> Dictionary:
	return {
		"outside_only": false,
		"zone_fade_seconds": 40.0 / 60.0,
		"weather_flags": WEATHER_FLAGS.duplicate(true),
	}


## The `summary` config by Studio's `settings` (its contest and ribbons
## pages) and `conditions` (the conditions' limit, 255 without it).
static func summary_config(settings: Dictionary, conditions: Dictionary) -> Dictionary:
	return {
		"contest_page": bool(settings.get("showContestSummaryPage", false)),
		"ribbons_page": bool(settings.get("showRibbonsSummaryPage", false)),
		"max_condition": int(conditions.get("max_condition_value", 255)),
	}


## The `party` config as the reference's party screen and evolutions, by
## Studio's `settings` (its form 0's evolutions).
static func party_config(settings: Dictionary) -> Dictionary:
	var given := PARTY_CONFIG.duplicate(true)
	if bool(settings.get("isAlwaysUseForm0ForEvolution", false)):
		given["evolutions_of"] = "zero"
	elif not bool(settings.get("isUseForm0WhenNoEvolutionData", true)):
		given["evolutions_of"] = "own"
	return given


## Zone `id` as Studio's, the extras laid over it.
func _zone_with_extras(id: StringName) -> WgZone:
	var zone := _zones.read(id)
	if zone != null:
		extras.apply_to_zone(zone)
	return zone


func _write(kind: StringName, what: StringName, ids: Array[StringName], read: Callable) -> int:
	var folder := _paths.root(kind)
	DirAccess.make_dir_recursive_absolute(folder)
	var written := 0
	for id in ids:
		var resource: Resource = read.call(id)
		if resource == null:
			continue
		for field: StringName in TEXT_FIELDS[what]:
			resource.set(field, _keyed(str(resource.get(field)), "%s.%s.%s" % [what, id, field]))
		# A berry's short name (feature 28), keyed as the others.
		var found: Variant = (
			(resource as WgItem).data.get("berry")
			if what == &"item" and resource is WgItem
			else null
		)
		var berry: Dictionary = found if found is Dictionary else {}
		if berry.has("tag"):
			berry["tag"] = _keyed(str(berry["tag"]), "item.%s.berry_tag" % id)
		var path := folder + "%s.tres" % id
		if _StudioSave.save(resource, path) != OK:
			problems.append("%s: cannot be written" % path)
			continue
		written += 1
	return written


## The species of `id`, its forms' texts as keys, their pictures and cry
## copied into the game; a file Studio names but has not is left out.
func _species_with_files(id: StringName) -> WgSpecies:
	var species := _reader.read_species(id)
	if species == null:
		return null
	var graphics := _paths.root(&"graphics")
	var audio := _paths.root(&"audio")
	var game := _Paths.new(false)
	for form in species.forms:
		var prefix := "species.%s.form_%d." % [id, form.form]
		form.name = _keyed(form.name, prefix + "name")
		form.description = _keyed(form.description, prefix + "description")
		for key: StringName in form.pictures.keys():
			var source := str(form.pictures[key])
			var target := (
				game.resolve(&"audio", CRIES + _StudioSounds.game_file(source))
				if key == &"cry"
				else game.resolve(&"graphics", source.trim_prefix(graphics))
			)
			if (
				key != &"cry" and not source.begins_with(graphics)
				or key == &"cry" and not source.begins_with(audio)
				or not _copy(source, target)
			):
				form.pictures.erase(key)
			else:
				form.pictures[key] = target
	return species


## The trainer of `id`, its class keyed, its Studio files copied into the
## game; a file that cannot be copied is left out.
func _trainer_with_files(id: StringName) -> WgTrainer:
	var trainer := _trainers.read(id)
	if trainer == null:
		return null
	trainer.title = _keyed(
		trainer.title, "trainer_class.%s.name" % trainer.get_meta(_StudioTrainers.CLASS, "")
	)
	trainer.remove_meta(_StudioTrainers.CLASS)
	var files: Dictionary = trainer.get_meta(_StudioTrainers.FILES, {})
	trainer.remove_meta(_StudioTrainers.FILES)
	var game := _Paths.new(false)
	var music_folder := WgAudioConfig.new().folders["music"]
	for field: StringName in files:
		var source := str(files[field])
		if field in _StudioTrainers.MUSICS.values():
			var target := game.resolve(
				&"audio", music_folder + "/" + _StudioSounds.game_file(source)
			)
			if _copy(source, target):
				trainer.set(field, StringName(target.get_file()))
			continue
		var picture := _into_graphics(source)
		if not picture.is_empty():
			trainer.set(field, _picture_at(picture))
	return trainer


## The picture at the game's `path`: the one Godot imported, else one named
## by that path alone, which a resource written now refers to and Godot
## reads once it imported it.
static func _picture_at(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var named := CompressedTexture2D.new()
	named.take_over_path(path)
	return named


## The item of `id`, its icon copied into the game's `graphics/icons/`
## and a ball's sheet into its `graphics/ball/`; a picture Studio names
## but has not is left out.
func _item_with_icon(id: StringName) -> WgItem:
	var item := _items.read(id)
	if item == null:
		return null
	item.icon_path = _into_graphics(item.icon_path)
	item.on_missing_icon = Callable()
	if item.data.has("ball_sheet"):
		item.data["ball_sheet"] = _into_graphics(str(item.data["ball_sheet"]))
	return item


## The game's path of Studio's picture `source`, copied there; empty if
## Studio has none.
func _into_graphics(source: String) -> String:
	var relative := source.trim_prefix(_paths.root(&"graphics"))
	var target := _Paths.new(false).resolve(&"graphics", relative)
	return target if _copy(source, target) else ""


## The ribbon of `id`, its picture copied into the game's
## `graphics/interface/ribbons/`; a picture Studio has not is left out.
func _ribbon_with_picture(id: StringName) -> WgRibbon:
	var ribbon := _ribbons.read(id)
	if ribbon == null:
		return null
	ribbon.picture_path = _into_graphics(ribbon.picture_path)
	return ribbon


## The world map of `id`, its picture copied into the game's
## `graphics/interface/`; a picture Studio has not is left out.
func _world_map_with_picture(id: StringName) -> WgWorldMap:
	var world_map := _zones.read_world_map(id)
	if world_map == null:
		return null
	world_map.image_path = _into_graphics(world_map.image_path)
	return world_map


## Copies `source` to `target`, unless it is there already the same; false
## if `source` is not there. A sound named by its bytes' format: its copy
## under its own name removed (`drop_stale_copy`).
func _copy(source: String, target: String) -> bool:
	if not FileAccess.file_exists(source):
		return false
	_StudioSounds.drop_stale_copy(source, target)
	if _StudioSounds.is_decoded(source):
		var done := _StudioSounds.write(source, target)
		if done == OK:
			copied += 1
		elif done != ERR_ALREADY_EXISTS:
			problems.append("%s: cannot be written" % target)
		return done == OK or done == ERR_ALREADY_EXISTS
	if FileAccess.file_exists(target) and FileAccess.get_md5(target) == FileAccess.get_md5(source):
		return true
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if DirAccess.copy_absolute(source, target) != OK:
		problems.append("%s: cannot be written" % target)
		return false
	copied += 1
	return true


## `label`, a line of Studio's files, as `key`, its words kept for each
## language; empty if the line says nothing in any.
func _keyed(label: String, key: String) -> String:
	if _label.search(label) == null:
		return label
	# Studio's lines one after another ("TM01" then its move's name).
	var words := {}
	for code in _words.languages():
		var parts: Array[String] = []
		for found in _part.search_all(label):
			var said := _words.line(
				found.get_string(1).to_int(), found.get_string(2).to_int(), code
			)
			if not said.is_empty():
				parts.append(said)
		if not parts.is_empty():
			words[code] = " ".join(parts)
	if words.is_empty():
		return ""
	_words.translations[key] = words
	return key
