## `gyro_ball` (design 41, batch 3): its power 25 × its target's Speed
## over its user's (with stages and effects), rounded down, from 1 to 150.
##
## Why: Better than the reference: the main games take the Speeds' ratio
## whole and keep the power from 1 to 150, as two of the three wikis state
## and none contradicts; the reference rounds the ratio down first and
## keeps no bounds, 0 against a slower target.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const FACTOR := 25
const LOWEST := 1
const HIGHEST := 150


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	var power := floori(
		(
			FACTOR
			* float(_BattleFormulas.stat_of(battle, target, &"speed"))
			/ maxi(_BattleFormulas.stat_of(battle, user, &"speed"), 1)
		)
	)
	return clampi(power, LOWEST, HIGHEST)
