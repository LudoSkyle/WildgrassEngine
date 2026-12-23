## Friend Guard (design 41, batch 32), as the reference's: it reaches
## allies (`reaches_allies()`), and a move on its side's Pokémon, its
## holder too, has ×0.75 power, unless its user breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

const FACTOR := 0.75


func base_power_multiplier(user: WgBattler, target: WgBattler, _move: WgMove, _power: int) -> float:
	if target.side != holder.side or _BattleAbilities.breaks_the_mold(current_battle, user, holder):
		return 1.0
	return FACTOR


func reaches_allies() -> bool:
	return true
