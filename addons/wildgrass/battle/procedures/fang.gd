## `a_fang` (feature 33): `basic`, its status or a flinch. As the reference,
## its `effect_chance` drawn once, then one of the two at even odds; with
## the `battle` config's `fang_apart`, each drawn on its own (the main
## games': both may come).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	return battle.config.fang_apart or super(battle, user, move, targets)


func deal_status(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var given: Array[StringName] = []
	for status: Dictionary in move.statuses.slice(0, 1):
		given.append(StringName(str(status.get("status", ""))))
	given.append(&"flinch")
	if not battle.config.fang_apart:
		given = [given[0] if _BattleFormulas.chance(battle, 50.0) else given[-1]]
	for status in given:
		if battle.config.fang_apart and not super.effect_working(battle, user, move, targets):
			continue
		for target in status_targets(user, targets):
			_BattleStatuses.give_status(battle, target, status, user, move)
	return true
