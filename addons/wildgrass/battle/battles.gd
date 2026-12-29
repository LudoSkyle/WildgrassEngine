# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## Battles (feature 33): makes them, knows the moves' procedures, and plays
## a wild one on the battle screen. `Wildgrass.battles`.
class_name WgBattlesService
extends RefCounted

## A battle was played to its end, with `result` (`won`, `lost`, `fled`,
## `caught`, `blown_away`, `foe_fled`), before the player is sent back.
signal ended(result: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Types := preload("res://addons/wildgrass/pokemon/types.gd")
const _Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const _BattleCap := preload("res://addons/wildgrass/battle/battle_cap.gd")
const _Failing := preload("res://addons/wildgrass/battle/procedures/failing.gd")
const _BaseProcedures := preload("res://addons/wildgrass/battle/base_procedures.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const _OwnEffects := preload("res://addons/wildgrass/battle/own_effects.gd")
const _Trainers := preload("res://addons/wildgrass/battle/trainers.gd")
const _AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")
const _BattleGrowth := preload("res://addons/wildgrass/battle/battle_growth.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")
const _BattleDefeat := preload("res://addons/wildgrass/battle/battle_defeat.gd")

## The engine's first move procedures by name (`base_procedures.gd`); the
## later ones are `more_procedures.gd`'s.
const PROCEDURES: Dictionary[StringName, GDScript] = _BaseProcedures.PROCEDURES

@warning_ignore("shadowed_global_identifier") var log: _Log
## The trainers the player fights (step 7): `register`, `add_source`,
## `find`, `ids`.
var trainers: _Trainers
## True from a battle's start to its end, its transition and the evolutions
## after included (`play()`): the map stands still meanwhile, as the
## reference's, which leaves the map for the battle.
var playing := false

## What a battle on the screen needs, given by the engine: the party, the
## music, the screens, the Pokémon maker (`Wildgrass.pokemon`), the player
## (`Wildgrass.trainer`), the maps (their battle background, the return
## point), the story (its flags and values), the bag (the Exp. Share, the
## money), the Pokédex, the events (the defeat's common event), the
## encounters and the quests (a Pokémon caught or beaten), the abilities
## (their names in the words: Trace), the hooks (the player's picture).
var party: WgPartyService
var audio: WgAudioService
var screens: WgScreensService
var maker: WgPokemonService
var player: WgTrainerService
var maps: WgMapsService
var story: WgStoryService
var bag: WgBagService
var pokedex: WgPokedexService
var events: WgEventsService
var encounters: WgEncountersService
var quests: WgQuestsService
var abilities: WgAbilitiesService
var hooks: WgHooksService
## The weather shown on the map, which a battle starts with (step 6b).
var weather: WgWeatherService
## The Nuzlocke mode, its rules on each battle played; null: none.
var nuzlocke: WgNuzlockeService
## The visit a wild battle belongs to; null: none.
var safari: WgSafariService

## Whether the player is asked to switch when a trainer's Pokémon fainted
## (step 7c): the `battle_style` option sets it.
var offers_switch := true
## The background the battles show over the map's, as an event chose it
## (step 9, `WgEventBattleBackground`); a warp forgets it, unless the
## `battle` config's `background_kept_condition` holds. Not saved, as the
## reference's.
var background: Texture2D

var _config: _ConfigRegistry
var _types: _Types
var _moves: _Moves
var _scripts: Dictionary[StringName, GDScript] = {}
var _made: Dictionary[StringName, WgMoveProcedure] = {}
var _warned: Dictionary[StringName, bool] = {}
var _item_uses: Dictionary[StringName, Dictionary] = {}
var _catch_rules: Dictionary[StringName, Callable] = {}
## The AI's weighings by procedure: `[{level, weighing}]`, the highest
## level first (step 7b).
var _ai_weighings: Dictionary[StringName, Array] = {}
## The effects of abilities, held items, a game's statuses and weathers,
## by kind (`ability`, `item`, `status`, `weather`) then symbol.
var _effects: Dictionary[StringName, Dictionary] = {
	&"ability": {}, &"item": {}, &"status": {}, &"weather": {}
}
## Draws each battle's seed.
var _rng := RandomNumberGenerator.new()
## Where the player's picture is read from.
var _paths: _Paths


func _init(
	logger: _Log, config: _ConfigRegistry, types: _Types, moves: _Moves, paths: _Paths
) -> void:
	log = logger
	trainers = _Trainers.new(paths, logger)
	_paths = paths
	_config = config
	_types = types
	_moves = moves
	for name: StringName in PROCEDURES:
		_scripts[name] = PROCEDURES[name]
	_Items.register(self)
	_Catch.register(self)
	_OwnEffects.register(self)
	_AiWeighing.register(self)
	preload("res://addons/wildgrass/battle/more_procedures.gd").register(self)


func config() -> WgBattleConfig:
	return _config.get_config(&"battle") as WgBattleConfig


## The Safari battles' rules (feature 53).
func safari_config() -> WgSafariConfig:
	return _config.get_config(&"safari") as WgSafariConfig


## The rules that change with the generation.
func rules() -> WgRulesConfig:
	return _config.get_config(&"rules") as WgRulesConfig


## A new battle of `setup`.
func create(setup: WgBattleSetup) -> WgBattle:
	return WgBattle.new(setup, config(), _types, _moves, self, log, rules())


## Makes `use` the battle use of the items of `kind` (step 4): `refusal`,
## `func(battle, battler, item) -> String`, a key or "" if it can be used on
## that battler; `use`, `func(battle, battler, item, move: int) -> bool`,
## true if it did something; `move` true if it asks a move first (PP);
## `active` true if it works on the Pokémon on the field, none asked (an X
## item). A game's wins over the engine's.
func add_item_use(kind: StringName, use: Dictionary) -> void:
	_item_uses[kind] = use


## The battle use of `kind`; {} if it has none.
func item_use_of(kind: StringName) -> Dictionary:
	return _item_uses.get(kind, {})


## Makes `rule` the balls' catch rule `name` (step 4): `func(battle, target,
## ball, rate: float) -> float`, the species' rate through the ball.
func add_catch_rule(name: StringName, rule: Callable) -> void:
	_catch_rules[name] = rule


func catch_rules() -> Dictionary[StringName, Callable]:
	return _catch_rules


## A caught Pokémon has somewhere to go: the party, else a box.
func has_room() -> bool:
	return party == null or party.can_receive()


## Seeds the battles' seeds: the same battles again.
func seed(value: int) -> void:
	_rng.seed = value


## A wild battle against `found`, an encounter's Pokémon (`{species, form,
## level, shiny_rate, gender, nature, held_item}`, `shiny` forcing it;
## `pokemon`, a Pokémon ready, fought instead, as a script's: it keeps
## what the battle did to it (HP, status, PP), as the reference's;
## `can_flee`, true, and `can_lose`, false, from the event that starts it;
## `foe_flees`, false, a foe running away as soon as it may;
## `battle_script`, none, the battle's own `WgBattleScript`); a double
## against it and the first of its `others` (step 8), a triple against it
## and the first two; a horde, its first three on the field and the others
## each coming as one falls; the trainers `wild_allies()` names beside the
## player in it, as many as the foes leave places for; `safari`, true
## in its zone (`Wildgrass.safari.in_zone()`), a Safari battle (feature 53), one
## against one, its `others` and the allies out of it, a visit with no ball
## left ending after it; played on the battle screen; its result (`won`, `lost`,
## `fled`, `foe_fled`…), or &"" if it could not be played.
## The engine's `Wildgrass.encounters.start`. The `battle` config's
## `no_escape_flag` keeps the player from running away; the battle clears it.
func start_wild(found: Dictionary) -> StringName:
	var made := _wild_pokemon(found)
	if made == null or party == null:
		log.warn(
			&"battle",
			"no wild battle against %s: no Pokémon made or no party" % found.get("species", "?")
		)
		return &""
	var foes: Array[WgPokemon] = [made]
	var in_zone := safari != null and safari.in_zone()
	var in_safari := bool(found.get("safari", in_zone))
	var others: Array = [] if in_safari else found.get("others", [])
	for each: Variant in others:
		var other := _wild_pokemon(each) if each is Dictionary else null
		if other != null:
			foes.append(other)
	var setup := WgBattleSetup.wild(party.all(), foes)
	setup.safari = in_safari
	setup.double = foes.size() > 1
	setup.triple = foes.size() > 2
	for ally: StringName in wild_allies():
		# Beside the player, as many as the foes leave places for.
		if ally.is_empty() or setup.allies.size() >= foes.size() - 1:
			continue
		if not _add_ally(setup, ally):
			log.warn(&"battle", "no ally in the wild: %s unknown or with no Pokémon" % ally)
	var flag := StringName(config().no_escape_flag)
	setup.can_flee = (
		bool(found.get("can_flee", true))
		and not (story != null and not flag.is_empty() and story.has(flag))
	)
	setup.can_lose = bool(found.get("can_lose", false))
	setup.foe_flees = bool(found.get("foe_flees", false))
	setup.battle_script = found.get("battle_script") as WgBattleScript
	experience_rules(setup)
	catch_rules_of(setup, found)
	var battle := create(setup)
	battle.seed_all(_rng.randi())
	var result := await play(battle)
	if story != null and not flag.is_empty():
		story.clear_flag(flag)
	var ready: Array = [found.get("pokemon")]
	for each: Variant in others:
		if each is Dictionary:
			ready.append((each as Dictionary).get("pokemon"))
	for battler: WgBattler in battle.sides[1]:
		if battler.pokemon in ready:
			battler.write_back()
	if in_zone and not result.is_empty():
		await safari.battled()
	return result


## A battle against the trainer `id` (step 7, `trainers`), its Pokémon
## made fresh, played on the battle screen; its result (`won`, `lost`), or
## &"" if it could not be played: an unknown trainer, one with no Pokémon,
## a party with none able to fight. A trainer whose `double` is on fights
## two at a time (step 8), one whose `triple` is on three at a time, one
## whose `rotation` is on in rotation (feature 46).
## `options`: `with` (none), a second trainer's id, the two fighting
## together, two at a time, each its own in its place (step 8); `third`
## (none), a third trainer's, the three together, three at a time; `ally`
## (none), a trainer's id fighting beside the player, two at a time, its
## Pokémon in the second place (step 8), or against a trainer of three, in
## the middle, the player's at the ends; `second_ally` (none), a second
## one beside them, three at a time, the player's, the ally's and its own
## Pokémon dealt in turn to the three places; `team` (the
## party's), the Pokémon fighting for the player, as a team the party
## screen chose; `can_lose` (false), losing then not sending the player back;
## `ally_can_win` (false), the ally fighting on alone once the player's
## own are down (`WgBattleSetup.ally_can_win`);
## `music` (none), its battle's music (`play`); `max_level` (0, none), the
## level cap (step 11): every Pokémon above it fights at it, the party's
## as copies, and no experience is gained. No running away, no ball;
## the money won (`battle.prize`) goes to the bag. `id`, `with`, `third`,
## `ally` and `second_ally` may each be a trainer described by hand (`WgTrainer`), in no
## `trainers` folder (step 11); `battle_script` (none), the battle's own
## script (`WgBattleScript`, step 11), else a new one of the last of its
## trainers (the foes', then the allies') that has one (`battle_script`),
## as the reference's; `rotation` (false), this battle fought in rotation
## (feature 46), whatever the trainer's own flag, unread beside another.
func start_trainer(id: Variant, options := {}) -> StringName:
	var ids: Array = [id]
	for key: String in ["with", "third"]:
		if not str(options.get(key, "")).is_empty():
			ids.append(options[key])
	var cap := int(options.get("max_level", 0))
	var team: Array = options.get("team", party.all() if party != null else [])
	if cap > 0:
		team = team.map(func(pokemon: WgPokemon) -> WgPokemon: return _BattleCap.copy(pokemon, cap))
	var setup := WgBattleSetup.wild(team, [])
	setup.kind = &"trainer"
	for index in ids.size():
		var trainer := _trainer_of(ids[index])
		var made: Array[WgPokemon] = []
		if trainer != null and maker != null:
			made = trainer.make_party(maker)
		if made.is_empty():
			setup.trainers.clear()
			break
		setup.trainers.append(trainer)
		setup.trainer_bags.append(trainer.bag.duplicate())
		for pokemon in made:
			_BattleCap.capped(pokemon, cap)
		setup.sides[1].append_array(made)
		for _at in made.size():
			setup.trainer_indexes[1].append(index)
	var able := setup.sides[0].any(
		func(pokemon: WgPokemon) -> bool: return not pokemon.is_egg() and pokemon.hp > 0
	)
	for key: String in ["ally", "second_ally"]:
		var ally_id: Variant = options.get(key, "")
		if not str(ally_id).is_empty():
			ids.append(ally_id)
			able = able and _add_ally(setup, ally_id, cap)
	if setup.trainers.is_empty() or not able:
		log.warn(
			&"battle",
			(
				"no battle against trainer %s: unknown, no Pokémon, or none able in the party"
				% " and ".join(PackedStringArray(ids.map(_trainer_name)))
			)
		)
		return &""
	var foes := setup.trainers.size()
	setup.triple = (
		foes == 3 or setup.allies.size() == 2 or (foes == 1 and setup.trainers[0].triple)
	)
	setup.double = ids.size() > 1 or setup.trainers[0].double
	_BattleRotation.set_up(setup, options, ids, log)
	setup.offers_switch = offers_switch
	setup.can_flee = false
	setup.can_lose = bool(options.get("can_lose", false))
	setup.ally_can_win = bool(options.get("ally_can_win", false))
	setup.battle_script = options.get("battle_script") as WgBattleScript
	var own_script: GDScript = null
	for trainer: WgTrainer in setup.trainers + setup.allies:
		own_script = trainer.battle_script if trainer.battle_script != null else own_script
	if setup.battle_script == null and own_script != null:
		setup.battle_script = own_script.new() as WgBattleScript
	experience_rules(setup)
	if cap > 0:
		setup.experience = false
	catch_rules_of(setup)
	var battle := create(setup)
	battle.seed_all(_rng.randi())
	return await play(battle, StringName(str(options.get("music", ""))))


## The trainer `id` names: itself if one described by hand, else the
## game's of that id; null if none.
func _trainer_of(id: Variant) -> WgTrainer:
	if id is WgTrainer:
		return id
	return trainers.find(StringName(str(id))) if trainers != null else null


## How the log names the trainer `id` names.
static func _trainer_name(id: Variant) -> String:
	return str((id as WgTrainer).name) if id is WgTrainer else str(id)


## The trainers who fight beside the player in the wild, as the `battle`
## config's `wild_ally_variable` and `wild_second_ally_variable` name them
## now: the first's id, the second's, each empty for none.
func wild_allies() -> Array[StringName]:
	var rules := config()
	var named: Array[StringName] = []
	for variable: String in [rules.wild_ally_variable, rules.wild_second_ally_variable]:
		# None named: no story, an unset value, 0.
		var value := int(story.value(StringName(variable))) if story != null else 0
		named.append(StringName(rules.wild_ally_format % value) if value > 0 else &"")
	return named


## Puts the trainer `id` names beside the player in `setup` (step 8): its
## Pokémon made fresh after the party's, at most at level `cap`, its bag a
## copy; false if it is unknown or has none.
func _add_ally(setup: WgBattleSetup, id: Variant, cap := 0) -> bool:
	var ally := _trainer_of(id)
	var made: Array[WgPokemon] = []
	if ally != null and maker != null:
		made = ally.make_party(maker)
	if made.is_empty():
		return false
	for pokemon in made:
		_BattleCap.capped(pokemon, cap)
	setup.allies.append(ally)
	setup.ally_bags.append(ally.bag.duplicate())
	var owners := setup.trainer_indexes[0]
	while owners.size() < setup.sides[0].size():
		owners.append(0)
	setup.sides[0].append_array(made)
	for _at in made.size():
		owners.append(setup.allies.size())
	return true


## The wild Pokémon an encounter's entry says (`{species, form, level,
## shiny_rate, gender, nature, held_item}`, `shiny` forcing it); null if
## none can be made.
func _wild_pokemon(found: Dictionary) -> WgPokemon:
	if found.get("pokemon") is WgPokemon:
		return found["pokemon"]
	if maker == null or not found.has("species"):
		return null
	var species := StringName(str(found["species"]))
	var options := {
		"form": maker.group_form(species, int(found.get("form", 0))),
		"gender": int(found.get("gender", WgPokemon.Gender.NONE))
	}
	for key: String in WgEncountersService.MAKER_OPTIONS:
		if found.has(key):
			options[key] = found[key]
	return maker.make(species, int(found.get("level", 1)), options)


## Sets `setup`'s experience rules (step 3): the `battle` config's flags, the
## formula of the `rules` config,
## the Exp. Share in the bag, the EV limits of the `pokemon` config, and
## whether a Pokémon would evolve now (the party's `evolution_of`).
func experience_rules(setup: WgBattleSetup) -> void:
	var settings := config()
	setup.experience = not _flag(settings.no_experience_flag)
	setup.scaled_experience = (rules().scaled_experience or _flag(settings.scaled_experience_flag))
	setup.hard_experience = _flag(settings.hard_experience_flag)
	setup.exp_share = (
		bag != null
		and not settings.exp_share_item.is_empty()
		and bool(bag.has(StringName(settings.exp_share_item)))
	)
	if party != null:
		var found := party
		setup.evolves = func(pokemon: WgPokemon) -> bool:
			return not found.evolution_of(pokemon).is_empty()
	if maker != null:
		var limits := maker.config()
		setup.ev_limits.assign([limits.max_ev, limits.max_ev_total])


## Sets what `setup`'s balls read (step 4): the player's name, the
## no-catch flag, a rod's encounter (`found`'s `tool`, a rod of the
## `encounters` config), the `battle` config's conditions (a cave, surfing,
## night), the Pokédex's count and its caught species.
func catch_rules_of(setup: WgBattleSetup, found := {}) -> void:
	var rules := config()
	setup.player = str(player.name) if player != null else ""
	setup.no_catch = _flag(rules.no_catch_flag)
	var tool := str(found.get("tool", ""))
	setup.fishing = (
		not tool.is_empty() and encounters != null and encounters.config().rod_bites.has(tool)
	)
	setup.in_cave = _holds(rules.cave_condition)
	setup.surfing = _holds(rules.surfing_condition)
	setup.night = _holds(rules.night_condition)
	if pokedex != null:
		setup.caught_count = pokedex.caught_count()
		var dex := pokedex
		setup.caught = func(species: StringName) -> bool: return dex.is_caught(species)


## A warp or a reload: the background an event chose is forgotten, unless
## the `battle` config's `background_kept_condition` holds.
func forget_background() -> void:
	if not _holds(config().background_kept_condition):
		background = null


func _holds(condition: String) -> bool:
	return story != null and not condition.is_empty() and story.check(condition)


## What the player loses on a defeat (step 3), taken from the bag
## (`battle_defeat.gd`).
func lose_money() -> int:
	return _BattleDefeat.lose_money(self)


## Where a defeat sends the player (step 3): `{map, cell}` from the `battle`
## config's return variables; empty if none is set (map 0 or unknown).
func return_point() -> Dictionary:
	return _BattleDefeat.return_point(self)


## Plays `battle` on the battle screen, behind its transition, to its end;
## its result. The `battle_start` sound plays first, on the map. The
## battle music plays from its start: a wild one's, the one an event chose,
## else the `audio` config's `wild_battle`; a trainer's (step 7c), `music`,
## else the trainer's, else `trainer_battle`. The map's music and ambience
## come back after. The foes knocked out count as defeated. A
## battle lost, unless it may be, costs money and sends the player to the
## return point (`battle_defeat.gd`), or with none heals the party where the
## player stands; one that may be lost leaves it as it is, as the
## reference. After a battle won or fled, who gained a level evolves. Its
## transition is the `battle` config's `transition_variable`'s, if it has
## one; the player's picture its own, else `player_picture()`'s; its
## background the one an event chose (`background`), else the map's. A
## trainer's first Pokémon comes without a ball while the `battle`
## config's `no_ball_flag` is on, which it clears.
func play(battle: WgBattle, music := &"") -> StringName:
	playing = true
	var result: StringName = await _play(battle, music)
	playing = false
	return result


func is_playing() -> bool:
	return playing


func _play(battle: WgBattle, music: StringName) -> StringName:
	if screens == null or str(screens.scene_path(&"battle")).is_empty():
		log.warn(&"battle", "no battle screen: the battle is not played")
		return &""
	if nuzlocke != null:
		nuzlocke.prepare(battle.setup)
	if audio != null:
		audio.play(&"battle_start")
		audio.memorize()
		var chosen: Dictionary = audio.battle_music if audio.battle_music is Dictionary else {}
		var trainer: WgTrainer = (
			battle.setup.trainers[0] if not battle.setup.trainers.is_empty() else null
		)
		if trainer != null:
			if music.is_empty():
				music = trainer.music
			if music.is_empty():
				audio.play(&"trainer_battle")
			else:
				audio.play_music(music)
		elif chosen.is_empty():
			audio.play(&"wild_battle")
		else:
			audio.play_music(
				StringName(str(chosen.get("name", ""))),
				float(chosen.get("volume", 1.0)),
				float(chosen.get("pitch", 1.0))
			)
	if not battle.setup.trainers.is_empty() and _flag(config().no_ball_flag):
		battle.setup.foe_without_ball = true
		story.clear_flag(StringName(config().no_ball_flag))
	var chosen_transition := config().transition_variable
	if not chosen_transition.is_empty():
		battle.setup.transition = int(_value(chosen_transition))
	if battle.setup.player_picture == null:
		battle.setup.player_picture = player_picture(battle)
	if battle.setup.substitute_front == null:
		battle.setup.substitute_front = _paths.texture(config().substitute_front)
	if battle.setup.substitute_back == null:
		battle.setup.substitute_back = _paths.texture(config().substitute_back)
	if battle.setup.safari and battle.setup.bait_picture == null:
		battle.setup.bait_picture = _paths.texture(safari_config().bait_picture)
	if battle.setup.safari and battle.setup.mud_picture == null:
		battle.setup.mud_picture = _paths.texture(safari_config().mud_picture)
	var transition: WgBattleTransition = null
	if not str(screens.scene_path(&"battle_transition")).is_empty():
		transition = screens.open(&"battle_transition", {"battle": battle}) as WgBattleTransition
	if transition != null and not transition.is_closed():
		await transition.run()
		# Freed as the game quits: nothing more, as the battle screen's.
		if transition.is_freed():
			return &""
	if battle.setup.player.is_empty() and player != null:
		battle.setup.player = str(player.name)
	var shown := _BattleScenery.fill(self, battle.setup)
	var point := return_point()
	var screen := (
		screens.open(
			&"battle",
			{
				"battle": battle,
				"background": shown,
				"player": str(player.name) if player != null else "",
				"lose_money": lose_money,
				"sent_away": not point.is_empty()
			}
		)
		as WgBattleScreen
	)
	if transition != null and not transition.is_closed():
		transition.close()
	if screen != null and not screen.is_closed():
		await screen.run()
		# Freed as the game quits: nothing more, the battle let go.
		if screen.is_freed():
			return &""
	_count_defeated(battle)
	if nuzlocke != null:
		nuzlocke.after(battle)
	if not battle.result.is_empty():
		_mark_result(battle.result)
		ended.emit(battle.result)
	if battle.prize > 0 and bag != null:
		bag.add_money(battle.prize)
	var blacked_out := battle.result == &"lost" and not battle.setup.can_lose
	# Before the player is sent back: what it was doing ends there (the ride
	# gets it off its bike).
	if blacked_out and hooks != null:
		hooks.run(&"blacked_out", [battle])
	if audio != null:
		audio.restore()
	if blacked_out and not point.is_empty():
		await _BattleDefeat.send_back(self, point)
	_BattleGrowth.finish(battle, party)
	# After a defeat none is able, healed after: none evolves. Over the
	# battle, as the reference's: from it to each evolution, then the map.
	await _evolve(battle)
	if screen != null and not screen.is_closed():
		screen.close()
	if blacked_out and point.is_empty():
		party.heal()
	return battle.result


## Each foe knocked out counts as defeated in the Pokédex and beaten for
## the quests; a foe caught, as beaten (step 4); each foe that fought, as
## seen.
func _count_defeated(battle: WgBattle) -> void:
	for foe: WgBattler in battle.sides[1]:
		# Seen once it fought, as the reference counts it for the quests.
		if foe == battle.caught or foe.last_battle_turn >= 0:
			_record(&"see_pokemon", foe.pokemon.species)
		if foe == battle.caught:
			_record(&"beat_pokemon", foe.pokemon.species)
		elif not foe.is_alive() and foe.last_battle_turn >= 0:
			if pokedex != null:
				pokedex.defeat(foe.pokemon.species)
			_record(&"beat_pokemon", foe.pokemon.species)


## Turns on the `battle` config's flag for `result` and off the others
## listed: a list branches on how the battle ended.
func _mark_result(result: StringName) -> void:
	if story == null:
		return
	var flags := config().result_flags
	for flag: String in flags.values():
		story.clear_flag(StringName(flag))
	var marked := str(flags.get(str(result), ""))
	if not marked.is_empty():
		story.set_flag(StringName(marked))


## Counts `target` (a species, or the Pokémon) toward the quests.
func _record(kind: StringName, target: Variant) -> void:
	if quests != null:
		quests.record(kind, target)


## The Pokédex is open: its config's `condition` holds (feature 13). A
## caught Pokémon's entry shows then.
func dex_shows() -> bool:
	if pokedex == null:
		return false
	var condition := pokedex.config().condition
	return condition.is_empty() or story != null and story.check(condition)


## Keeps the Pokémon `battle` caught (step 4), its battle written back: what
## its ball does (its data's `caught_friendship`, `caught_heal`), its ball,
## when and at what level it was caught; then the party receives it, else a
## box (`Wildgrass.party.receive`: `{where, box}`). Counted for the quests.
func keep_caught(battle: WgBattle) -> Dictionary:
	if battle.caught == null or party == null:
		return {"where": &"none", "box": -1}
	var pokemon := battle.caught.pokemon
	var ball := battle.caught_ball
	if ball != null:
		pokemon.ball = ball.id
		if ball.data.has("caught_friendship"):
			pokemon.friendship = int(ball.data["caught_friendship"])
		if bool(ball.data.get("caught_heal", false)):
			pokemon.heal()
	pokemon.caught_at = (
		int(maker.now.call()) if maker != null else int(Time.get_unix_time_from_system())
	)
	pokemon.caught_level = pokemon.level
	var kept := party.receive(pokemon)
	# The Pokémon itself: a quest may ask for its level, its nature, its types.
	_record(&"catch_pokemon", pokemon)
	return kept


## Each Pokémon that gained a level in `battle`, or whose count may make it
## evolve, and is able evolves if it can, as the reference's: after a
## battle won or fled (feature 29's screen, over the battle's, which
## closes with the last).
func _evolve(battle: WgBattle) -> void:
	if party == null:
		return
	for pokemon in battle.leveled:
		if not pokemon.is_alive() or not party.all().has(pokemon):
			continue
		var evolution: Dictionary = party.evolution_of(pokemon)
		if not evolution.is_empty():
			await party.evolve(pokemon, evolution)


func _flag(name: String) -> bool:
	return story != null and not name.is_empty() and bool(story.has(StringName(name)))


## The player's picture from behind for `battle`, read as it starts: the
## `battle` config's `player_picture`, passed through the
## `battle_player_picture` hook (`(picture, battle) -> picture`), as the
## player's look may have changed since. Null: none.
func player_picture(battle: WgBattle) -> Texture2D:
	var picture := _paths.texture(config().player_picture)
	return hooks.filter(&"battle_player_picture", picture, [battle]) as Texture2D


func _value(name: String) -> Variant:
	if story == null or name.is_empty():
		return 0
	var found: Variant = story.value(StringName(name))
	return found if found != null else 0


## Makes `script` (a `WgMoveProcedure`) the procedure of that name; a game's
## wins over the engine's.
func register_procedure(name: StringName, script: GDScript) -> void:
	_scripts[name] = script
	_made.erase(name)


## True if the engine has the procedure `name` (empty: `basic`): the AI
## never picks a move without its own (step 7b).
func has_procedure(name: StringName) -> bool:
	return name.is_empty() or _scripts.has(name)


## Makes `weighing` how the AI weighs a move of procedure `procedure` from
## AI level `level` (step 7b, `ai_weighing.gd`): `{weigh, effectiveness,
## power, always}`, `weigh` being `func(battle, move, user, target) ->
## float`. Another of the same level is replaced; an empty one takes it
## away.
func register_ai_weighing(procedure: StringName, weighing: Dictionary, level: int) -> void:
	var known: Array = _ai_weighings.get(procedure, [])
	var entries := known.filter(func(entry: Dictionary) -> bool: return entry["level"] != level)
	if not weighing.is_empty():
		entries.append({"level": level, "weighing": weighing})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["level"] > b["level"])
	_ai_weighings[procedure] = entries


## The weighing of procedure `procedure` at AI level `level`: the one of
## the highest level not above it; empty, the default.
func ai_weighing_of(procedure: StringName, level: int) -> Dictionary:
	for entry: Dictionary in _ai_weighings.get(procedure, []):
		if entry["level"] <= level:
			return entry["weighing"]
	return {}


## Makes `script` the effect of an ability (`kind` `ability`, a
## `WgAbilityEffect`), a held item (`item`, a `WgItemEffect`), a status or
## a weather (`status`, `weather`, a `WgBattleEffect`) of that symbol; a
## game's wins over the engine's. Another `kind` is logged, and does nothing.
func register_effect(kind: StringName, symbol: StringName, script: GDScript) -> void:
	if not _effects.has(kind):
		log.warn(
			&"battle",
			"no effects of kind '%s' (%s): '%s' not registered" % [kind, _effects.keys(), symbol]
		)
		return
	_effects[kind][symbol] = script


## The effect of an ability or a held item (`kind` `ability` or `item`);
## null if none: it does nothing in battle, as the reference's. That of a
## `status` or a `weather`: a game's only, null for the engine's own.
func effect_script(kind: StringName, symbol: StringName) -> GDScript:
	var known: Dictionary = _effects.get(kind, {})
	return known.get(symbol) as GDScript


## `move`'s procedure. One the engine does not have is logged once: with
## power, the move hits as `basic`; without, it fails. The reference does
## nothing, silently.
func procedure_for(move: WgMove) -> WgMoveProcedure:
	var name := move.effect if not move.effect.is_empty() else &"basic"
	if not _scripts.has(name):
		if not _warned.has(name):
			_warned[name] = true
			log.warn(
				&"battle",
				(
					"no move procedure '%s' yet (%s): %s"
					% [name, move.id, "it hits as basic" if move.power > 0 else "it fails"]
				)
			)
		name = &"basic" if move.power > 0 else &"failing"
		if name == &"failing" and not _made.has(name):
			_made[name] = _Failing.new()
	if not _made.has(name):
		_made[name] = _scripts[name].new()
	_made[name].own_statuses = _effects[&"status"]
	return _made[name]
