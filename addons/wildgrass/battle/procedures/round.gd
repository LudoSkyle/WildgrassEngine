## `round` (design 41, batch 15), as the reference's: twice its power if an
## ally used Round this turn; once it hits, its allies' Rounds are played
## next, the slowest first, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")


func _init() -> void:
	sure_effect = true


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	for ally in battle.allies_of(user):
		if ally.history.any(
			func(used: Dictionary) -> bool:
				return int(used["turn"]) == battle.turn and (used["move"] as WgMove).id == move.id
		):
			return power * 2
	return power


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var singers: Array[WgBattler] = []
	for ally in battle.allies_of(user):
		var queued := _BattleOrder.queued_move(battle, ally)
		if queued != null and queued.id == move.id:
			singers.append(ally)
	singers.sort_custom(
		func(a: WgBattler, b: WgBattler) -> bool:
			return (
				_BattleFormulas.stat_of(battle, a, &"speed")
				< _BattleFormulas.stat_of(battle, b, &"speed")
			)
	)
	_BattleOrder.play_next_each(battle, singers)
	return true
