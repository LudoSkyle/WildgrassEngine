## `absorb` (feature 33): damage to each target, then its user gets back
## the damage / its factor (the `battle` config's `drain_factors`, else
## `drain_factor`), at least 1: "{target} had its energy drained!"; nothing
## at full HP. Its statuses and stages always follow, as the reference's
## (no added effect's draw).
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	for target in targets:
		if not target.is_alive():
			continue
		var dealt := hit(battle, user, move, target)
		_BattleHealth.drain(
			battle,
			user,
			target,
			dealt,
			battle.config.drain_factors.get(String(move.id), battle.config.drain_factor),
			move
		)
	return true
