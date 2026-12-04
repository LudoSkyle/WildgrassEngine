## `self_status` (feature 33): as `basic`, its status on its user.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func status_targets(user: WgBattler, _targets: Array[WgBattler]) -> Array[WgBattler]:
	return [user]
