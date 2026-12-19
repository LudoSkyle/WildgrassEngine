## `return` (design 41, batch 3), as the reference's: its power its user's
## friendship / 2.5, rounded down, at least 1: 102 at 255.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const DIVISOR := 2.5


func power_of(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return maxi(floori(user.pokemon.friendship / DIVISOR), 1)
