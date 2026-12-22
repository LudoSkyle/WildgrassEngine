## `infernal_parade`: twice the power on a target with a status.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return not target.status.is_empty()
