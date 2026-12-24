## Gale Wings (feature 33, step 6d), as the reference's: the holder's
## Flying moves +1 priority while its HP is full (always, with the
## `rules` config's `gale_wings_full_hp` off).
extends WgAbilityEffect


func move_priority(user: WgBattler, move: WgMove, priority: int) -> int:
	if user != holder or move.type != &"flying":
		return priority
	if holder.hp < holder.max_hp and current_battle.rules.gale_wings_full_hp:
		return priority
	return priority + 1
