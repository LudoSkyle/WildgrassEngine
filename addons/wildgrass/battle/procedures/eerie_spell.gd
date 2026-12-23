## `eerie_spell` (spec MOV-426): `basic`, then the move its target
## tried last loses `CUT` PP, at most those left, with Spite's words
## (`drain()` of `spite.gd`), as the reference's; nothing more, unsaid,
## when it tried none, has none left or wears a Covert Cloak. A sound move, it goes past a doll.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _CovertCloak := preload("res://addons/wildgrass/battle/items/covert_cloak.gd")
const _Spite := preload("res://addons/wildgrass/battle/procedures/spite.gd")

## The PP it takes.
const CUT := 3


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _CovertCloak.keeps_off(battle, user, target, move):
			_Spite.drain(battle, target, CUT)
	return true
