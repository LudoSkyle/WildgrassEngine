## Gale Wings (feature 33, step 6d), as the reference's: the holder's
## Flying moves +1 priority while its HP is full.
extends WgAbilityEffect


func move_priority(user: WgBattler, move: WgMove, priority: int) -> int:
	if user == holder and move.type == &"flying" and holder.hp == holder.max_hp:
		return priority + 1
	return priority
