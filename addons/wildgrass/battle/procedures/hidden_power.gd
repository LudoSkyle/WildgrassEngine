## `hidden_power` (feature 33): `basic`, of the type its user's IVs make, as
## the reference's: the lowest bit of each IV, HP first, Special Defense
## last, picks one of `TYPES`. Its power stays the move's own. The move
## played is a copy of it with that type (`played_move()`), which no effect
## changes (`type_kept`): the reference gives it that type alone.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Its types, in the reference's order.
const TYPES: Array[StringName] = [
	&"fighting",
	&"flying",
	&"poison",
	&"ground",
	&"rock",
	&"bug",
	&"ghost",
	&"steel",
	&"fire",
	&"water",
	&"grass",
	&"electric",
	&"psychic",
	&"ice",
	&"dragon",
	&"dark",
]


## The type `ivs` (`{stat: value}`) make: bit `n` is the lowest bit of the
## `n`th of `WgPokemon.STATS`.
static func type_of(ivs: Dictionary) -> StringName:
	var bits := 0
	for at in WgPokemon.STATS.size():
		bits += (int(ivs.get(WgPokemon.STATS[at], 0)) & 1) << at
	return TYPES[bits * (TYPES.size() - 1) / 63]


func _init() -> void:
	type_kept = true


func played_move(_battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var played := move.duplicate() as WgMove
	played.type = type_of(user.pokemon.ivs)
	return played
