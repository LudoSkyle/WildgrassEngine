## `revelation_dance` (design 41, batch 8): `basic`, of its user's first
## type, as the reference's; the move's own with no type left (Burn Up).
## The move played is a copy of it with that type (`played_move()`), which
## no effect changes (`type_kept`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func _init() -> void:
	type_kept = true


func played_move(_battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	if user.types.is_empty() or user.types[0].is_empty():
		return move
	var played := move.duplicate() as WgMove
	played.type = user.types[0]
	return played
