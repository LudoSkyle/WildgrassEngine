## `3hits`: `multi_hit`, always three blows (Triple Dive, Surging Strikes).
extends "res://addons/wildgrass/battle/procedures/multi_hit.gd"


func blows(_battle: WgBattle, _user: WgBattler, _move: WgMove) -> int:
	return 3
