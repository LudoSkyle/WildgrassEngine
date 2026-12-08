## Sheer Force (feature 33, step 6e''a), the main games': the holder's
## moves with an added effect it takes off (`has_added_effect()` of the
## move's procedure, which then gives none of its statuses or stages) ×
## 1.3, no banner. The reference boosts them on the holder too, and keeps
## every added effect off once one move was boosted.
extends WgAbilityEffect


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	var battle := current_battle
	if user != holder or battle == null:
		return 1.0
	return 1.3 if battle.procedures.procedure_for(move).has_added_effect(user, move) else 1.0
