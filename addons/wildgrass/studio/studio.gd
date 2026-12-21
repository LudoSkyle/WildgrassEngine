## The Studio layer: recognises a Pokémon Studio project and turns its files
## into the engine's settings and data, through the engine's public API only.
## Nothing of the engine depends on it.
class_name WgStudioService
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _StudioTexts := preload("res://addons/wildgrass/studio/studio_texts.gd")
const _StudioItems := preload("res://addons/wildgrass/studio/studio_items.gd")
const _StudioQuests := preload("res://addons/wildgrass/studio/studio_quests.gd")
const _StudioFollowers := preload("res://addons/wildgrass/studio/studio_followers.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioDive := preload("res://addons/wildgrass/studio/studio_dive.gd")
const _StudioSpecies := preload("res://addons/wildgrass/studio/studio_species.gd")
const _StudioEncounters := preload("res://addons/wildgrass/studio/studio_encounters.gd")
const _StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")
const _StudioRibbons := preload("res://addons/wildgrass/studio/studio_ribbons.gd")
const _StudioTrainers := preload("res://addons/wildgrass/studio/studio_trainers.gd")
const _StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")
const _StudioDaytime := preload("res://addons/wildgrass/studio/studio_daytime.gd")
const _StudioLookSource := preload("res://addons/wildgrass/studio/look/studio_look_source.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")
const _StudioTrainer := preload("res://addons/wildgrass/studio/studio_trainer.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const _StudioBattleConfig := preload("res://addons/wildgrass/studio/studio_battle_config.gd")
const _StudioClock := preload("res://addons/wildgrass/studio/studio_clock.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")
const _StudioLabels := preload("res://addons/wildgrass/studio/studio_labels.gd")
const _StudioTitle := preload("res://addons/wildgrass/studio/studio_title.gd")

## Studio's words for events' scripts (feature 22).
const SCRIPT_CONTEXT := "res://addons/wildgrass/studio/studio_script_context.gd"
## What the game's battle scripts extend (feature 33, step 11).
const BATTLE_SCRIPT := "res://addons/wildgrass/studio/studio_battle_script.gd"
## The project setting turning the layer on: `auto` (when the project has
## `project.studio`), `on`, `off`.
const SETTING := "wildgrass/studio/enabled"
## Studio's player walks at RPG Maker's speed 3 and runs at speed 4 (cells a
## second: 60 × 2^speed / 128); a character's drawings change every
## `floor((18 - 2 × speed) / 1.5) + 1` frames of 60 a second, its walk at
## each speed as the cadence. Jumps stay the engine's; a jump lands in its
## `dust` particle. On the map, its X opens the menu (`_StudioKeys.MENU`,
## with Escape) and its B held runs. While switch 2 is on as a map is built,
## each character shows the reference's shadow (`_StudioEvents.SHADOW_SHEET`'s first of
## 4 × 4 cells, a pixel under its feet).
const MOVEMENT := {
	"walk_pace": 3.75,
	"run_pace": 7.5,
	"landing_particle": "dust",
	"shadow": "res://graphics/characters/" + _StudioEvents.SHADOW_SHEET + ".png",
	"shadow_flag": "switch_2",
	"shadow_grid": {"x": 4, "y": 4},
	"shadow_drop": 1.0,
	"actions": {"menu": "menu", "run": "ui_cancel"},
	"cadence":
	[
		[0.9375, 60.0 / 11.0],
		[1.875, 6.0],
		[3.75, 60.0 / 9.0],
		[7.5, 60.0 / 7.0],
		[15.0, 10.0],
		[30.0, 12.0]
	],
}
## The reference's Pokédex: the list opening on the species seen, the
## menu's entry shown while its switch 100 is on.
const POKEDEX := {"seen_only": true, "condition": "switch_100"}
## Flash (feature 42): the reference's common event 27 sets switch 55; the
## player's light grows while it holds, until the player leaves the map.
const LIGHTS := {"flash_flag": "switch_55"}
## The reference's surfing (feature 36): its common events 9 and 10 start
## and end it, 26 climbs a waterfall, 28 crosses a whirlpool; walking into
## water starts it too while switch 4 is on; rapids turn the player while
## switch 54 is; a hole the player falls through runs 8, which takes it
## 35 cells down map 7, the reference's only holes. A bike is ridden
## where one may fly or dig out (switches 20 and 21, `MAP`); switches 23
## and 17 say the bike ridden, 76 the player held on it.
const RIDE := {
	"surf_event": 9,
	"land_event": 10,
	"water_events": {"waterfall": 26, "whirlpool": 28},
	"surf_on_bump": "switch_4",
	"current_turns": "switch_54",
	"hole_event": 8,
	"hole_warps": {"7": [7, 0, 35]},
	"bike_condition": "switch_20|switch_21",
	"bike_flags": {"bike": "switch_23", "acro_bike": "switch_17"},
	"held_flag": "switch_76",
}
## The reference's warps out of a map (feature 36): switch 20 where one
## flies out (outside), 21 where one digs out (inside); a warp from outside
## inside keeps the way back in variables 23 to 25. Fly (feature 42) runs
## common event 15, variables 26 to 28 holding the map's number, x and y.
const MAP := {
	"fly_flag": "switch_20",
	"dig_flag": "switch_21",
	"way_back_values": ["variable_23", "variable_24", "variable_25"],
	"fly_event": 15,
	"fly_values": ["variable_26", "variable_27", "variable_28"],
}
## The reference's messages write 60 letters a second times their speed, 1
## to 3, the third at first.
const LETTERS_PER_SECOND := 60.0
## The reference's messages: their letters a second; a question's choices at
## the screen's top left while its switch 26 is on.
const DIALOGUE := {"letters_per_second": LETTERS_PER_SECOND, "choices_on_top": "switch_26"}
const MESSAGE_SPEEDS: Array[float] = [1.0, 2.0, 3.0]
const MESSAGE_SPEED := 3
## Studio's options the engine shows otherwise: its one volume as the
## music's, the effects' and the cries' (feature 15); its screen's scale not
## at all, the window resized by hand (feature 10).
const OPTIONS_SHOWN_AS: Dictionary[String, Array] = {
	"volume": ["music_volume", "effects_volume", "cries_volume"], "screen_scale": []
}
## The controls' rows Studio shows first, in the reference's order: its
## buttons A, B, X, Y and the directions (feature 44); the others after.
const CONTROLS_FIRST: Array[String] = [
	"ui_accept",
	"ui_cancel",
	"ui_focus_next",
	"ui_focus_prev",
	"ui_up",
	"ui_down",
	"ui_right",
	"ui_left"
]
## What Studio's paths cost through a cell of these system tags; others 10.
const PATH_COSTS: Dictionary[String, int] = {
	"road": 2, "sand": 4, "swamp_border": 20, "deep_swamp": 30, "mach_bike": 1000, "grass": 20
}

@warning_ignore("shadowed_global_identifier") var log: _Log
## Studio's text files.
var texts: _StudioTexts
## True once installed.
var installed := false

var _paths: _Paths
var _config: _ConfigRegistry
var _hooks: _Hooks
var _texts: _Texts
var _items: _StudioItems
var _quests: _StudioQuests
var _species: _StudioSpecies
var _encounters: _StudioEncounters
var _zones: _StudioZones
var _ribbons: _StudioRibbons
var _trainers: _StudioTrainers
## Studio config file -> its data, read once.
var _files: Dictionary[String, Dictionary] = {}
var _translations: Array[Translation] = []
## Studio's lines saying the engine's labels.
var _labels := _StudioLabels.new()
## True once the layer named Studio's script context in the settings.
var _named_context := false
## The keys `install` added to Godot's input map, for `uninstall`.
var _keys_done := {}
## The story whose gender switch the trainer holds, while installed.
var _gender_story: WeakRef
## The player's picture in battle, the `battle_player_picture` hook's.
var _battle_player: _StudioBattlePlayer
var _followers: _StudioFollowers
var _clock: _StudioClock


func _init(
	paths: _Paths, logger: _Log, config_registry: _ConfigRegistry, hook_registry: _Hooks
) -> void:
	_paths = paths
	log = logger
	_config = config_registry
	_hooks = hook_registry
	texts = _StudioTexts.new(paths, logger, config_registry)
	_items = _StudioItems.new(paths, logger)
	_quests = _StudioQuests.new(paths, logger)
	_species = _StudioSpecies.new(paths, logger)
	_encounters = _StudioEncounters.new(paths, logger)
	_zones = _StudioZones.new(paths, logger)
	_ribbons = _StudioRibbons.new(paths, texts.says)
	_trainers = _StudioTrainers.new(paths, logger)


## True when the project is a Studio project, as the setting says.
func is_project() -> bool:
	match str(ProjectSettings.get_setting(SETTING, "auto")):
		"on":
			return true
		"off":
			return false
	return FileAccess.file_exists(_paths.resolve(&"studio", "project.studio"))


## The `path_cost` filter hook: what Studio's paths cost through a cell, by
## its system tag (its tile data `system_tag`), as the reference weighs
## them; others the engine's.
func path_cost(cost: int, cell: Vector2i, walker: WgWalker) -> int:
	if walker == null or walker.walkers == null:
		return cost
	var tag: Variant = walker.walkers.tiles.data(cell, &"system_tag")
	return PATH_COSTS.get(str(tag), cost) if tag != null else cost


## Plugs the project into the engine's `services`: its configs as sources,
## its texts, items, pockets, quests, species, types, moves, abilities,
## natures, ribbons, Pokédexes, wild groups, zones, words for events' scripts;
## its gender's, clock's and followers' switches are the engine's. Done once.
func install(services: WgServices) -> void:
	if installed:
		return
	installed = true
	var engine_texts := services.texts
	_texts = engine_texts
	name_script_context()
	_config.add_source(&"display", _display)
	_config.add_source(&"language", _language)
	_config.add_source(&"save", _save)
	_config.add_source(&"options", _options)
	_config.add_source(&"controls", controls_config)
	_config.add_source(&"dialogue", func() -> Dictionary: return DIALOGUE.duplicate())
	_config.add_source(&"bag", _bag)
	_config.add_source(&"boxes", _boxes)
	_config.add_source(&"title", _StudioTitle.title_config.bind(config_file, _paths))
	_config.add_source(&"credits", _StudioTitle.credits_config.bind(config_file, _paths))
	_config.add_source(&"pokemon", _pokemon)
	_config.add_source(&"party", _party)
	_config.add_source(&"summary", _summary)
	_config.add_source(&"look", _look)
	_config.add_source(&"quest_banner", _quest_banner)
	_config.add_source(&"pokedex", _pokedex)
	_config.add_source(&"trainer", _trainer_config)
	_config.add_source(&"audio", _audio)
	_config.add_source(&"berries", _berries)
	_config.add_source(&"daytime", _daytime)
	_config.add_source(&"battle", _StudioBattleConfig.battle.bind(_paths))
	_config.add_source(
		&"nuzlocke", func() -> Dictionary: return _StudioBattleConfig.NUZLOCKE.duplicate(true)
	)
	_config.add_source(&"movement", func() -> Dictionary: return MOVEMENT.duplicate(true))
	_config.add_source(&"ride", func() -> Dictionary: return RIDE.duplicate(true))
	_StudioTileData.add_configs(_config)
	_config.add_source(&"map", func() -> Dictionary: return MAP.duplicate(true))
	_config.add_source(&"lights", func() -> Dictionary: return LIGHTS.duplicate(true))
	_keys_done = _StudioKeys.add_to_input_map()
	engine_texts.add_placeholder("text", texts.text_reference, texts.text_given)
	texts.language_of = engine_texts.reading_language
	_hooks.add(&"text_tokens", &"wildgrass_studio", texts.tokens)
	_hooks.add(&"path_cost", &"wildgrass_studio", path_cost)
	_battle_player = _StudioBattlePlayer.new(_paths, services.story)
	_hooks.add(&"battle_player_picture", &"wildgrass_studio", _battle_player.picture)
	_followers = _StudioFollowers.new(services)
	_StudioDive.install(services)
	_clock = _StudioClock.new(
		services.daytime, services.story, services.maps, services.events, services.save
	)
	services.pokemon.date = _clock.date
	services.items.add_source(_items.read, _items.ids)
	services.quests.add_source(_quests.read_all)
	services.species.add_source(_species.read_species, _species.species_ids)
	services.types.add_source(_species.read_type, _species.type_ids)
	services.moves.add_source(_species.read_move, _species.move_ids)
	services.abilities.add_source(_species.read_ability, _species.ability_ids)
	services.natures.add_source(_species.read_nature, _species.nature_ids)
	services.pokedex.add_source(_species.read_dex, _species.dex_ids)
	services.encounters.add_source(_encounters.read, _encounters.ids)
	services.zones.add_source(_zones.read, _zones.ids)
	services.zones.add_world_map_source(_zones.read_world_map, _zones.world_map_ids)
	services.ribbons.add_source(_ribbons.read, _ribbons.ids)
	if services.battles != null:
		services.battles.trainers.add_source(_trainers.read_in_place, _trainers.ids)
	_hold_gender(services.story, services.trainer)
	_add_translations()


## Names Studio's words for events' scripts in the settings (feature 22),
## unless the game names its own. Done by `install()`.
func name_script_context() -> void:
	if str(ProjectSettings.get_setting(WgScriptContext.SETTING, "")).is_empty():
		ProjectSettings.set_setting(WgScriptContext.SETTING, SCRIPT_CONTEXT)
		_named_context = true


## Takes back the labels' translations, the script context it named and
## the keys it added: tests, a project switched.
func uninstall() -> void:
	if _named_context:
		ProjectSettings.set_setting(WgScriptContext.SETTING, "")
		_named_context = false
	for translation in _translations:
		TranslationServer.remove_translation(translation)
	_translations.clear()
	_StudioKeys.remove(_keys_done)
	_keys_done = {}
	var story: WgStoryService = _gender_story.get_ref() if _gender_story != null else null
	if story != null:
		story.release_flag(_StudioTrainer.GENDER_SWITCH)
	_gender_story = null
	if _followers != null:
		_followers.release()


## Studio's gender switch read from the trainer and written to it: one
## gender, whether a script sets the switch or the trainer's gender.
func _hold_gender(story: WgStoryService, trainer: WgTrainerService) -> void:
	if story == null or trainer == null:
		return
	var read := func() -> bool: return trainer.girl
	var write := func(on: bool) -> void: trainer.girl = on
	story.hold_flag(_StudioTrainer.GENDER_SWITCH, read, write)
	_gender_story = weakref(story)


## A Studio config file, `Data/configs/<name>.json`; {} if missing.
func config_file(file_name: String) -> Dictionary:
	if not _files.has(file_name):
		var path := _paths.resolve(&"data", "configs/%s.json" % file_name)
		var data: Variant = (
			JSON.parse_string(FileAccess.get_file_as_string(path))
			if FileAccess.file_exists(path)
			else null
		)
		if FileAccess.file_exists(path) and not data is Dictionary:
			log.error(&"studio", "%s: not a JSON object" % path.get_file())
		_files[file_name] = data if data is Dictionary else {}
	return _files[file_name]


## The fields of `file` the engine has a use for, renamed.
func _fields(file_name: String, names: Dictionary) -> Dictionary:
	var data := config_file(file_name)
	var given := {}
	for key: String in names:
		if data.has(key):
			given[names[key]] = data[key]
	return given


func _display() -> Dictionary:
	return _fields(
		"display_config",
		{
			"gameResolution": "resolution",
			"windowScale": "window_scale",
			"isFullscreen": "fullscreen"
		}
	)


func _language() -> Dictionary:
	return _fields(
		"language_config",
		{
			"defaultLanguage": "default",
			"choosableLanguageCode": "choosable",
			"choosableLanguageTexts": "names"
		}
	)


func _save() -> Dictionary:
	if int(config_file("save_config").get("saveKey", 0)) != 0:
		log.warn(
			&"studio",
			(
				"save_config.json: saveKey is for Studio's binary saves; "
				+ "games are written as JSON, not encrypted"
			)
		)
	return _fields(
		"save_config",
		{"maximumSave": "slots", "baseFilename": "file", "isCanSaveOnAnySave": "save_anywhere"}
	)


func _options() -> Dictionary:
	return options_config(config_file("game_options_config"))


## The `options` config as Studio's options (its `game_options_config`):
## its order, each option as the engine shows it (`OPTIONS_SHOWN_AS`), the
## language (the owner's choice: Studio has no such row; shown only when the
## game offers more than one), the menu's style after the message frame (else
## before the language; shown only when the game offers two styles), the
## controls last, and its message speeds.
static func options_config(studio_options: Dictionary) -> Dictionary:
	var given := {"message_speeds": MESSAGE_SPEEDS.duplicate(), "message_speed": MESSAGE_SPEED}
	if studio_options.get("order") is Array:
		var order: Array[String] = []
		for id: Variant in studio_options["order"]:
			if OPTIONS_SHOWN_AS.has(str(id)):
				order.append_array(OPTIONS_SHOWN_AS[str(id)])
			else:
				order.append(str(id))
		if not order.has("language"):
			order.append("language")
		# The menu's style (feature 43): Studio has none; after the message
		# frame, else before the language.
		if not order.has("menu_style"):
			var after := order.find("message_frame")
			order.insert(after + 1 if after >= 0 else order.find("language"), "menu_style")
		# The controls screen's entry last (feature 44): Studio has none.
		if not order.has("controls"):
			order.append("controls")
		given["order"] = order
	return given


## The `controls` config as Studio shows it: the engine's rows, Studio's
## buttons first in the reference's order (`CONTROLS_FIRST`).
static func controls_config() -> Dictionary:
	var ordered: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	var rows := WgControlsConfig.new().rows
	for action in CONTROLS_FIRST:
		for row in rows:
			if str(row["action"]) == action:
				ordered.append(row)
	for row in rows:
		if not str(row["action"]) in CONTROLS_FIRST:
			others.append(row)
	ordered.append_array(others)
	return {"rows": ordered}


func _bag() -> Dictionary:
	var given := _fields("settings_config", {"maxBagItemCount": "max_count"})
	given["pockets"] = _StudioItems.pockets()
	# The reference's bag opens compact until its X turns it.
	given["info"] = "compact"
	given["battle_pockets"] = _StudioItems.BATTLE_POCKETS.duplicate()
	return given


## Studio's boxes (feature 33): its fifteen names, the current box's variable.
func _boxes() -> Dictionary:
	var given := _StudioData.BOXES_CONFIG.duplicate(true)
	var names := []
	for number in _StudioData.BOX_COUNT:
		names.append("{text:%d:%d}" % [_StudioData.BOX_NAMES, number])
	given["names"] = names
	return given


## Studio's folders, and its sound design as named sounds
## (`_StudioSounds.named_sounds`), each played from the project's file by
## its name in the folder, found as Studio finds it (`Choose.wav` is
## `choose.wav`: a game exported tells case apart); one not found as named.
func _audio() -> Dictionary:
	var data := _paths.resolve(&"data", "")
	var sounds := _StudioSounds.named_sounds(
		config_file("sound_design_config"),
		func(_kind: String, design_name: String) -> String:
			var found := _StudioSounds.design_file(data, design_name)
			return found if not found.is_empty() else _paths.resolve(&"studio", design_name)
	)
	var given := {"folders": {"music": "bgm", "ambience": "bgs", "jingles": "me", "effects": "se"}}
	if not sounds.is_empty():
		given["sounds"] = sounds
	return given


## Studio's berry trees' sheets, where the project keeps its characters
## (feature 28).
func _berries() -> Dictionary:
	return {
		"planted_sheet": _paths.resolve(&"graphics", "characters/z_bp.png"),
		"sheets": _paths.resolve(&"graphics", "characters/z_b{number}.png")
	}


func _pokemon() -> Dictionary:
	var given := _fields("settings_config", {"pokemonMaxLevel": "max_level"})
	given.merge(_fields("stats", {"max_stat_ev": "max_ev", "max_total_ev": "max_ev_total"}))
	return given


## Studio's look (feature 27): its fonts, windowskins, interface pictures
## and frames where the project keeps them.
## The quests' banner as the reference draws it (feature 7).
func _quest_banner() -> Dictionary:
	return _StudioQuests.banner_config(_look())


func _look() -> Dictionary:
	return _StudioLookSource.read(
		_paths.resolve(&"data", ""),
		_paths.resolve(&"studio", "Fonts/"),
		_paths.resolve(&"graphics", "windowskins/"),
		_paths.resolve(&"graphics", "interface/")
	)


## The reference's day and night: its switches and variable of the moments,
## its hours and its sets of tones.
func _daytime() -> Dictionary:
	return _StudioDaytime.config()


## The party screen and evolutions as the reference's
## (`_StudioData.party_config()`).
func _party() -> Dictionary:
	return _StudioData.party_config(config_file("settings_config"))


## The summary's contest and ribbons pages and its conditions' limit, as
## the project's settings say (`_StudioData.summary_config()`).
func _summary() -> Dictionary:
	return _StudioData.summary_config(config_file("settings_config"), config_file("conditions"))


## The reference's Pokédex: the regional one if the project has it, and
## `POKEDEX`.
func _pokedex() -> Dictionary:
	var given := POKEDEX.duplicate()
	if _species.has_regional():
		given["dexes"] = ["regional"]
	return given


## The reference's badges: 6 regions of 8.
func _trainer_config() -> Dictionary:
	return {"badges": _StudioTrainer.badge_ids()}


## Gives Godot the labels' translations in Studio's words.
func _add_translations() -> void:
	var columns := (_config.get_config(&"studio") as WgStudioConfig).columns
	for translation: Translation in _labels.translations(texts, columns):
		TranslationServer.add_translation(translation)
		_translations.append(translation)
