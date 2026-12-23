## Marvel Scale (feature 33, step 6c), as the reference's: with a status,
## the holder's Defense ×1.5 against a move, unless its user breaks the
## mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func defense_multiplier(
	user: WgBattler, target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	if target != holder or stat != &"defense" or holder.status.is_empty():
		return 1.0
	if _BattleAbilities.breaks_the_mold(current_battle, user, holder):
		return 1.0
	return 1.5
