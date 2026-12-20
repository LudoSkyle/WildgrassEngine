## `venom_drench` (design 41, batch 29): Venom Drench, as the reference's:
## each poisoned target (or badly) has its Attack, Special Attack and
## Speed lowered a stage; "But it failed!" when none is.
extends WgMoveProcedure

## The stats it lowers.
const LOWERED: Array[StringName] = [&"attack", &"special_attack", &"speed"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(_poisoned):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _poisoned(target):
			for stat in LOWERED:
				_BattleStatuses.change_stage(battle, target, stat, -1, user)
	return true


static func _poisoned(target: WgBattler) -> bool:
	return target.status in [&"poison", &"toxic"]
