## Strong Jaw and Tinted Lens (feature 33, step 6e''a), as the
## reference's, the damage's last modifier (`mod3_multiplier`), no banner:
## - Strong Jaw: the holder's biting moves × 1.5 (the main games: their
##   power);
## - Tinted Lens: the holder's moves that are not very effective × 2.
extends WgAbilityEffect


func mod3_multiplier(
	user: WgBattler, _target: WgBattler, move: WgMove, effectiveness: float
) -> float:
	if user != holder:
		return 1.0
	match name:
		&"strong_jaw":
			if move.has_flag(&"bite"):
				return 1.5
		&"tinted_lens":
			if effectiveness > 0.0 and effectiveness < 1.0:
				return 2.0
	return 1.0
