## `quash` (design 41, batch 15), as the reference's: as After You, its
## target's move played last: "{pokemon}'s move was postponed!" (19:1137).
extends "res://addons/wildgrass/battle/procedures/after_you.gd"


func reorder(battle: WgBattle, target: WgBattler) -> bool:
	return _BattleOrder.play_last(battle, target)


func said() -> String:
	return "wg.battle.quash"
