## `rage` (design 41, batch 6), as the reference's: a success makes its
## user rage (`effects/rage.gd`), unless it rages already.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Rage := preload("res://addons/wildgrass/battle/effects/rage.gd")


func deal_effect(
	_battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if user.effect(&"rage") == null:
		user.add_effect(_Rage.new())
	return true
