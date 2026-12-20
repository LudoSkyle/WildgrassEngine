## `topsy_turvy` (Topsy-Turvy, design 41, batch 23), as the reference's:
## each stage of its target turned the other way, "{pokemon}'s stat changes
## were all reversed!" (19:1177); "But it failed!" when no target has any.
extends WgMoveProcedure


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(_staged):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _staged(target):
			continue
		for stat in WgBattler.STAGED:
			_BattleStatuses.set_stage(battle, target, stat, -target.stages[stat])
		battle.say("wg.battle.stages_reversed", {"pokemon": target.name()}, target)
	return true


## True if one of `battler`'s stages is not 0.
static func _staged(battler: WgBattler) -> bool:
	return battler.stages.values().any(func(stage: int) -> bool: return stage != 0)
