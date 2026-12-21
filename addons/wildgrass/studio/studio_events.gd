## A Studio map's events (feature 10 quater): read from its RPG Maker map
## file and written as the engine's events (feature 21), one to one: every
## page, its condition, look and trigger, and every command, as the class
## the engine has for it, or kept raw until it has one.
extends RefCounted

const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")
const _StudioMessages := preload("res://addons/wildgrass/studio/studio_messages.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _Routes := preload("res://addons/wildgrass/studio/studio_event_routes.gd")
const _Commands := preload("res://addons/wildgrass/studio/studio_event_commands.gd")
const _Conditions := preload("res://addons/wildgrass/studio/studio_event_conditions.gd")
const _StudioReceiving := preload("res://addons/wildgrass/studio/studio_receiving.gd")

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
	353: "Game Over",
	354: "Return to Title Screen",
	355: "Script",
}
## The lines that go on a command before them: text, choices' and branches'
## ends, comments, move routes, scripts.
const CONTINUATIONS: Array[int] = [401, 402, 403, 408, 509, 655]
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
## on foot and surfing (`enter_in_fishing_state()`).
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
## named starting with `SUP` neither, as the reference.
const NO_SHADOW := "§"
const SUP := "¤"
## The sheet of the reference's characters' shadow, among the characters'.
const SHADOW_SHEET := "0 ombre translucide"
## An event drawn moved from its cell, in Studio's screen units (32 a
## cell), its cell unchanged: `[offset_x=N]`, `[offset_y=N]` in its name.
const OFFSET_UNITS := 32.0

## A script's text naming a line of Studio's files: `"19, 168 …"`.
## Studio's scripts setting the player's look: `set_appearance_set('base')`.
static var _appearance_set := RegEx.create_from_string(
	"set_appearance_set\\(\\s*['\"]([^'\"]+)['\"]"
)
static var _module := RegEx.create_from_string("(?<![\\w:])(?:::)?[A-Z]\\w*::")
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

## Problems met: a map file unread.
var problems: Array[String] = []
## The Studio project's `Data` folder.
var data_folder := ""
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
## The commands kept raw, by what they are: "Show Text", "script give_item".
var raw_counts: Dictionary[String, int] = {}
## The words of messages and choices.
var messages: _StudioMessages
## The project's own GDScript for Studio's Ruby scripts (feature 22),
## written by hand: one `<hash>.gd` each; those still to write in
## `to_translate/`. Empty: none read, none written.
var scripts_folder := ""
## The scripts not written yet, by their hash: their files to write.
var to_translate: Dictionary[String, bool] = {}
## Each Studio map's id (its RPG Maker number) and its dbSymbol, the engine's
## map id: where a transfer goes.
var map_symbols: Dictionary[int, StringName] = {}

## The common events tending a berry tree (`berry_commons()`).
var _berry_commons: Array[int] = []
var _berry_commons_read := false

## A script's `ext_text(file, line)`.
var _ext_text := RegEx.create_from_string("ext_text\\((\\d+), *(\\d+)\\)")
var _text_reference := RegEx.create_from_string('"([0-9]+),( |)([0-9]+)')
## A script saying Studio's item messages.
var _item_words := RegEx.create_from_string("(^|[^.\\w])(pick_item|give_item|add_item)\\(")
## A script giving a Pokémon as the reference's sequence does.
var _received_words := RegEx.create_from_string("(^|[^.\\w])receive_pokemon_sequence\\(")
## A script setting a text variable: `set_variable('[PLAYER]', …)`.
var _set_variable := RegEx.create_from_string("set_variable\\(\\s*[\"'](\\[[A-Za-z0-9_]+\\])[\"']")
## A battle script of Studio's: `00003 PalbolskyBattle.rb`.
var _battle_file := RegEx.create_from_string("^([0-9]+) .*\\.rb$")

var _reader := _Reader.new()
var _script_method := RegEx.create_from_string(
	"^\\s*(?:[A-Za-z_][\\w]*::)*(?:[$@]?[A-Za-z_]\\w*(?:\\([^()]*\\))?\\.)*([A-Za-z_]\\w*[?!]?)"
)
var _routes: _Routes
var _commands: _Commands


## The code of a command of Studio's list; 0 for anything else.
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


static func code_of(command: Variant) -> int:
	return int((command as Dictionary).get("code", 0)) if command is Dictionary else 0


