## Triage (design 41, batch 38), as the reference's: the holder's healing
## moves (`heal`) +3 priority.
extends WgAbilityEffect

const BOOST := 3


func move_priority(user: WgBattler, move: WgMove, priority: int) -> int:
	if user == holder and move.has_flag(&"heal"):
		return priority + BOOST
	return priority
