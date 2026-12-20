## Battery (design 41, batch 32): it reaches allies (`reaches_allies()`),
## and its allies' special moves hit with 1.3 times the Special Attack;
## its holder's own and a foe's are left alone.
extends WgAbilityEffect

const FACTOR := 1.3


func attack_multiplier(
	user: WgBattler, _target: WgBattler, move: WgMove, _stat: StringName
) -> float:
	if user == holder or user.side != holder.side or move.category != WgMove.Category.SPECIAL:
		return 1.0
	return FACTOR


func reaches_allies() -> bool:
	return true
