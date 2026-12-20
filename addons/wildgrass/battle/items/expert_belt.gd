## Expert Belt (feature 33), as the reference's: its holder's moves × 1.2
## on a target they hit super effectively (`mod3_multiplier`, the damage's
## last), silently, never used up.
extends WgItemEffect

## The damage, times this.
const FACTOR := 1.2


func mod3_multiplier(
	user: WgBattler, _target: WgBattler, _move: WgMove, effectiveness: float
) -> float:
	return FACTOR if user == holder and effectiveness > 1.0 else 1.0
