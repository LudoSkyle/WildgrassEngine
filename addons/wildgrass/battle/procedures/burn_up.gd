## `burn_up` (design 41, batch 10): `basic`; "But it failed!" from a user
## not of its type (Fire), looked at as it is used, before Protean turns
## it; its blow then burns that type out of its user, "{pokemon} burned
## itself out!" (59:1856), as the reference's: a type added after its own
## stays, a user of that type alone is left typeless. Leaving the field,
## its types come back (`enter()` of `battle_field.gd`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## The played move's mark: its user lacked the type as it used it.
const LACKING := &"wg_lacking_type"


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var played := super(battle, user, move)
	if user.has_type(move.type):
		return played
	played = played.duplicate() as WgMove
	played.set_meta(LACKING, true)
	return played


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return super(battle, user, move) and not move.has_meta(LACKING)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var added := user.added_type
	var kept: Array[StringName] = []
	for type in user.types:
		if type != move.type and type != added:
			kept.append(type)
	user.set_types(kept)
	if added != move.type:
		user.add_type(added)
	battle.say("wg.battle.burned_out", {"pokemon": user.name()}, user)
	return true
