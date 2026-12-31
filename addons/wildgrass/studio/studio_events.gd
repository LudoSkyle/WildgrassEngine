## A Studio map's events (feature 10 quater): read from its RPG Maker map
## file and written as the engine's events (feature 21), one to one: every
## page, its condition, look and trigger, and every command, as the class
## the engine has for it, or kept raw until it has one.
extends "res://addons/wildgrass/studio/studio_event_scripts.gd"

const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _Routes := preload("res://addons/wildgrass/studio/studio_event_routes.gd")
const _Commands := preload("res://addons/wildgrass/studio/studio_event_commands.gd")
const _Conditions := preload("res://addons/wildgrass/studio/studio_event_conditions.gd")
const _StudioAnimations := preload("res://addons/wildgrass/studio/studio_animations.gd")

## RPG Maker's commands, by code, as the report names them.
const COMMANDS: Dictionary[int, String] = {
	101: "Show Text",
	102: "Show Choices",
	103: "Input Number",
	104: "Change Text Options",
	105: "Button Input",
	106: "Wait",
	111: "Conditional Branch",
	112: "Loop",
	113: "Break Loop",
	115: "Exit Event Processing",
	116: "Erase Event",
	117: "Call Common Event",
	118: "Label",
	119: "Jump to Label",
	121: "Control Switches",
	122: "Control Variables",
	123: "Control Self Switch",
	124: "Control Timer",
	125: "Change Gold",
	126: "Change Items",
	127: "Change Weapons",
	128: "Change Armor",
	129: "Change Party Member",
	131: "Change Windowskin",
	132: "Change Battle BGM",
	133: "Change Battle End ME",
	134: "Change Save Access",
	135: "Change Menu Access",
	136: "Change Encounter",
	201: "Transfer Player",
	202: "Set Event Location",
	203: "Scroll Map",
	204: "Change Map Settings",
	205: "Change Fog Color Tone",
	206: "Change Fog Opacity",
	207: "Show Animation",
	208: "Change Transparent Flag",
	209: "Set Move Route",
	210: "Wait for Move's Completion",
	221: "Prepare for Transition",
	222: "Execute Transition",
	223: "Change Screen Color Tone",
	224: "Screen Flash",
	225: "Screen Shake",
	231: "Show Picture",
	232: "Move Picture",
	233: "Rotate Picture",
	234: "Change Picture Color Tone",
	235: "Erase Picture",
	236: "Set Weather Effects",
	241: "Play BGM",
	242: "Fade Out BGM",
	245: "Play BGS",
	246: "Fade Out BGS",
	247: "Memorize BGM/BGS",
	248: "Restore BGM/BGS",
	249: "Play ME",
	250: "Play SE",
	251: "Stop SE",
	301: "Battle Processing",
	302: "Shop Processing",
	303: "Name Input Processing",
	311: "Change HP",
	312: "Change SP",
	313: "Change State",
	314: "Recover All",
	315: "Change EXP",
	316: "Change Level",
	317: "Change Parameters",
	318: "Change Skills",
	319: "Change Equipment",
	320: "Change Actor Name",
	321: "Change Actor Class",
	322: "Change Actor Graphic",
	340: "Abort Battle",
	351: "Call Menu Screen",
	352: "Call Save Screen",
	# Kept raw on purpose: the engine has no game over screen.
	353: "Game Over",
	354: "Return to Title Screen",
	355: "Script",
}
## Commands doing nothing in Studio's games: RPG Maker's weapons, armors and
## battlers, which they have not.
const DO_NOTHING: Array[int] = [127, 128, 311, 312, 313, 314, 315, 316, 317, 318, 319, 321, 340]
## The lines that go on a command before them: text, choices' and branches'
## ends, comments, move routes, scripts.
const CONTINUATIONS: Array[int] = [401, 402, 403, 408, 509, 655]
## Change Map Settings (204): the pictures of its kinds, by number.
const MAP_SETTINGS: Dictionary[int, String] = {0: "panoramas", 1: "fogs", 2: "battlebacks"}
## A battle's branches, If Win, If Escape, If Lose: the results each runs
## its block for (step 10). A Pokémon roared away counts as fled.
const BATTLE_BRANCHES: Dictionary[int, Array] = {
	601: [&"won"], 602: [&"fled", &"blown_away"], 603: [&"lost"]
}
## The sound commands: the engine's kind, its folder, Studio's folder.
const EVENT_SOUNDS: Dictionary[int, Array] = {
	241: [WgEventSound.Kind.MUSIC, "music", "bgm"],
	245: [WgEventSound.Kind.AMBIENCE, "ambience", "bgs"],
	249: [WgEventSound.Kind.JINGLE, "jingles", "me"],
	250: [WgEventSound.Kind.EFFECT, "effects", "se"],
}
## A player's look's sheets by the end of Studio's names, and the states
## each one is: its walk, its run, its Pokémon centre pose, surfing, a bike
## moving and standing, the Acro Bike rearing up and on its back wheel
## (feature 36), on a swamp's border walking and running, sinking into the
## deep swamp, climbing a rocky wall up and down (the states the Studio
## words `enter_in_climbing_up_state()` and `…_down_state()` hold), fishing
## on foot and surfing (`enter_in_fishing_state()`), watering berries
## (`enter_in_watering_berries_state()`).
const LOOK_SHEETS: Dictionary[String, Array] = {
	"walk": ["walk"],
	"run": ["run"],
	"pokecenter": ["pokecenter"],
	"surf": ["surf"],
	"cycle_roll": ["bike", "acro_bike"],
	"cycle_stop": ["bike_stop", "acro_bike_stop"],
	"cycle_roll_to_wheel": ["wheelie_start"],
	"cycle_wheel": ["wheelie"],
	"swamp": ["swamp"],
	"swamp_run": ["swamp_run"],
	"deep_swamp_sinking": ["sinking"],
	"rockclimb_up": ["climb_up"],
	"rockclimb_down": ["climb_down"],
	"fish": ["fish"],
	"surf_fish": ["surf_fish"],
	"misc2": ["watering"],
}
## RPG Maker's weathers by number.
## The reference's troops of a wild battle (Battle Processing).
const WILD_TROOPS: Array[int] = [1, 30]
## The variables a trainer battle of another troop reads its trainers from
## (the trainer, a second one, one beside the player, a third), and the id
## a number names (`trainer_<number>`, step 10). The reference's second ally
## (38) waits for a second ally beside the player.
const TRAINER_VARIABLE := 8
const WITH_VARIABLE := 35
const ALLY_VARIABLE := 36
const THIRD_VARIABLE := 37
const SECOND_ALLY_VARIABLE := 38
## Every one of them, back to 0 once a trainer battle word's battle ended.
const TRAINER_VARIABLES: Array[int] = [8, 35, 36, 37, 38]
const TRAINER_ID := "trainer_%d"
const WEATHERS: Array[StringName] = [&"none", &"rain", &"storm", &"snow"]
## RPG Maker's directions.
const DIRECTIONS: Dictionary[int, Vector2i] = {
	2: Vector2i.DOWN, 4: Vector2i.LEFT, 6: Vector2i.RIGHT, 8: Vector2i.UP
}
## RPG Maker's buttons, as Godot's input actions.
const BUTTONS: Dictionary[int, StringName] = {
	2: &"ui_down",
	4: &"ui_left",
	6: &"ui_right",
	8: &"ui_up",
	11: &"ui_accept",
	12: &"ui_cancel",
	13: &"ui_accept"
}
## Event name tags.
const INVISIBLE := "invisible_"
## The name of an invisible event, as the reference's tag.
const INVISIBLE_NAME := "OBJ_INVISIBLE"
## An event that swims (`swims`): on water only, as the reference's
## surfing events.
const SURFING := "surf_"
## An event that never slides (`slides` off): not on ice, rapids or slopes.
const NO_SLIDE := "[noslide=on]"
## An event that pushes no particle of the ground as it moves, nor dust; one
## shown by no sprite neither.
const PARTICLE_OFF := "[particle=off]"
const SPRITE_OFF := "[sprite=off]"
## An event that shows its reflection; one without has none.
const REFLECTION_ON := "[reflection=on]"
## An event that follows event ID of its map, a step behind it.
const FOLLOW := "\\[follow=([0-9]+)\\]"
## Every page shows the first page's sheet, whatever its own: a trainer's
## pages after "spotted" name none and still show the trainer.
const SAME_SHEET := "$"
## An event named starting so casts no shadow (`casts_shadow` off); one
## named starting with `SUP` neither, drawn over whoever stands on its row
## (`SUP_UNITS` further down), as the reference.
const NO_SHADOW := "§"
const SUP := "¤"
const SUP_UNITS := 2.0
## The sheet of the reference's characters' shadow, among the characters'.
const SHADOW_SHEET := "0 ombre translucide"
## The sheet shown as a mystery gift's code is typed.
const GIFT_SHEET := "gift_char"
## An event drawn moved from its cell, in Studio's screen units (32 a
## cell), its cell unchanged: `[offset_x=N]`, `[offset_y=N]` in its name.
const OFFSET_UNITS := 32.0