## The parameters of a command of Studio's list; `missing` without any.
static func parameters_of(command: Variant, missing: Array = []) -> Array:
	var found: Variant = (
		(command as Dictionary).get("parameters", missing) if command is Dictionary else missing
	)
	return found if found is Array else missing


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
			# The battles' music (132) is copied as music.
			if EVENT_SOUNDS.has(code) or code == 132:
				var sound: Variant = parameters_of(command, [{}])[0]
				var name := (
					str((sound as Dictionary).get("name", "")) if sound is Dictionary else ""
				)
				var entry := [EVENT_SOUNDS[241 if code == 132 else code][2], name]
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


## The pictures (231), transition pictures (222) and battle backgrounds
## (204's, and those scripts name: `battleback_name = 'back_ice'`) the
## commands of `lists` show: `[kind, name]` each (`pictures`,
## `transitions`, `battlebacks`), once.
static func pictures_of(lists: Array) -> Array[Array]:
	var found: Array[Array] = []
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			if not command is Dictionary or code_of(command) not in [204, 222, 231]:
				continue
			var p: Array = parameters_of(command)
			var kind: String = {204: "battlebacks", 222: "transitions"}.get(
				code_of(command), "pictures"
			)
			if kind == "battlebacks" and int(p[0]) != 2:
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


## Where the pictures of `kind` (`pictures`, `transitions`,
## `battlebacks`) go in the game.
func folder_of(kind: String) -> String:
	return {"transitions": transitions_folder, "battlebacks": battlebacks_folder}.get(
		kind, pictures_folder
	)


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
	sprite.position = (
		Vector2(_tag_value(_offset_x, name), _tag_value(_offset_y, name))
		* (cell_size / OFFSET_UNITS)
	)
	node.add_child(sprite)
	node.casts_shadow = not (name.begins_with(NO_SHADOW) or name.begins_with(SUP))
	return node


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


## The text variables (`[POKE]`) scripts set in `lists`, for messages to read.
func gather_text_variables(lists: Array) -> void:
	for list: Variant in lists:
		for command: Variant in list if list is Array else []:
			if command is Dictionary and code_of(command) in [355, 655]:
				_gather_text_variables_of(str(parameters_of(command, [""])[0]))


## The text variables (`[PLAYER]`) Ruby `ruby` sets, for messages to read.
func _gather_text_variables_of(ruby: String) -> void:
	for found: RegExMatch in _set_variable.search_all(ruby):
		if not found.get_string(1) in messages.text_variables:
			messages.text_variables.append(found.get_string(1))


## The GDScript of Studio's Ruby `ruby`, a condition's (`condition`) or
## a script's lines: the body the project wrote by hand; "" if it has
## none, its file to write made. A file the project wrote whose function
## cannot be taken is a problem, and no file to write is made beside it.
## The engine translates no Ruby.
func translated(ruby: String, condition: bool) -> String:
	var name := hash_of(ruby)
	var own := scripts_folder.path_join(name + ".gd")
	if not scripts_folder.is_empty() and FileAccess.file_exists(own):
		var body := body_of(FileAccess.get_file_as_string(own), condition)
		if not body.is_empty():
			_keep_texts_of(body)
			return body
		problems.append(
			(
				"%s: no %s to take"
				% [own, "check() returning one expression" if condition else "run()"]
			)
		)
		return ""
	_write_to_translate(name, ruby, condition)
	return ""


## Where the project writes the GDScript of `ruby`, for a message: its own
## file if it wrote one, else its file to write; its hash with no scripts
## folder.
func to_write(ruby: String) -> String:
	var name := hash_of(ruby) + ".gd"
	if scripts_folder.is_empty():
		return name
	var own := scripts_folder.path_join(name)
	return (
		own
		if FileAccess.file_exists(own)
		else scripts_folder.path_join("to_translate").path_join(name)
	)


## `ruby` as a file to write quotes it: each module's name, the first of a
## chain (`Mod::Var::TMP5`, `::Mod::Text`), as `<module>`.
static func masked(ruby: String) -> String:
	return _module.sub(ruby, "<module>::", true)


## Gives each `ext_text(file, line)` of `script`, and each of its texts
## naming a line of Studio's files (`"19, 168 …"`), its key in the messages'
## words; the item messages to a script giving items.
func _keep_texts_of(script: String) -> void:
	if _item_words.search(script) != null:
		messages.item_keys()
	if _received_words.search(script) != null:
		for at in range(_StudioReceiving.RECEIVED, _StudioReceiving.STORED + 1):
			messages.text_key(_StudioReceiving.FILE, at)
	for found in _ext_text.search_all(script):
		messages.text_key(found.get_string(1).to_int(), found.get_string(2).to_int())
	for found in _text_reference.search_all(script):
		messages.text_key(found.get_string(1).to_int(), found.get_string(3).to_int())


