## Studio's words for events' scripts that start battles (feature 33, step
## 10): a trainer's, two or three trainers', beside one friend or two, a trainer walking
## up to the player, a wild Pokémon's, and `$game_temp`. The battle a word
## prepares is played once the script ends, after its messages
## (`do_after`), as the reference's: what the script sets after the word
## (`game_temp.battle_can_lose`, `game_temp.battle_proc`) applies to it. The
## script context extends it, its own file being full. The Studio layer's;
## nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_hall_of_fame_words.gd"

const _GameTemp := preload("res://addons/wildgrass/studio/studio_game_temp.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
## A text naming a line of Studio's files, as Studio reads it: `19, 168 …`.
const TEXT_REFERENCE := "^([0-9]+),( |)([0-9]+)"
## Where the events keep Studio's `game_temp`.
const GAME_TEMP := &"studio_game_temp"
## The setting naming the folder of the game's battle scripts (step 11), and
## its default; a battle script's file, by its number.
const BATTLE_SCRIPTS_SETTING := "wildgrass/studio/battle_scripts"
const BATTLE_SCRIPTS := "res://studio/battle_scripts"
const BATTLE_SCRIPT_FILE := "%05d.gd"
## Where `BattleInfo.trainers` holds the friend and the second friend, by
## the reference's order.
const ALLY_AT := 2
const SECOND_ALLY_AT := 4
## Studio's switch 48 (`BT_AI_CAN_WIN`): the ally may win alone.
const ALLY_CAN_WIN := &"switch_48"
## Where a list's run keeps its scripts' `@name`s.
const IVARS := &"studio_ivars"
## The reference's numbers of how a battle ended, given to
## `game_temp.battle_proc`: a wild foe that ran away, 3, which no branch
## of the battle command reads.
const ENDINGS: Dictionary[StringName, int] = {
	&"won": 0, &"fled": 1, &"blown_away": 1, &"lost": 2, &"caught": -1, &"foe_fled": 3
}

## Studio's temporary state (`$game_temp`), one the game's scripts share:
## the team the party screen last chose, the battle a word prepared, the
## battles' background.
var game_temp: _GameTemp:
	get:
		var events := _events()
		if not events.has_meta(GAME_TEMP):
			events.set_meta(GAME_TEMP, _GameTemp.new(events))
		return events.get_meta(GAME_TEMP)

## What the reference's scripts keep in `@name` (step 11): shared by the
## scripts of one list as it runs (`ivars.reward = …`, then
## `receive_pokemon_sequence(ivars.reward)`); a script outside a list, its
## own.
var ivars: Dictionary:
	get:
		var run := _run()
		if run == null:
			return _own_ivars
		if not run.has_meta(IVARS):
			run.set_meta(IVARS, {})
		return run.get_meta(IVARS)

var _own_ivars := {}


## The reference's `start_trainer_battle`: a battle against Studio's trainer
## `trainer_id` (`trainer_<id>`), played once the script ends. At once, its
## event's local switch `disable` ("A") is off, the trainer in variable 8
## and `game_temp.battle_can_lose` false. Once it ended, variables 8 and 35
## to 38 are back to 0 and, if won, `enable` ("B") is on, then
## `game_temp.battle_proc` is called. `bgm`: its music, else the trainer's.
## `troop_id` (4 a gym leader's, 5 the Elite Four's) changes nothing, as in
## the reference; nor does a wild troop (1, 30).
func start_trainer_battle(trainer_id: int, options := {}) -> void:
	_trainer_battle({_StudioEvents.TRAINER_VARIABLE: trainer_id}, options)


## The reference's `start_double_trainer_battle`: as `start_trainer_battle`,
## the second trainer in variable 35, fighting beside the first.
func start_double_trainer_battle(trainer_id: int, second_trainer_id: int, options := {}) -> void:
	_trainer_battle(
		{
			_StudioEvents.TRAINER_VARIABLE: trainer_id,
			_StudioEvents.WITH_VARIABLE: second_trainer_id
		},
		options
	)


## The reference's `start_double_trainer_battle_with_friend`: as
## `start_double_trainer_battle` (a second trainer 0: none), the friend in
## variable 36 fighting beside the player.
func start_double_trainer_battle_with_friend(
	trainer_id: int, second_trainer_id: int, friend_trainer_id: int, options := {}
) -> void:
	_trainer_battle(
		{
			_StudioEvents.TRAINER_VARIABLE: trainer_id,
			_StudioEvents.WITH_VARIABLE: second_trainer_id,
			_StudioEvents.ALLY_VARIABLE: friend_trainer_id
		},
		options
	)


## The reference's `start_triple_trainer_battle`: as
## `start_double_trainer_battle`, the third trainer in variable 37, the
## three fighting together, three at a time.
func start_triple_trainer_battle(
	trainer_id: int, second_trainer_id: int, third_trainer_id: int, options := {}
) -> void:
	_trainer_battle(
		{
			_StudioEvents.TRAINER_VARIABLE: trainer_id,
			_StudioEvents.WITH_VARIABLE: second_trainer_id,
			_StudioEvents.THIRD_VARIABLE: third_trainer_id
		},
		options
	)


## The reference's `start_triple_trainer_battle_with_friend`: as
## `start_triple_trainer_battle`, the friend in variable 36 and the second
## friend in variable 38 fighting beside the player, three at a time.
func start_triple_trainer_battle_with_friend(
	trainer_id: int,
	second_trainer_id: int,
	third_trainer_id: int,
	friend_trainer_id: int,
	second_friend_trainer_id: int,
	options := {}
) -> void:
	_trainer_battle(
		{
			_StudioEvents.TRAINER_VARIABLE: trainer_id,
			_StudioEvents.WITH_VARIABLE: second_trainer_id,
			_StudioEvents.THIRD_VARIABLE: third_trainer_id,
			_StudioEvents.ALLY_VARIABLE: friend_trainer_id,
			_StudioEvents.SECOND_ALLY_VARIABLE: second_friend_trainer_id
		},
		options
	)


## The reference's `trainer_eye_sequence`: its event's trainer walks up to
## the player (`WgEventTrainerSight`), the list's next command waiting for
## it, then says `phrase` (a line of Studio's files, `"10, 28 …"`, or its
## words). `eye_bgm`: a music the game has, or Studio's trainer whose
## encounter music plays (a number); either in an array with its volume and
## pitch (`[name, 80, 110]`, in hundredths); none, the `audio` config's
## `trainer_eye`. `exclamation_se`: the effect played as it spots the
## player, a name or such an array; none, the `exclamation` sound.
func trainer_eye_sequence(phrase: String, options := {}) -> void:
	var run := _run()
	if run == null:
		_unsupported("a trainer walking up in a route's step")
		return
	var sight := WgEventTrainerSight.new()
	var eye := _sound_of(options.get("eye_bgm"))
	if eye[0] is int:
		sight.trainer = StringName(_StudioEvents.TRAINER_ID % eye[0])
	elif eye[0] != null:
		sight.music = StringName(str(eye[0]))
	sight.music_volume = eye[1]
	sight.music_pitch = eye[2]
	var exclamation := _sound_of(options.get("exclamation_se"))
	if exclamation[0] != null:
		sight.sound = StringName(str(exclamation[0]))
	sight.sound_volume = exclamation[1]
	sight.sound_pitch = exclamation[2]
	sight.text = _studio_text(phrase)
	sight.run(run)


## A sound as the reference's scripts give one: a name (or a trainer's
## number), or an array of it, its volume and its pitch in hundredths; as
## `[name or null, volume, pitch]`, 1 each unless given.
static func _sound_of(given: Variant) -> Array:
	var parts: Array = given if given is Array else [given]
	var volume := float(parts[1]) / 100.0 if parts.size() > 1 else 1.0
	var pitch := float(parts[2]) / 100.0 if parts.size() > 2 else 1.0
	return [parts[0] if not parts.is_empty() else null, volume, pitch]


## The reference's `call_battle_wild`, played once the script ends:
## `call_battle_wild(:rattata, 30)`, a Pokémon of that species and level,
## shiny if `args[0]` is true, never if `args[1]` is; `(:metapod, 12,
## :kakuna, 12)`, both together; `(pokemon, null)`, a Pokémon ready (as
## Studio's scripts see it, or the engine's), which keeps what the battle
## does to it (`start_wild`'s `pokemon`). At once
## `game_temp.battle_can_lose` is false; once it ended,
## `game_temp.battle_proc` is called. Then two ticks' wait, as the
## reference.
func call_battle_wild(id: Variant, level: Variant, ...args: Array) -> void:
	_battle_wild(id, level, args)


func demarrer_combat(id: Variant, level: Variant, ...args: Array) -> void:
	_battle_wild(id, level, args)


func _battle_wild(id: Variant, level: Variant, args: Array) -> void:
	var run := _run()
	if run == null:
		_unsupported("a wild battle in a route's step")
		return
	var found := {}
	var others := []
	if _ready(id) != null:
		found = {"pokemon": _ready(id)}
		for other: Variant in args:
			if _ready(other) != null:
				others.append({"pokemon": _ready(other)})
	elif not args.is_empty() and (args[0] is int or args[0] is StringName or args[0] is String):
		found = {"species": _species_id(id), "level": int(level)}
		for at in range(0, args.size() - 1, 2):
			others.append({"species": _species_id(args[at]), "level": int(args[at + 1])})
	else:
		found = {"species": _species_id(id), "level": int(level)}
		if not args.is_empty() and args[0] == true:
			found["shiny"] = true
		elif args.size() > 1 and args[1] == true:
			found["shiny"] = false
	if found.get("pokemon") is WgPokemon:
		found["species"] = (found["pokemon"] as WgPokemon).species
	if not others.is_empty():
		found["others"] = others
	game_temp.battle_can_lose = false
	do_after(_play_wild.bind(found))
	wait_after(2.0 / 60.0)


## A battle as the reference's scripts describe it
## (`BattleInfo.from_old_settings(trainer_id, second_trainer_id,
## friend_trainer_id, third_trainer_id, second_friend_trainer_id)`):
## Studio's trainers (0: none), the player's party (`parties[0][0]`, a team
## may replace it), its music (`battle_bgm`). Played by
## `setup_start_battle`.
func battle_info_of(
	trainer_id: int,
	second_trainer_id := 0,
	friend_trainer_id := 0,
	third_trainer_id := 0,
	second_friend_trainer_id := 0
) -> BattleInfo:
	var info := BattleInfo.new()
	info.trainers.assign(
		[
			trainer_id,
			second_trainer_id,
			friend_trainer_id,
			third_trainer_id,
			second_friend_trainer_id
		]
	)
	var team := []
	for pokemon: WgPokemon in party.all() if party != null else []:
		team.append(_StudioPokemon.new(pokemon, _events().texts, _events().party))
	info.parties = [[team], []]
	return info


## The reference's `$scene.setup_start_battle(Battle::Scene, info)`: the
## battle `info` describes, played once the script ends, as the script left
## `game_temp` (`battle_can_lose`, `battle_proc`); the player's team its
## `parties[0][0]`, its music its `battle_bgm`, else the trainer's. A foe
## described by hand (`add_party(1, …)`, step 11) fights where Studio's
## trainers are 0, the first, then the second, then the third, never a
## friend's; `max_level` caps the levels;
## `battle_id` gives it the game's battle script (`battle_script_of`).
func setup_start_battle(info: BattleInfo) -> void:
	var run := _run()
	if run == null:
		_unsupported("a battle in a route's step")
		return
	var described: Array[WgTrainer] = []
	var foe_parties: Array = info.parties[1]
	for at in info.foes.size():
		var foe_party: Array = foe_parties[at] if at < foe_parties.size() else []
		described.append(_described(info.foes[at], foe_party))
	var ids: Array = []
	for at in info.trainers.size():
		var number := info.trainers[at]
		if number != 0:
			ids.append(StringName(_StudioEvents.TRAINER_ID % number))
		elif at not in [ALLY_AT, SECOND_ALLY_AT] and not described.is_empty():
			ids.append(described.pop_front())
		else:
			ids.append(&"")
	var team: Array[WgPokemon] = []
	var player_side: Array = info.parties[0]
	for pokemon: Variant in player_side[0] if not player_side.is_empty() else []:
		if _ready(pokemon) != null:
			team.append(_ready(pokemon))
	var rules := {
		"trainer": ids[0],
		"with": ids[1],
		"ally": ids[ALLY_AT],
		"third": ids[3] if ids.size() > 3 else &"",
		"second_ally": ids[SECOND_ALLY_AT] if ids.size() > SECOND_ALLY_AT else &"",
		"music": StringName(info.battle_bgm),
		"max_level": info.max_level,
	}
	if not team.is_empty():
		rules["team"] = team
	var script := battle_script_of(info.battle_id)
	if script != null:
		rules["battle_script"] = script
	do_after(_play_described.bind(rules))


## A new one of the game's battle script `number` (step 11): its file in the
## `wildgrass/studio/battle_scripts` setting's folder, `00003.gd`; null for
## a number below 0, or none there (logged once).
func battle_script_of(number: int) -> WgBattleScript:
	if number < 0:
		return null
	var path := battle_script_path(number)
	var found := load(path) as GDScript if ResourceLoader.exists(path) else null
	var made: Variant = found.new() if found != null and found.can_instantiate() else null
	if not made is WgBattleScript:
		_unsupported("a battle script the game has not written: %s" % path)
		return null
	return made


## The file of the game's battle script `number`: `00003.gd` in the
## `wildgrass/studio/battle_scripts` setting's folder.
static func battle_script_path(number: int) -> String:
	var folder := str(ProjectSettings.get_setting(BATTLE_SCRIPTS_SETTING, BATTLE_SCRIPTS))
	return folder.path_join(BATTLE_SCRIPT_FILE % number)


## The reference's `BattleInfo.add_trainer(info, bank, trainer_id)`:
## Studio's trainer `trainer_id` (`trainer_<id>`) on the foe's side (`bank`
## 1), described by hand (`info.add_party`): its Pokémon made, a list the
## script may change (`info.parties[1][…]`), the rest its own (step 11).
## The friend's side (0) is not read.
func add_trainer(info: BattleInfo, bank: int, trainer_id: int) -> void:
	var battles: WgBattlesService = _events().battles
	var trainer: WgTrainer = (
		battles.trainers.find(StringName(_StudioEvents.TRAINER_ID % trainer_id))
		if battles != null and battles.trainers != null
		else null
	)
	var maker: WgPokemonService = _events().pokemon
	if bank != 1 or trainer == null or maker == null:
		_unsupported("add_trainer: a friend, or a trainer the game has not (%d)" % trainer_id)
		return
	var party := []
	for pokemon in trainer.make_party(maker):
		party.append(_StudioPokemon.new(pokemon, _events().texts, _events().party))
	info.add_party(bank, party)
	info.foes[-1]["trainer"] = trainer


## The player's picture from behind in the next battles (`set_player_back`):
## `graphics/battlers/<picture_name>.png`, kept in the story; empty, the
## others again (`studio_battle_player.gd`).
func set_player_back(picture_name: Variant) -> void:
	set_value(_StudioBattlePlayer.BACK, str(picture_name) if picture_name != null else "")


## Variable `number` (`gv[number]`, `$game_variables[number]`): 0 if never set.
func gv(number: int) -> Variant:
	return value(StringName("variable_%d" % number))


## `gv[number] = new_value`.
func set_gv(number: int, new_value: Variant) -> void:
	set_value(StringName("variable_%d" % number), new_value)


## Line `line` of Studio's text file `file`, in the language shown: the key
## `dialogs.<file>.<line>` an imported game has, else Studio's text itself.
func ext_text(file: int, line: int) -> String:
	var texts: WgTextsService = _events().texts
	if texts == null:
		return ""
	var key := "dialogs.%d.%d" % [file, line]
	var shown := str(texts.label(key))
	return shown if shown != key else str(texts.label("{text:%d:%d}" % [file, line]))


## `text`, or the line of Studio's file it names (`"19, 168 …"`). Its
## colors (`\c[18]`) as the engine's (`[color=#…]`), Studio's palette's as
## the dialogue config has it; `\c[0]`, the text's own, ends one. One the
## palette has not is left out (logged once).
func _studio_text(text: String) -> String:
	var found := RegEx.create_from_string(TEXT_REFERENCE).search(text)
	if found != null:
		return ext_text(found.get_string(1).to_int(), found.get_string(3).to_int())
	var shown := ""
	var colored := false
	var from := 0
	for code: RegExMatch in RegEx.create_from_string("\\\\[cC]\\[([0-9]+)\\]").search_all(text):
		shown += text.substr(from, code.get_start() - from)
		from = code.get_end()
		if colored:
			shown += "[/color]"
		var color := _studio_color(code.get_string(1).to_int())
		colored = code.get_string(1).to_int() != 0 and not color.is_empty()
		if colored:
			shown += "[color=%s]" % color
		elif code.get_string(1).to_int() != 0:
			_unsupported("a color Studio's palette has not in a script's text")
	shown += text.substr(from)
	return shown + ("[/color]" if colored else "")


## Color `index` of Studio's palette, as the dialogue config has it
## (`#rrggbb`); "" without one.
func _studio_color(index: int) -> String:
	var events := _events()
	var dialogue: WgDialogueService = events.dialogue if events != null else null
	var colors: Array = dialogue.config().colors if dialogue != null else []
	return "#" + str(colors[index]).trim_prefix("#") if index >= 0 and index < colors.size() else ""


## Studio's trainers by the variable each goes in (0: none), their battle
## played once the script ends.
func _trainer_battle(ids: Dictionary, options: Dictionary) -> void:
	var run := _run()
	if run == null:
		_unsupported("a trainer battle in a route's step")
		return
	var disable := str(options.get("disable", "A"))
	var enable := str(options.get("enable", "B"))
	# As the reference: off at once, whatever the battle.
	if not disable.is_empty():
		run.set_local_switch(disable, false)
	for number: int in ids:
		set_gv(number, ids[number])
	game_temp.battle_can_lose = false
	var command := WgEventTrainerBattle.new()
	_StudioEvents.by_variables(command)
	command.music = StringName(str(options.get("bgm", "")))
	var won := run.local_switch(enable) if not enable.is_empty() else &""
	do_after(_play_trainer.bind(command, won))


## Plays the trainer battle `command` names, as the script left
## `game_temp`; `won`, the flag turned on if it is won. Switch 48
## (`BT_AI_CAN_WIN`) on as it starts: the ally fights on alone once the
## player's own are down, for this battle only; the switch is left as it is.
func _play_trainer(command: WgEventTrainerBattle, won: StringName) -> void:
	var run := _run()
	if run == null:
		return
	command.can_lose = game_temp.battle_can_lose
	command.ally_can_win = flag(ALLY_CAN_WIN)
	var result := await run.meet(command.rules(run))
	for number: int in _StudioEvents.TRAINER_VARIABLES:
		set_gv(number, 0)
	if result == &"won" and not won.is_empty():
		set_flag(won)
	_ended(run)


## The trainer `foe` describes (`BattleInfo.add_party`), its Pokémon
## `foe_party`'s, as a copy each battle: its picture the game's
## `graphics/battlers/` one, by its name in any case; its words Studio's
## lines if they name one.
func _described(foe: Dictionary, foe_party: Array) -> WgTrainer:
	if foe.get("trainer") is WgTrainer:
		return _copied(foe["trainer"], foe_party)
	var trainer := WgTrainer.new()
	trainer.name = str(foe.get("name", ""))
	trainer.title = str(foe.get("klass", ""))
	trainer.picture = _battler_picture(str(foe.get("battler", "")))
	for pokemon: Variant in foe_party:
		if _ready(pokemon) != null:
			trainer.party.append({"pokemon": _ready(pokemon)})
	var bag: Variant = foe.get("bag", {})
	for item: Variant in bag as Dictionary if bag is Dictionary else {}:
		trainer.bag[StringName(str(item))] = int(bag[item])
	trainer.money = int(foe.get("base_money", 1))
	trainer.ai = clampi(int(foe.get("ai_level", 1)), 0, 7)
	# The reference's victory is the trainer's, once the player lost.
	trainer.won_text = _studio_text(str(foe.get("defeat_text", "")))
	trainer.lost_text = _studio_text(str(foe.get("victory_text", "")))
	return trainer


## Studio's trainer `trainer` (`add_trainer`) with the Pokémon `foe_party`
## holds, each as the list holds it: a copy each battle.
static func _copied(trainer: WgTrainer, foe_party: Array) -> WgTrainer:
	var made := trainer.duplicate() as WgTrainer
	made.party = []
	for pokemon: Variant in foe_party:
		if _ready(pokemon) != null:
			made.party.append({"pokemon": _ready(pokemon)})
	made.bag = trainer.bag.duplicate()
	return made


## The game's `graphics/battlers/<name>.png`, else its name in lower case;
## null, logged once, if neither is there.
func _battler_picture(name: String) -> Texture2D:
	if name.is_empty():
		return null
	var paths := _Paths.new(false)
	for candidate: String in [name, name.to_lower()]:
		var path := paths.resolve(&"graphics", "battlers/%s.png" % candidate)
		if paths.exists(path):
			return paths.texture(path)
	_unsupported("a trainer's picture the game has not: battlers/%s" % name)
	return null


## Plays the battle `rules` describe (`setup_start_battle`), as the script
## left `game_temp`.
func _play_described(rules: Dictionary) -> void:
	var run := _run()
	if run == null:
		return
	rules["can_lose"] = game_temp.battle_can_lose
	await run.meet(rules)
	_ended(run)


## Plays the wild battle against `found`, as the script left `game_temp`.
func _play_wild(found: Dictionary) -> void:
	var run := _run()
	var wild: WgEncountersService = _events().encounters if run != null else null
	if wild == null:
		_unsupported("a wild battle (no encounters)")
		return
	wild.pending = found
	await run.meet({"can_lose": game_temp.battle_can_lose})
	_ended(run)


## Calls `game_temp.battle_proc` with how the list's battle ended, not if
## none was played; then forgets it, as the reference.
func _ended(run: _Run) -> void:
	var proc := game_temp.battle_proc
	game_temp.battle_proc = Callable()
	if ENDINGS.has(run.battle_result) and proc.is_valid():
		proc.call(ENDINGS[run.battle_result])


## `pokemon` as the engine's Pokémon if it is one; null otherwise.
static func _ready(pokemon: Variant) -> WgPokemon:
	if pokemon is _StudioPokemon:
		return (pokemon as _StudioPokemon).pokemon
	return pokemon as WgPokemon if pokemon is WgPokemon else null


## The species `id` names (a symbol or a national number), as its id;
## `id` itself if there is none.
func _species_id(id: Variant) -> StringName:
	var species: WgSpeciesService = _events().species
	var found: WgSpecies = species.of_number(id) if id is int and species != null else null
	return found.id if found != null else StringName(str(id))


## A battle as the reference's scripts describe it (`BattleInfo`).
class BattleInfo:
	extends RefCounted
	## Each side's parties, Studio's Pokémon each: the player's first
	## (`parties[0][0]`).
	var parties: Array = [[], []]
	## Its music; empty: the trainer's.
	var battle_bgm := ""
	## Studio's trainers: the first, the second, the friend, the third, the
	## second friend (0: none).
	var trainers: Array[int] = [0, 0, 0, 0, 0]
	## The level cap (step 11): 0, none.
	var max_level := 0
	## The foes described by hand (`add_party(1, …)`), in order.
	var foes: Array[Dictionary] = []
	## The game's battle script (step 11); below 0, none.
	var battle_id := -1

	## The reference's `add_party`: a party for side `bank`, the player's
	## (0) or the foe's (1). The foe's describes a trainer (step 11):
	## `name`, `klass`, `battler` (its picture's name in
	## `graphics/battlers/`), `bag` (`{item: count}`), `base_money` (its
	## money per level), `ai_level`, `victory_text` (said once it won) and
	## `defeat_text` (once it lost), each a line of Studio's files
	## (`"17, 225 …"`) or words.
	func add_party(
		bank: int,
		party: Array,
		name := "",
		klass := "",
		battler := "",
		bag: Variant = {},
		base_money := 1,
		ai_level := 1,
		victory_text := "",
		defeat_text := ""
	) -> void:
		(parties[bank] as Array).append(party)
		if bank != 1:
			return
		(
			foes
			. append(
				{
					"name": name,
					"klass": klass,
					"battler": battler,
					"bag": bag,
					"base_money": base_money,
					"ai_level": ai_level,
					"victory_text": victory_text,
					"defeat_text": defeat_text,
				}
			)
		)
