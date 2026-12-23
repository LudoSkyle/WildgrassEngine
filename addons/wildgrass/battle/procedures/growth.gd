## `growth` (feature 33, step 6b): each of its stats up one stage on its
## user, two in harsh sunlight, as the reference's.
extends "res://addons/wildgrass/battle/procedures/self_stat.gd"


func deal_stats(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var stages := 2 if _BattleField.weather_felt(battle, user) == &"sunny" else 1
	for change: Dictionary in move.stat_changes:
		_BattleStatuses.change_stage(
			battle, user, StringName(str(change.get("stat", ""))), stages, user, move
		)
	return true
