## `2hits` (feature 33): `multi_hit`, always two blows.
extends "res://addons/wildgrass/battle/procedures/multi_hit.gd"


func blows(_battle: WgBattle, _user: WgBattler, _move: WgMove) -> int:
	return 2
