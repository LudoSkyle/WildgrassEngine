## Battles (feature 33): makes them, knows the moves' procedures, and plays
## a wild one on the battle screen. `Wildgrass.battles`.
class_name WgBattlesService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Types := preload("res://addons/wildgrass/pokemon/types.gd")
const _Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const _Basic := preload("res://addons/wildgrass/battle/procedures/basic.gd")
const _Failing := preload("res://addons/wildgrass/battle/procedures/failing.gd")
const _StatusStat := preload("res://addons/wildgrass/battle/move_procedure.gd")

## The engine's procedures, by name.
const PROCEDURES := {
	&"basic": _Basic,
	&"stat": _StatusStat,
	&"status": _StatusStat,
	&"self_stat": preload("res://addons/wildgrass/battle/procedures/self_stat.gd"),
	&"self_status": preload("res://addons/wildgrass/battle/procedures/self_status.gd"),
	&"struggle": preload("res://addons/wildgrass/battle/procedures/struggle.gd"),
}

@warning_ignore("shadowed_global_identifier")
var log: _Log

## What a battle on the screen needs, given by the engine: the party, the
## music, the screens, the Pokémon maker (`Wildgrass.pokemon`), the player
## (`Wildgrass.trainer`), the maps (their battle background, the return
## point), the story (its flags and values), the bag (the Exp. Share, the
## money), the Pokédex, the events (the defeat's common event) and the
## encounters.
var party: Object
var audio: Object
var screens: Object
var maker: Object
var trainer: Object
var maps: Object
var story: Object
var bag: Object
var pokedex: Object
var events: Object
var encounters: Object
## The services the battle screen and the party screen over it are given
## (`texts`, `dialogue`, `moves`, `types`…); missing ones are the engine's.
var screen_services := {}

var _config: _ConfigRegistry
var _types: _Types
var _moves: _Moves
var _scripts: Dictionary[StringName, Script] = {}
var _made: Dictionary[StringName, WgMoveProcedure] = {}
var _warned: Dictionary[StringName, bool] = {}
## Draws each battle's seed.
var _rng := RandomNumberGenerator.new()


func _init(logger: _Log, config: _ConfigRegistry, types: _Types, moves: _Moves) -> void:
	log = logger
	_config = config
	_types = types
	_moves = moves
	for name: StringName in PROCEDURES:
		_scripts[name] = PROCEDURES[name]


func config() -> WgBattleConfig:
	return _config.get_config(&"battle") as WgBattleConfig


## A new battle of `setup`.
func create(setup: WgBattleSetup) -> WgBattle:
	return WgBattle.new(setup, config(), _types, _moves, self, log)


## Seeds the battles' seeds: the same battles again.
func seed(value: int) -> void:
	_rng.seed = value


## A wild battle against `found`, an encounter's Pokémon (`{species, form,
## level, shiny, gender, nature}`; `can_flee`, true, and `can_lose`, false,
## from the event that starts it), played on the battle screen; its result
## (`won`, `lost`, `fled`), or &"" if it could not be played. The engine's
## `Wildgrass.encounters.start`. The `battle` config's `no_escape_flag`
## keeps the player from running away; the battle clears it.
func start_wild(found: Dictionary) -> StringName:
	var made: WgPokemon = null
	if maker != null and found.has("species"):
		var options := {"form": int(found.get("form", 0)), "shiny": bool(found.get("shiny", false)), "gender": int(found.get("gender", WgPokemon.Gender.NONE))}
		if found.has("nature"):
			options["nature"] = found["nature"]
		made = maker.call(&"make", StringName(str(found["species"])), int(found.get("level", 1)), options)
	if made == null or party == null:
		log.warn(&"battle", "no wild battle against %s: no Pokémon made or no party" % found.get("species", "?"))
		return &""
	var setup := WgBattleSetup.wild(party.call(&"all"), [made])
	var flag := StringName(config().no_escape_flag)
	setup.can_flee = bool(found.get("can_flee", true)) and not (story != null and not flag.is_empty() and story.call(&"has", flag))
	setup.can_lose = bool(found.get("can_lose", false))
	experience_rules(setup)
	var battle := create(setup)
	battle.seed_all(_rng.randi())
	var result := await play(battle)
	if story != null and not flag.is_empty():
		story.call(&"clear_flag", flag)
	return result


