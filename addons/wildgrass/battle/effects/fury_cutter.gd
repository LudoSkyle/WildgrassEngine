## Fury Cutter's row (design 41, batch 6), as the reference's: its holder's
## successful Fury Cutters in a row (`uses`). The row holds while its
## holder's last success, on the turn before, was the move or Mirror Move
## (`ACCEPTED`); else it starts again. Gone when its holder leaves.
extends WgBattleEffect

## The moves that keep the row, not adding to it.
const ACCEPTED: Array[StringName] = [&"mirror_move"]

## Its holder's successful uses in a row.
var uses := 0
## The move it counts.
var move_id: StringName


func _init(counted: StringName) -> void:
	name = &"fury_cutter"
	move_id = counted


## `uses` if the row still holds on `battle`'s turn, else 0.
func row(battle: WgBattle) -> int:
	var last := holder.last_used(true)
	# A success made it: its holder has one.
	if int(last["turn"]) != battle.turn - 1:
		return 0
	var id := (last["move"] as WgMove).id
	return uses if id == move_id or id in ACCEPTED else 0
