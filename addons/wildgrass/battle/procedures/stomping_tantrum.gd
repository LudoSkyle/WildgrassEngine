## `stomping_tantrum` (design 41, batch 5), as the reference's: twice the
## power when its user's last use failed (`last_failed()` of `WgBattler`),
## whichever turn it was, a turn it could not move too.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, user: WgBattler, _target: WgBattler) -> bool:
	return user.last_failed()
