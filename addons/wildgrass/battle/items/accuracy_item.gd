## The items changing a move's chance to hit (feature 33), as the
## reference's, silently, never used up: Lax Incense and Bright Powder,
## the moves aimed at their holder × 0.9; Zoom Lens, its holder's moves
## × 1.2 on a target that has moved before it this turn.
extends WgItemEffect

## Lax Incense's and Bright Powder's factor.
const DODGING := 0.9
## Zoom Lens's factor.
const ZOOM := 1.2
## The item for the holder's own moves.
const ZOOM_LENS := &"zoom_lens"


func chance_of_hit_multiplier(user: WgBattler, target: WgBattler, _move: WgMove) -> float:
	if name != ZOOM_LENS:
		return DODGING if target == holder else 1.0
	if user != holder or target.attack_order < 0 or user.attack_order <= target.attack_order:
		return 1.0
	return ZOOM
