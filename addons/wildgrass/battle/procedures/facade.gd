## `facade` (design 41, batch 2), as the reference's: twice the power
## from a user burnt, paralysed or poisoned (not asleep nor frozen); its
## burn's halving is skipped by the burn itself (`effects/burn.gd`).
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"

const _BOOSTING: Array[StringName] = [&"burn", &"paralysis", &"poison", &"toxic"]


func doubled(_battle: WgBattle, user: WgBattler, _target: WgBattler) -> bool:
	return user.status in _BOOSTING
