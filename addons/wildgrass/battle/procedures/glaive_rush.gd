## `glaive_rush`: `basic`, then its user is open to blows till it acts again
## (`effects/glaive_rush.gd`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _GlaiveRush := preload("res://addons/wildgrass/battle/effects/glaive_rush.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if user.is_alive() and user.effect(&"glaive_rush") == null:
		user.add_effect(_GlaiveRush.new(battle.turn))
	return true
