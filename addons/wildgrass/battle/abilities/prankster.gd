## Prankster (feature 33, step 6e), as the reference's: the holder's status
## moves +1 priority; they don't affect a Dark type of the other side
## ("It doesn't affect {pokemon}...", `move_procedure.gd`), with no banner.
extends WgAbilityEffect


func move_priority(user: WgBattler, move: WgMove, priority: int) -> int:
	if user == holder and move.category == WgMove.Category.STATUS:
		return priority + 1
	return priority