## Studio's scripts setting the player's look: `set_appearance_set('base')`.
static var _appearance_set := RegEx.create_from_string(
	"set_appearance_set\\(\\s*['\"]([^'\"]+)['\"]"
)
## Studio's scripts naming a music: a battle word's `bgm:` or `eye_bgm:`, a
## battle's `battle_bgm = …`.
static var _script_music := RegEx.create_from_string(
	"(?:\\b(?:eye_)?bgm:|\\bbattle_bgm\\s*=)\\s*['\"]([^'\"]+)['\"]"
)
## Studio's scripts naming the battles' background: `battleback_name = …`.
static var _script_battleback := RegEx.create_from_string(
	"\\bbattleback_name\\s*=\\s*['\"]([^'\"]+)['\"]"
)
## An event name's offsets (`OFFSET_UNITS`).
static var _offset_x := RegEx.create_from_string("\\[offset_x=([0-9\\-]+)\\]")
static var _offset_y := RegEx.create_from_string("\\[offset_y=([0-9\\-]+)\\]")
## An event name's alias, naming it for the scripts
## (`get_character(:name)`): `[alias=name]`.
static var _alias := RegEx.create_from_string("\\[alias=([a-z\\-0-9_]+)\\]")
## An event name's height, the reference's `[z=N]`: under 1, drawn below
## the walkers (`WgWalker.below`); from 2 up, its own height
## (`WgWalker.height`, MVE-140); 1, the ground's, as without it.
static var _height := RegEx.create_from_string("\\[z=([0-9\\-]+)\\]")

