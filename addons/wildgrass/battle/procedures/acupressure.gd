## `acupressure` (Acupressure, design 41, batch 24), as the reference's:
## a stage drawn among those of its target that would rise by 2
## (`stage_changes()` of `battle_statuses.gd`), accuracy and evasion too,
## rises by 2; "But it failed!" when no target has one.
extends WgMoveProcedure


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(
		func(target: WgBattler) -> bool: return rising(battle, user, target, move).is_empty()
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	for target in targets:
		# Never empty: `proceed()` fails first (its only target).
		var stats := rising(battle, user, target, move)
		var stat := stats[battle.random.randi_range(0, stats.size() - 1)]
		_BattleStatuses.change_stage(battle, target, stat, 2, user, move)
	return true


## The stages of `target` that `move` of `user` would raise by 2.
static func rising(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> Array[StringName]:
	var found: Array[StringName] = []
	for stat in WgBattler.STAGED:
		if _BattleStatuses.stage_changes(battle, target, stat, 2, user, move):
			found.append(stat)
	return found
