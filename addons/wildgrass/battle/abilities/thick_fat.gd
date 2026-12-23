## Thick Fat (feature 33, step 6c), as the reference's: Fire and Ice moves
## on the holder at ×0.5 power, unless their user breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func base_power_multiplier(user: WgBattler, target: WgBattler, move: WgMove, _power: int) -> float:
	if target != holder or move.type not in [&"fire", &"ice"]:
		return 1.0
	if _BattleAbilities.breaks_the_mold(current_battle, user, holder):
		return 1.0
	return 0.5
