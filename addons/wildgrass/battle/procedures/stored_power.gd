## `stored_power` (feature 33): `basic`, its power plus 20 for each stage
## its user raised. Punishment counts its target's, at most 7, from 60.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _PUNISHMENT := &"punishment"


func power_of(_battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var punishing := move.id == _PUNISHMENT
	var raised := 0
	for stat: StringName in (target if punishing else user).stages:
		raised += maxi((target if punishing else user).stages[stat], 0)
	if punishing:
		return 60 + 20 * mini(raised, 7)
	return move.power + 20 * raised
