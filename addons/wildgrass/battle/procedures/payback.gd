## `payback` (design 41, batch 4): twice the power on a target that already
## acted this turn; one sent out this turn has not.
##
## Why: Better than the reference: the main games double it when its user
## moves after its target, as two of the three wikis state and none
## contradicts; the reference doubles it when anyone hurt its user this
## turn.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return target.acted