## The name of the translation of `ruby`: the first 12 hex of its SHA-1.
static func hash_of(ruby: String) -> String:
	return ruby.sha1_text().substr(0, 12)


## The body of `func run()` (or, `condition`, the expression `func check()`
## returns) in a translation's text; "" if it has none.
static func body_of(text: String, condition: bool) -> String:
	var lines := text.split("\n")
	var start := -1
	for index in lines.size():
		if lines[index].begins_with("func check(" if condition else "func run("):
			start = index + 1
			break
	if start < 0:
		return ""
	var body: Array[String] = []
	for index in range(start, lines.size()):
		var line := lines[index]
		if not line.is_empty() and not line.begins_with("\t"):
			break
		body.append(line.trim_prefix("\t"))
	while not body.is_empty() and body[-1].strip_edges().is_empty():
		body.pop_back()
	var joined := "\n".join(body)
	if condition:
		return joined.trim_prefix("return ").strip_edges() if joined.begins_with("return ") else ""
	return joined


## True if nobody wrote in the file to write `text`: its function still
## `pass` or `return false`. Such a file is written again at each import.
static func untouched(text: String) -> bool:
	return body_of(text, false) == "pass" or body_of(text, true) == "false"


func _write_to_translate(name: String, ruby: String, condition: bool) -> void:
	to_translate[name] = true
	if scripts_folder.is_empty():
		return
	var folder := scripts_folder.path_join("to_translate")
	var path := folder.path_join(name + ".gd")
	if FileAccess.file_exists(path) and not untouched(FileAccess.get_file_as_string(path)):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var text := (
		(
			'extends "%s"\n# Studio\'s script, in Ruby, to write in '
			+ "GDScript below with Studio's\n# words; then move this file "
			+ "up a folder.\n#\n"
		)
		% _Studio.SCRIPT_CONTEXT
	)
	for line in masked(ruby).split("\n"):
		text += ("#   " + line).strip_edges(false, true) + "\n"
	text += (
		"\n\nfunc check():\n\treturn false\n" if condition else "\n\nfunc run() -> void:\n\tpass\n"
	)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)


## Studio's battle scripts (`Data/Events/Battle/<number> <name>.rb`,
## feature 33 step 11) for the game to write in `folder`: one written
## (`00003.gd`) keeps the lines of Studio's files it says; one not written
## gets its file to write, `to_translate/00003.gd`, its Ruby quoted, its
## comments dropped (written again at each import until a `func` is
## written in it). Returns how many are still to write.
func write_battle_scripts(folder: String) -> int:
	var studio := data_folder.path_join("Events/Battle")
	if folder.is_empty() or not DirAccess.dir_exists_absolute(studio):
		return 0
	var count := 0
	for file in DirAccess.get_files_at(studio):
		var found := _battle_file.search(file)
		if found == null:
			continue
		var ruby := FileAccess.get_file_as_string(studio.path_join(file))
		_gather_text_variables_of(ruby)
		var name := "%05d.gd" % found.get_string(1).to_int()
		var own := folder.path_join(name)
		if FileAccess.file_exists(own):
			_keep_texts_of(FileAccess.get_file_as_string(own))
			continue
		count += 1
		_write_battle_script(folder.path_join("to_translate"), name, file.get_basename(), ruby)
	return count


func _write_battle_script(folder: String, name: String, title: String, ruby: String) -> void:
	var path := folder.path_join(name)
	if FileAccess.file_exists(path) and "\nfunc " in FileAccess.get_file_as_string(path):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var text := (
		(
			'extends "%s"\n# Studio\'s battle script %s, in Ruby, to write in '
			+ "GDScript below with\n# Studio's words at the battle's moments; then "
			+ "move this file up a folder.\n#\n"
		)
		% [_Studio.BATTLE_SCRIPT, title]
	)
	for line in masked(ruby).split("\n"):
		if not line.strip_edges().begins_with("#"):
			text += ("#   " + line).strip_edges(false, true) + "\n"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)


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


## The method a Studio script line calls, its receiver and modules dropped:
## `ge(2).animate_from_charset([0,1],20)` is `animate_from_charset`.
func script_method(line: String) -> String:
	var found := _script_method.search(line)
	return found.get_string(1) if found != null else ""
