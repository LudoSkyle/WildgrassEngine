## Compound Eyes (feature 33, step 6e), as the reference's: the chance the
## holder's moves reach × 1.3, with no banner.
extends WgAbilityEffect


func chance_of_hit_multiplier(user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return 1.3 if user == holder else 1.0
