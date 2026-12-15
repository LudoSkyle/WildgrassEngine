## `a_fang` (feature 33): `basic`, its status and a flinch. With the
## `battle` config's `fang_apart` (the default, the main games'), each drawn
## on its `effect_chance`, both may come; without it, as the reference, the
## chance drawn once, then one of the two at even odds. Each target has its
## own draws.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	return battle.config.fang_apart or super(battle, user, move, targets)


func deal_status(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var both: Array[StringName] = []
	for status: Dictionary in move.statuses.slice(0, 1):
		both.append(StringName(str(status.get("status", ""))))
	both.append(&"flinch")
	for target in status_targets(user, targets):
		var given := both.duplicate()
		if not battle.config.fang_apart:
			given = [both[0] if _BattleFormulas.chance(battle, 50.0) else both[-1]]
		for status: StringName in given:
			if battle.config.fang_apart and not super.effect_working(battle, user, move, targets):
				continue
			_BattleStatuses.give_status(battle, target, status, user, move)
	return true
