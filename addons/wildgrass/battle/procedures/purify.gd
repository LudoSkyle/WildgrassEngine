## `purify` (Purify, design 41, batch 27), as the reference's: each target
## is cured of its status, its words said, then its user gets back half
## its max HP; "But it failed!" when none has a status.
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return target.status.is_empty()):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		battle.cure(target, true)
	@warning_ignore("integer_division")
	_BattleHealth.heal_or_say_full(battle, user, user.max_hp / 2)
	return true
