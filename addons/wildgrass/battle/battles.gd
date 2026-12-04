## Battles (feature 33): makes them, knows the moves' procedures, and plays
## a wild one on the battle screen. `Wildgrass.battles`.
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
## (`Wildgrass.trainer`), the maps (their battle background), the story
## (the flag that keeps the player from running away).
var party: Object
var audio: Object
var screens: Object
var maker: Object
var trainer: Object
var maps: Object
var story: Object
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
	var battle := create(setup)
	battle.seed_all(_rng.randi())
	var result := await play(battle)
	if story != null and not flag.is_empty():
		story.call(&"clear_flag", flag)
	return result


## Plays `battle` on the battle screen, behind its transition, to its end;
## its result. The battle music (the one an event chose, else the `audio`
## config's `wild_battle`) plays from its start; the map's music and
## ambience come back after. A battle lost, unless it may be, heals the
## party where the player stands (the trip back to the centre is step 3);
## one that may be lost leaves it as it is, as the reference.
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
	var given := screen_services.duplicate()
	given.merge({"battle": battle, "background": background, "player": str(trainer.get(&"name")) if trainer != null else ""}, true)
	var screen: WgScreen = screens.call(&"open", &"battle", given)
	if transition != null and not transition.is_closed():
		transition.close()
	if screen != null and not screen.is_closed():
		await screen.call(&"run")
		if not screen.is_closed():
			screen.close()
	if battle.result == &"lost" and not battle.setup.can_lose:
		party.call(&"heal")
	if audio != null:
		audio.call(&"restore")
	return battle.result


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
