## `frustration` (design 41, batch 3): its power (255 − its user's
## friendship) / 2.5, rounded down, at least 1: 102 at 0.
##
## Why: Better than the reference: the main games give it 1 at full
## friendship, as two of the three wikis state and none contradicts; the
## reference gives it 0.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const FULL := 255
const DIVISOR := 2.5


func power_of(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return maxi(floori((FULL - user.pokemon.friendship) / DIVISOR), 1)
