## `gigaton_hammer` (Blood Moon too): `basic`; its user can't choose it again
## right after (`effects/not_in_a_row.gd`), whether it hit or not.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _NotInARow := preload("res://addons/wildgrass/battle/effects/not_in_a_row.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if user.effect(&"not_in_a_row") == null:
		user.add_effect(_NotInARow.new())
	return super(battle, user, move, targets)
