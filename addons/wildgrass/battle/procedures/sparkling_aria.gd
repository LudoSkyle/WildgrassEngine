## `sparkling_aria` (design 41, batch 12): Sparkling Aria, as the
## reference's: `basic`, then, sure, each target cured of its burn (one
## knocked out has none left), "{pokemon}'s burn was healed." (19:264);
## Shield Dust and Sheer Force keep nothing off.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.status == &"burn":
			battle.cure(target, true)
	return true
