## `brine` (design 41, batch 2), as the reference's: twice the power on a
## target at half its max HP or less (the half rounded down).
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return target.hp <= target.max_hp / 2