## Sets `setup`'s experience rules (step 3): the `battle` config's flags,
## the Exp. Share in the bag, the EV limits of the `pokemon` config, and
## whether a Pokémon would evolve now (the party's `evolution_of`).
func experience_rules(setup: WgBattleSetup) -> void:
	var rules := config()
	setup.experience = not _flag(rules.no_experience_flag)
	setup.scaled_experience = _flag(rules.scaled_experience_flag)
	setup.hard_experience = _flag(rules.hard_experience_flag)
	setup.exp_share = bag != null and not rules.exp_share_item.is_empty() and bool(bag.call(&"has", StringName(rules.exp_share_item)))
	if party != null:
		var found := party
		setup.evolves = func(pokemon: WgPokemon) -> bool: return not (found.call(&"evolution_of", pokemon) as Dictionary).is_empty()
	var limits: Variant = maker.call(&"config") if maker != null and maker.has_method(&"config") else null
	if limits is WgPokemonConfig:
		setup.ev_limits.assign([limits.max_ev, limits.max_ev_total])


## What the player loses on a defeat (step 3): the `battle` config's
## `payout` for their badges times the party's highest level, at most the
## money they hold, taken from the bag. The reference takes the level of
## the Pokémon last on the field; the main games, the highest.
func lose_money() -> int:
	var rules := config()
	var badges := maxi(int(_value(rules.badges_variable)), 0)
	var rate: int = rules.payout[mini(badges, rules.payout.size() - 1)]
	var highest := 0
	for pokemon: WgPokemon in party.call(&"all") if party != null else []:
		if not pokemon.is_egg():
			highest = maxi(highest, pokemon.level)
	var held: int = int(bag.get(&"money")) if bag != null else 0
	var lost := clampi(rate * highest, 0, held)
	if bag != null and lost > 0:
		bag.call(&"spend", lost)
	return lost


## Where a defeat sends the player (step 3): `{map, cell}` from the `battle`
## config's return variables; empty if none is set (map 0 or unknown).
func return_point() -> Dictionary:
	var rules := config()
	if maps == null or rules.return_map_variable.is_empty():
		return {}
	var number := int(_value(rules.return_map_variable))
	if number <= 0:
		return {}
	var map: StringName = maps.call(&"map_of_number", number)
	if map.is_empty():
		log.warn(&"battle", "no map numbered %d to go back to after a defeat: give it in the map config's numbers" % number)
		return {}
	return {"map": map, "cell": Vector2i(int(_value(rules.return_x_variable)), int(_value(rules.return_y_variable)))}


## Plays `battle` on the battle screen, behind its transition, to its end;
## its result. The battle music (the one an event chose, else the `audio`
## config's `wild_battle`) plays from its start; the map's music and
## ambience come back after. The foes knocked out count as defeated. A
## battle lost, unless it may be, costs money and sends the player to the
## return point (`_send_back()`), or with none heals the party where the
## player stands; one that may be lost leaves it as it is, as the
## reference. After a battle won or fled, who gained a level evolves.
func play(battle: WgBattle) -> StringName:
	if screens == null or str(screens.call(&"scene_path", &"battle")).is_empty():
		log.warn(&"battle", "no battle screen: the battle is not played")
		return &""
	if audio != null:
		audio.call(&"memorize")
		var chosen: Dictionary = audio.get(&"battle_music") if audio.get(&"battle_music") is Dictionary else {}
		if chosen.is_empty():
			audio.call(&"play", &"wild_battle")
		else:
			audio.call(&"play_music", StringName(str(chosen.get("name", ""))), float(chosen.get("volume", 1.0)), float(chosen.get("pitch", 1.0)))
	var transition: WgScreen = null
	if not str(screens.call(&"scene_path", &"battle_transition")).is_empty():
		transition = screens.call(&"open", &"battle_transition", {})
	if transition != null and not transition.is_closed():
		await transition.call(&"run")
	var current: Variant = maps.get(&"current") if maps != null else null
	var background: Texture2D = current.battle_background if current is WgMap else null
	var point := return_point()
	var given := screen_services.duplicate()
	given.merge({"battle": battle, "background": background, "player": str(trainer.get(&"name")) if trainer != null else "",
		"lose_money": lose_money, "sent_away": not point.is_empty()}, true)
	var screen: WgScreen = screens.call(&"open", &"battle", given)
	if transition != null and not transition.is_closed():
		transition.close()
	if screen != null and not screen.is_closed():
		await screen.call(&"run")
	_count_defeated(battle)
	var blacked_out := battle.result == &"lost" and not battle.setup.can_lose
	if audio != null:
		audio.call(&"restore")
	if blacked_out and not point.is_empty():
		await _send_back(point)
	if screen != null and not screen.is_closed():
		screen.close()
	if blacked_out and point.is_empty():
		party.call(&"heal")
	else:
		# After a defeat none is able: none evolves.
		await _evolve(battle)
	return battle.result


