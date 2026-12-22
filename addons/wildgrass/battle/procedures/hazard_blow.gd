## `stone_axe` and `ceaseless_edge` (spec MOV-421): `basic`, then
## Stealth Rock or one layer of Spikes on its target's side, with the words
## of the move itself, as the reference's; nothing more, unsaid, when the
## side can't take it or a doll took the blow.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Spikes := preload("res://addons/wildgrass/battle/procedures/spikes.gd")
const _StealthRock := preload("res://addons/wildgrass/battle/procedures/stealth_rock.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var side := targets[0].side
	if move.effect == &"stone_axe":
		_StealthRock.scatter(battle, side)
	else:
		_Spikes.scatter(battle, side)
	return true
