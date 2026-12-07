## Sap Sipper (feature 33, step 6c), as the reference's: a Grass move from
## another, status moves too but Aromatherapy, doesn't reach the holder:
## its banner, then a stage of Attack, with its words. Unless the move's
## user breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or user == holder or move.type != &"grass" or move.id == &"aromatherapy":
		return false
	if _BattleAbilities.breaks_the_mold(battle, user):
		return false
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"attack", 1, holder, move)
	return true