## Each foe knocked out counts as defeated in the Pokédex.
func _count_defeated(battle: WgBattle) -> void:
	if pokedex == null:
		return
	for foe: WgBattler in battle.sides[1]:
		if not foe.is_alive() and foe.last_battle_turn >= 0:
			pokedex.call(&"defeat", foe.pokemon.species)


## A defeat sends the player to `point`, facing up, under the battle
## screen still black; the wild encounters' countdowns are drawn again; the
## `defeat_common_event` starts (it heals the party, as the reference's).
## The event list that started the battle stops: the reference's goes on,
## its event forgotten, where the player was sent.
func _send_back(point: Dictionary) -> void:
	var running: Object = events.get(&"main") if events != null else null
	if running != null and running.call(&"is_running"):
		running.call(&"finish")
	await maps.call(&"transfer", point["map"], point["cell"], Vector2i.UP, &"none", 0.0)
	if encounters != null:
		encounters.call(&"redraw")
	var common := config().defeat_common_event
	if events != null and common > 0:
		events.call(&"start_common", common)


## Each Pokémon that gained a level in `battle` and is able evolves if it
## can, as the reference's: after a battle won or fled (feature 29's
## screen, over the map).
func _evolve(battle: WgBattle) -> void:
	if party == null:
		return
	for pokemon in battle.leveled:
		if not pokemon.is_alive() or not party.call(&"all").has(pokemon):
			continue
		var evolution: Dictionary = party.call(&"evolution_of", pokemon)
		if not evolution.is_empty():
			await party.call(&"evolve", pokemon, evolution)


func _flag(name: String) -> bool:
	return story != null and not name.is_empty() and bool(story.call(&"has", StringName(name)))


func _value(name: String) -> Variant:
	if story == null or name.is_empty():
		return 0
	var found: Variant = story.call(&"value", StringName(name))
	return found if found != null else 0


## Makes `script` (a `WgMoveProcedure`) the procedure of that name; a game's
## wins over the engine's.
func register_procedure(name: StringName, script: Script) -> void:
	_scripts[name] = script
	_made.erase(name)


## `move`'s procedure. One the engine does not have is logged once: with
## power, the move hits as `basic`; without, it fails. The reference does
## nothing, silently.
func procedure_for(move: WgMove) -> WgMoveProcedure:
	var name := move.effect if not move.effect.is_empty() else &"basic"
	if not _scripts.has(name):
		if not _warned.has(name):
			_warned[name] = true
			log.warn(&"battle", "no move procedure '%s' yet (%s): %s" % [name, move.id, "it hits as basic" if move.power > 0 else "it fails"])
		name = &"basic" if move.power > 0 else &"failing"
		if name == &"failing" and not _made.has(name):
			_made[name] = _Failing.new()
	if not _made.has(name):
		_made[name] = _scripts[name].new()
	return _made[name]