## Gives the texture of a character sheet, by its Godot path. Default: load().
var texture_of := Callable()
## Gives an animated picture, by its Godot path (step 4). Default: load().
var animation_of := Callable()
## Where character sheets go in the game.
var sheets_folder := "res://graphics/characters"
## Where the pictures and transition pictures the events show go.
var pictures_folder := "res://graphics/pictures"
var transitions_folder := "res://graphics/transitions"
## Where the battle backgrounds an event chooses go (feature 33).
var battlebacks_folder := "res://graphics/battlebacks"
## Where the panoramas and fogs an event shows go: the tilesets' (feature
## 48).
var panoramas_folder := "res://maps/panoramas"
var fogs_folder := "res://maps/fogs"
## Gives the engine's animation of RPG Maker's animation, by its number,
## in place of `battle_animation()`'s own.
var battle_animation_of := Callable()
## Where the animations events show go: the moves' (feature 47).
var animations_folder := "res://graphics/animations"
## Whether `battle_animation()` writes the animations it gives (the maps'
## import), or only finds them written (its report).
var writes_animations := false
## The commands kept raw, by what they are: "Show Text", "script give_item".
var raw_counts: Dictionary[String, int] = {}
## Each Studio map's id (its RPG Maker number) and its dbSymbol, the engine's
## map id: where a transfer goes.
var map_symbols: Dictionary[int, StringName] = {}

