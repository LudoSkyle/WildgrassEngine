## Battles (feature 33): makes them, and knows the moves' procedures.
## `Wildgrass.battles`.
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

var _config: _ConfigRegistry
var _types: _Types
var _moves: _Moves
var _scripts: Dictionary[StringName, Script] = {}
var _made: Dictionary[StringName, WgMoveProcedure] = {}
var _warned: Dictionary[StringName, bool] = {}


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
