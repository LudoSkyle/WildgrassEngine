## `throat_chop` (design 41, batch 11): Throat Chop, as the reference's:
## `basic`, then, sure, each target not under it already can't use a sound
## move for `TURNS` ends of turn, the one it is used on counted: two turns
## after it.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _ThroatChop := preload("res://addons/wildgrass/battle/effects/throat_chop.gd")
const TURNS := 3


func _init() -> void:
	sure_effect = true


func deal_effect(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.effect(&"throat_chop") == null:
			target.add_effect(_ThroatChop.new(TURNS))
	return true
