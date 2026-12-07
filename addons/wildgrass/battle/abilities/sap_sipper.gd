## Sap Sipper (feature 33, step 6c) and Storm Drain (step 6d), as the
## reference's: a move of its type (`TAKEN`) from another, status moves
## too but Aromatherapy, doesn't reach the holder: its banner, then a
## stage of its stat, with its words. Unless the move's user breaks the
## mold. Storm Drain takes Water status moves too, as the main games (the
## reference, damaging moves only).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The type each takes, and the stat it raises.
const TAKEN: Dictionary[StringName, Array] = {
	&"sap_sipper": [&"grass", &"attack"],
	&"storm_drain": [&"water", &"special_attack"],
}


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	var taken: Array = TAKEN.get(name, [&"", &""])
	if target != holder or user == holder or move.type != taken[0] or move.id == &"aromatherapy":
		return false
	if _BattleAbilities.breaks_the_mold(battle, user):
		return false
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, taken[1], 1, holder, move)
	return true
