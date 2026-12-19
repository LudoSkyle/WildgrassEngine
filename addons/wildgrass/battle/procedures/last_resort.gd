## `last_resort` (design 41, batch 5), as the reference's: "But it failed!"
## unless its user knows it and another move, and used each of its other
## moves this battle, a use that failed too (`has_used()` of `WgBattler`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if not super(battle, user, move) or user.moves.size() < 2:
		return false
	var knows := false
	for slot in user.moves:
		if slot.move == move.id:
			knows = true
		elif not user.has_used(slot.move):
			return false
	return knows
