## Bide's (design 41, batch 14), as the reference's: a forced move for
## three turns in all, its turns waiting while its holder is asleep, frozen
## or flinched; it gathers the HP its holder loses to moves from its first
## turn on (`stored()`) and lets them out at its last (`unleashing()`).
extends "res://addons/wildgrass/battle/effects/forced_move.gd"

## The blows its holder took before it, left out.
var _before := 0


func _init(forced: WgMove, user: WgBattler, aimed: WgBattler, turns: int) -> void:
	super(forced, aimed, turns)
	pauses = true
	_before = user.damage_taken.size()


## The HP its holder lost to moves since it began.
func stored() -> int:
	var lost := 0
	for index in range(_before, holder.damage_taken.size()):
		var taken: Dictionary = holder.damage_taken[index]
		if taken["move"] != null and WgBattler.dealer(taken) != null:
			lost += int(taken["lost"])
	return lost


## True on its last turn, its energy let out.
func unleashing() -> bool:
	return counter == 1
