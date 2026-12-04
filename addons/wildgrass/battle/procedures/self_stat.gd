## `self_stat` (feature 33): as `basic`, its stages on its user.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func stat_targets(user: WgBattler, _targets: Array[WgBattler]) -> Array[WgBattler]:
	return [user]
