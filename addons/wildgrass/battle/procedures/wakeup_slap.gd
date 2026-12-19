## `wakeup_slap` (design 41, batch 2), as the reference's: twice the power
## on a target acting asleep (`acts_asleep()` of `WgBattle`), then woken.
extends "res://addons/wildgrass/battle/procedures/hit_then_cure.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return WgBattle.acts_asleep(target)
