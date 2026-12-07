## `explosion` (feature 33): `basic`, its added effect always, then its user
## faints; it faints too when the move misses or is kept off, as the main
## games (the reference: only when its target is immune); not when no
## target is left, nor when its user could not move.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	battle.hurt(user, user.hp)
	return true


func on_failure(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler], reason: StringName
) -> void:
	if reason not in [&"no_target", &"usable_by_user"]:
		battle.hurt(user, user.hp)