## The common events tending a berry tree (`berry_commons()`).
var _berry_commons: Array[int] = []
var _berry_commons_read := false

var _reader := _Reader.new()
## Studio's animations, read once, and those written by this reader.
var _animations: _StudioAnimations
var _animations_written: Array[String] = []
var _routes: _Routes
var _commands: _Commands


## `command` reads its trainers from the reference's variables, Studio's
## trainers by their number.
static func by_variables(command: WgEventTrainerBattle) -> void:
	command.by_variables = true
	command.trainer_variable = TRAINER_VARIABLE
	command.with_variable = WITH_VARIABLE
	command.third_variable = THIRD_VARIABLE
	command.ally_variable = ALLY_VARIABLE
	command.second_ally_variable = SECOND_ALLY_VARIABLE
	command.id_format = TRAINER_ID


func _init(data: String) -> void:
	data_folder = data
	messages = _StudioMessages.new(data)
	_routes = _Routes.new(self)
	_commands = _Commands.new(self)
	texture_of = func(path: String) -> Texture2D:
		return load(path) as Texture2D if ResourceLoader.exists(path) else null
	animation_of = func(path: String) -> WgAnimatedPicture:
		return load(path) as WgAnimatedPicture if ResourceLoader.exists(path) else null


## The events of map `map_id` (Studio's map id, the number of its RPG Maker
## file), sorted by id; [] with a problem if its file cannot be read.
func events_of(map_id: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var path := data_folder.path_join("Map%03d.rxdata" % map_id)
	if not FileAccess.file_exists(path):
		return found
	var map: Variant = _reader.read_file(path)
	if not map is Dictionary or not (map as Dictionary).get("events") is Dictionary:
		problems.append("map %d: its events cannot be read (%s)" % [map_id, _reader.error])
		return found
	var events: Dictionary = map["events"]
	var ids := events.keys()
	ids.sort()
	for id: Variant in ids:
		if events[id] is Dictionary:
			found.append(events[id])
	return found


## The common events that tend a berry tree: their scripts name Studio's
## `Berries` (feature 28). Read once.
func berry_commons() -> Array[int]:
	if _berry_commons.is_empty() and not _berry_commons_read:
		_berry_commons_read = true
		var commons := common_events()
		for number: int in commons:
			for command: Variant in commons[number].get("list", []):
				if (
					command is Dictionary
					and code_of(command) in [111, 355, 655]
					and parameters_of(command, []).any(
						func(part: Variant) -> bool: return str(part).contains("Berries.")
					)
				):
					_berry_commons.append(number)
					break
	return _berry_commons


## The number of the event an event named `name` follows (`[follow=ID]`, its
## first), else 0.
static func follows_of(name: String) -> int:
	var found := RegEx.create_from_string(FOLLOW).search(name)
	return found.get_string(1).to_int() if found != null else 0


## True if an event named `name` is invisible, as the reference names one:
## `OBJ_INVISIBLE`, or with the tag `invisible_`.
static func is_invisible(name: String) -> bool:
	return name == INVISIBLE_NAME or name.contains(INVISIBLE)


## True if a page of `event` calls a common event that tends a berry tree.
func is_berry_tree(event: Dictionary) -> bool:
	for page: Variant in event.get("pages", []):
		for command: Variant in (page as Dictionary).get("list", []) if page is Dictionary else []:
			if command is Dictionary and code_of(command) == 117:
				var parameters: Array = parameters_of(command)
				if not parameters.is_empty() and int(parameters[0]) in berry_commons():
					return true
	return false


## The common events, by number; {} if the file cannot be read.
func common_events() -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	var path := data_folder.path_join("CommonEvents.rxdata")
	if not FileAccess.file_exists(path):
		return found
	var list: Variant = _reader.read_file(path)
	if not list is Array:
		problems.append("common events cannot be read (%s)" % _reader.error)
		return found
	for entry: Variant in list:
		if entry is Dictionary and int((entry as Dictionary).get("id", 0)) > 0:
			found[int(entry["id"])] = entry
	return found


## The names of the character sheets the events of `events` show, their
## pages and the routes in their lists; and those `lists` name in routes.
static func sheets_of(events: Array[Dictionary], lists: Array = []) -> Array[String]:
	var found: Array[String] = []
	var all_lists: Array = lists.duplicate()
	for event in events:
		for page: Dictionary in event.get("pages", []):
			var name := str((page.get("graphic", {}) as Dictionary).get("character_name", ""))
			if not name.is_empty() and not name in found:
				found.append(name)
			all_lists.append(page.get("list", []))
			all_lists.append([{"code": 209, "parameters": [0, page.get("move_route", {})]}])
	for step in _Routes.route_steps(all_lists, 41):
		var name := str((step.get("parameters", [""]) as Array)[0])
		if not name.is_empty() and not name in found:
			found.append(name)
	for list: Variant in all_lists:
		for command: Variant in list if list is Array else []:
			if not command is Dictionary:
				continue
			var parameters: Array = parameters_of(command)
			var names: Array[String] = []
			# The player's graphic (322), and the sheets of a look Studio's
			# scripts set (`set_appearance_set('player')`).
			if code_of(command) == 322 and parameters.size() > 3:
				names.append(str(parameters[3]))
			elif code_of(command) in [355, 655] and not parameters.is_empty():
				for found_set in _appearance_set.search_all(str(parameters[0])):
					for who: String in ["m", "f"]:
						for suffix: String in LOOK_SHEETS:
							names.append("%s_%s_%s" % [found_set.get_string(1), who, suffix])
			for name in names:
				if not name.is_empty() and not name in found:
					found.append(name)
	return found


## The names of the sound effects the routes of `lists` play.
static func effects_of(lists: Array) -> Array[String]:
	var found: Array[String] = []
	for step in _Routes.route_steps(lists, 44):
		var sound: Variant = (step.get("parameters", [{}]) as Array)[0]
		var name := str((sound as Dictionary).get("name", "")) if sound is Dictionary else ""
		if not name.is_empty() and not name in found:
			found.append(name)
	return found


## The sounds the sound commands of `lists` play, and the musics their
## scripts name (`eye_bgm: 'spotted - lass'`, `battle_bgm = …`): `[Studio's
## folder, name]` each, once.
static func event_sounds_of(lists: Array) -> Array[Array]:
	var found: Array[Array] = []
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			var code := code_of(command) if command is Dictionary else 0
			# The battles' music (132) and their won one (133) are copied as music.
			if EVENT_SOUNDS.has(code) or code in [132, 133]:
				var sound: Variant = parameters_of(command, [{}])[0]
				var name := (
					str((sound as Dictionary).get("name", "")) if sound is Dictionary else ""
				)
				var entry := [EVENT_SOUNDS[241 if code in [132, 133] else code][2], name]
				if not name.is_empty() and not entry in found:
					found.append(entry)
	for script in scripts_of(lists):
		for named: RegExMatch in _script_music.search_all(script):
			var entry := ["bgm", _uncut(named.get_string(1))]
			if not entry in found:
				found.append(entry)
	return found


## The scripts of `lists`, each its lines (355, then 655) joined.
static func scripts_of(lists: Array) -> Array[String]:
	var found: Array[String] = []
	for list: Variant in lists:
		var commands: Array = list if list is Array else []
		for at in commands.size():
			if not commands[at] is Dictionary or code_of(commands[at]) != 355:
				continue
			var lines := [str(parameters_of(commands[at], [""])[0])]
			var next := at + 1
			while (
				next < commands.size()
				and commands[next] is Dictionary
				and code_of(commands[next]) == 655
			):
				lines.append(str(parameters_of(commands[next], [""])[0]))
				next += 1
			found.append("\n".join(lines))
	return found


## A name Studio's editor cut over two lines, whole again, as its author
## wrote it (the reference reads the line break in it, and finds nothing).
static func _uncut(name: String) -> String:
	return name.replace("\n", "")


## The pictures (231), transition pictures (222), panoramas, fogs and
## battle backgrounds (204's, and the backgrounds scripts name:
## `battleback_name = 'back_ice'`) the commands of `lists` show: `[kind,
## name]` each (`pictures`, `transitions`, `panoramas`, `fogs`,
## `battlebacks`), once.
static func pictures_of(lists: Array) -> Array[Array]:
	var found: Array[Array] = []
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			if not command is Dictionary or code_of(command) not in [204, 222, 231]:
				continue
			var p: Array = parameters_of(command)
			var kind: String = {222: "transitions"}.get(code_of(command), "pictures")
			if code_of(command) == 204:
				kind = MAP_SETTINGS.get(int(p[0]), "")
				if kind.is_empty():
					continue
			var named := str(p[1] if kind != "transitions" else p[0])
			if not named.is_empty() and not [kind, named] in found:
				found.append([kind, named])
	for script in scripts_of(lists):
		for named: RegExMatch in _script_battleback.search_all(script):
			var entry := ["battlebacks", _uncut(named.get_string(1))]
			if not entry in found:
				found.append(entry)
	return found


## The file of Studio's sound `name` in its `audio/<folder>`, found as Studio
## finds it (`_StudioSounds.sound_file`). "" if none.
static func sound_file(data: String, folder: String, name: String) -> String:
	return _StudioSounds.sound_file(data, folder, name)


## Where the pictures of `kind` (`pictures`, `transitions`, `panoramas`,
## `fogs`, `battlebacks`) go in the game.
func folder_of(kind: String) -> String:
	return (
		{
			"transitions": transitions_folder,
			"panoramas": panoramas_folder,
			"fogs": fogs_folder,
			"battlebacks": battlebacks_folder
		}
		. get(kind, pictures_folder)
	)


## Where the picture `name` of `kind` goes in the game, its file's
## `extension`: a panorama's and a fog's name in lower case, as the
## tilesets' (feature 48).
func picture_path(kind: String, name: String, extension := "png") -> String:
	var file := name.to_lower() if kind in ["panoramas", "fogs"] else name
	return folder_of(kind).path_join(file + "." + extension)


## The engine's animation of RPG Maker's `number`, for Show Animation
## (207; feature 48), in `animations_folder`: written there the first time
## this reader meets it if it `writes_animations`, its sheet imported
## (copied with the events' pictures); null if Studio has none, or if it is
## not written.
func battle_animation(number: int) -> WgBattleAnimation:
	if battle_animation_of.is_valid():
		return battle_animation_of.call(number)
	var file := studio_animations().file_of(number)
	if file.is_empty():
		return null
	var path := animations_folder.path_join(file)
	if writes_animations and not path in _animations_written:
		_animations_written.append(path)
		studio_animations().write_animations_of(studio_animations().shown([number]))
	return load(path) as WgBattleAnimation if ResourceLoader.exists(path) else null


## Studio's animations, read once; their problems are the reader's, and
## they are written in `animations_folder`.
func studio_animations() -> _StudioAnimations:
	if _animations == null:
		_animations = _StudioAnimations.new(data_folder.trim_suffix("/"))
		_animations.problems = problems
	_animations.animations_folder = animations_folder
	return _animations


## The animations Show Animation (207) plays in `lists`, by their number,
## once; none (0) left out.
static func animations_of(lists: Array) -> Array[int]:
	var found: Array[int] = []
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			if not command is Dictionary or code_of(command) != 207:
				continue
			var p: Array = parameters_of(command)
			var number := int(p[1]) if p.size() > 1 else 0
			if number > 0 and not number in found:
				found.append(number)
	return found


## Where the sheet `name` goes in the game.
func sheet_path(name: String) -> String:
	return sheets_folder.path_join(name + ".png")


## `event` as the engine's event, on the cell it stands on.
func build_event(event: Dictionary, cell_size: int) -> WgEvent:
	var node := WgEvent.new()
	var id := int(event.get("id", 0))
	node.name = "Event%d" % id
	node.event_id = id
	node.position = Vector2(
		int(event.get("x", 0)) * cell_size + cell_size / 2.0,
		int(event.get("y", 0)) * cell_size + cell_size / 2.0
	)
	var name := str(event.get("name", ""))
	node.title = name
	# A berry tree's place is solid and faced, planted or not (feature 28):
	# the reference's, never planted, shows nothing and is stepped on.
	node.invisible_blocker = is_berry_tree(event)
	# An invisible event (a hidden item) is walked over and faced, as the
	# reference's: its player passes events showing nothing.
	node.faced = is_invisible(name)
	node.ground_particles = not (name.contains(PARTICLE_OFF) or name.contains(SPRITE_OFF))
	node.reflects = name.contains(REFLECTION_ON)
	node.follows = follows_of(name)
	var given: Array = event.get("pages", [])
	var pages: Array[WgEventPage] = []
	for page: Dictionary in given:
		pages.append(build_page(page, given[0] if name.contains(SAME_SHEET) else {}))
	node.pages = pages
	node.swims = name.contains(SURFING)
	node.slides = not name.contains(NO_SLIDE)
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	# Its sprite's rest: the walker keeps it as it moves and jumps.
	var unit := cell_size / OFFSET_UNITS
	sprite.position = offset_of(name) * unit
	# Its shadow goes aside with it, not up or down, as the reference's.
	node.shadow_offset = Vector2(sprite.position.x, 0.0)
	if name.begins_with(SUP):
		# Its sprite sorted by itself, that much further down, drawn as before.
		node.y_sort_enabled = true
		sprite.foot_line += sprite.position.y - SUP_UNITS * unit
		sprite.position.y = SUP_UNITS * unit
	node.add_child(sprite)
	node.casts_shadow = not (name.begins_with(NO_SHADOW) or name.begins_with(SUP))
	var raised := _height.search(name)
	if raised != null:
		var z := raised.get_string(1).to_int()
		node.below = z < 1
		node.height = z if z >= 2 else 0
	return node


## How far an event named `name` is drawn from its cell, in Studio's screen
## units (`OFFSET_UNITS`): its `[offset_x=N]` and `[offset_y=N]`.
static func offset_of(name: String) -> Vector2:
	return Vector2(_tag_value(_offset_x, name), _tag_value(_offset_y, name))


## The alias an event named `name` has for the scripts; "" without one.
static func alias_of(name: String) -> String:
	var found := _alias.search(name)
	return found.get_string(1) if found != null else ""


## The number `tag` reads in an event's `name`; 0 without it.
static func _tag_value(tag: RegEx, name: String) -> int:
	var found := tag.search(name)
	return found.get_string(1).to_int() if found != null else 0


## `page` as the engine's; its sheet is `shown`'s, by default its own.
func build_page(page: Dictionary, shown: Dictionary = {}) -> WgEventPage:
	var made := WgEventPage.new()
	made.condition = _Conditions.condition_of(page.get("condition", {}))
	var graphic: Dictionary = page.get("graphic", {})
	var sheet := str(
		((shown if not shown.is_empty() else page).get("graphic", {}) as Dictionary).get(
			"character_name", ""
		)
	)
	if not sheet.is_empty():
		made.sheet = texture_of.call(sheet_path(sheet))
		if made.sheet == null:
			problems.append("no character sheet %s" % sheet_path(sheet))
	made.direction = DIRECTIONS.get(int(graphic.get("direction", 2)), Vector2i.DOWN)
	made.pattern = int(graphic.get("pattern", 0))
	made.opacity = int(graphic.get("opacity", 255)) / 255.0
	made.blend = clampi(int(graphic.get("blend_type", 0)), 0, 2) as WgScreenService.Blend
	made.trigger = clampi(int(page.get("trigger", 0)), 0, 4) as WgEventPage.Trigger
	made.through = bool(page.get("through", false))
	made.always_on_top = bool(page.get("always_on_top", false))
	made.fixed_direction = bool(page.get("direction_fix", false))
	made.walk_animation = bool(page.get("walk_anime", true))
	made.step_animation = bool(page.get("step_anime", false))
	made.move_type = clampi(int(page.get("move_type", 0)), 0, 3) as WgEventPage.MoveType
	made.move_speed = clampi(int(page.get("move_speed", 3)), 1, 6)
	made.move_frequency = clampi(int(page.get("move_frequency", 3)), 1, 6)
	if made.move_type == WgEventPage.MoveType.ROUTE and page.get("move_route") is Dictionary:
		made.move_route = build_route(page["move_route"])
	made.commands = build_commands(page.get("list", []))
	return made


## RPG Maker's list as the engine's commands, one to one; a message takes
## its lines (401) with it.
func build_commands(list: Array) -> Array[WgEventCommand]:
	var built: Array[WgEventCommand] = []
	var at := 0
	while at < list.size():
		var command: Variant = list[at]
		at += 1
		# A route's lines repeat its steps for the editor: the route has them.
		if not command is Dictionary or code_of(command) == 509:
			continue
		var made: WgEventCommand
		if code_of(command) == 101:
			var text := str(parameters_of(command, [""])[0])
			while at < list.size() and list[at] is Dictionary and code_of(list[at]) == 401:
				text += "\n" + str(parameters_of(list[at], [""])[0])
				at += 1
			var say := WgEventSay.new()
			say.text = messages.text_of(text)
			made = say
		elif code_of(command) == 302:
			var goods := [parameters_of(command)]
			while at < list.size() and list[at] is Dictionary and code_of(list[at]) == 605:
				goods.append(parameters_of(list[at]))
				at += 1
			made = _commands.shop(goods)
		elif code_of(command) == 355:
			var lines := [str(parameters_of(command, [""])[0])]
			var next := at
			while next < list.size() and list[next] is Dictionary and code_of(list[next]) == 655:
				lines.append(str(parameters_of(list[next], [""])[0]))
				next += 1
			var ruby := "\n".join(lines)
			var source := translated(ruby, false)
			if source.is_empty():
				made = _commands.build_command(command)
				if made is WgEventRaw:
					# Its lines (655) with it: they are the script, not commands.
					(made as WgEventRaw).parameters = [ruby]
					(made as WgEventRaw).about = "a script to write: %s" % to_write(ruby)
			else:
				var script := WgEventScript.new()
				script.source = source
				made = script
			at = next
		else:
			made = _commands.build_command(command)
		made.indent = int((command as Dictionary).get("indent", 0))
		built.append(made)
	return built


## RPG Maker's move route as the engine's: each step but the end marker.
func build_route(route: Dictionary) -> WgMoveRoute:
	var made := WgMoveRoute.new()
	made.repeat = bool(route.get("repeat", false))
	made.skippable = bool(route.get("skippable", false))
	for command: Variant in route.get("list", []):
		if (
			not command is Dictionary
			or code_of(command) <= 0
			or code_of(command) > WgMoveStep.Kind.CALL
		):
			continue
		made.steps.append(_routes.step_of(command))
	return made
