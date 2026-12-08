## Wide Lens (feature 33, step 6f), as the reference's: the holder's moves'
## chance to hit × 1.1; a move that can't miss doesn't ask.
extends WgItemEffect

## The chance to hit, times this.
const FACTOR := 1.1


func chance_of_hit_multiplier(user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return FACTOR if user == holder else 1.0
