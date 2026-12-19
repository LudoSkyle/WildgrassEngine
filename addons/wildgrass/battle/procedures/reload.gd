## `reload` (feature 33, step 5, Hyper Beam's): `basic`; once it has hit,
## its user must recharge next turn, choosing nothing: "{pokemon} must
## recharge!". Missed or kept off, no recharge.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Recharge := preload("res://addons/wildgrass/battle/effects/recharge.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	_battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.add_effect(_Recharge.new(move))
	return true
