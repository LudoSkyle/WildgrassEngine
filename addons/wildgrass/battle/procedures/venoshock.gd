## `venoshock` (design 41, batch 2): twice the power on a target poisoned
## or badly poisoned.
##
## Why: Better than the reference: the main games double its power, as
## two of the three wikis state and none contradicts; the reference
## doubles its damage, a point apart once rounded.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return target.status == &"poison" or target.status == &"toxic"
