## Power Spot and Steely Spirit: they reach allies (`reaches_allies()`), no
## banner:
## - Power Spot: its allies' moves × 1.3, its holder's own left alone, as the
##   main games (the reference: × 1.2, its holder's too);
## - Steely Spirit: its side's Steel moves × 1.5, its holder's too, as the
##   reference's.
## Several on a side add up, each asked.
extends WgAbilityEffect


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	if user.side != holder.side:
		return 1.0
	if name == &"power_spot":
		return 1.3 if user != holder else 1.0
	return 1.5 if move.type == &"steel" else 1.0


func reaches_allies() -> bool:
	return true
