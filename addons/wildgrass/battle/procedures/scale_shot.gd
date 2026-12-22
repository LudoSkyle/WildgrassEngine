## `scale_shot`: `multi_hit`, its stages on its user once its blows landed.
extends "res://addons/wildgrass/battle/procedures/multi_hit.gd"


func stat_targets(user: WgBattler, _targets: Array[WgBattler]) -> Array[WgBattler]:
	return [user]
