## `grav_apple`: `basic`, 1.5 times its power under Gravity.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return floori(power * 1.5) if _BattleField.has_gravity(battle) else power
