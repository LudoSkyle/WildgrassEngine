## `smelling_salt` (design 41, batch 2), as the reference's: twice the
## power on a paralysed target, then its paralysis cured.
extends "res://addons/wildgrass/battle/procedures/hit_then_cure.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return target.status == &"paralysis"
