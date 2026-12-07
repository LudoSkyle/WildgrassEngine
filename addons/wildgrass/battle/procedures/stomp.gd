## `stomp` (feature 33): `basic`; against a target that used Minimize (its
## `minimize` effect), twice the power and it cannot miss.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return power * 2 if target.effect(&"minimize") != null else power


func chance_of_hit(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	if target.effect(&"minimize") != null:
		return -1.0
	return super(battle, user, target, move)
