## Analytic (design 41, batch 38), as the reference's: the holder's moves
## have ×1.3 power when it moves last of the Pokémon standing this turn
## (`attack_order`).
extends WgAbilityEffect

const FACTOR := 1.3


func base_power_multiplier(
	user: WgBattler, _target: WgBattler, _move: WgMove, _power: int
) -> float:
	if user != holder or user.attack_order < 0:
		return 1.0
	for battler in current_battle.fighting():
		if battler.attack_order > user.attack_order:
			return 1.0
	return FACTOR
