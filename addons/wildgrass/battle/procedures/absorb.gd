## `absorb` (feature 33): damage to each target, then its user gets back
## the damage / its factor (the `battle` config's `drain_factors`, else
## `drain_factor`), at least 1: "{target} had its energy drained!"; nothing
## at full HP; a target's Liquid Ooze hurts it instead (`drain()`). After
## a blow a doll took, the doll's damage is drained, as the main games
## (`DRAIN_FROM_A_DOLL` of the formulas; the reference's drains nothing).
## Its statuses and stages always follow, as the reference's (no added
## effect's draw), a doll's blow or not.
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func _init() -> void:
	goes_past_dolls = true


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	for target in targets:
		if not target.is_alive():
			continue
		var dealt := hit(battle, user, move, target)
		if _BattleFormulas.doll_took(battle) and not _BattleFormulas.DRAIN_FROM_A_DOLL:
			continue
		_BattleHealth.drain(
			battle,
			user,
			target,
			_BattleFormulas.dealt_for(battle, dealt, true),
			battle.config.drain_factors.get(String(move.id), battle.config.drain_factor),
			move
		)
	return true
