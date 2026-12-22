## `upper_hand` (spec MOV-427): `basic`, its flinch (the move's
## `statuses`) sure; "But it failed!" before any target is asked unless
## each is yet to act and plans a damaging move of a priority from `LOWEST`
## to `HIGHEST`, what its ability adds counted (Gale Wings).
## Why: Better than the reference: a move of a priority over 3 makes it
## fail, as the main games; the reference's takes any over 0.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const LOWEST := 1
const HIGHEST := 3


func _init() -> void:
	sure_effect = true


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.all(_rushes.bind(battle)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


## True if `target`, yet to act, plans a damaging move of such a priority.
static func _rushes(target: WgBattler, battle: WgBattle) -> bool:
	var planned := target.planned_move
	if target.acted or planned == null or planned.category == WgMove.Category.STATUS:
		return false
	var priority := _BattleField.priority_of(battle, target, planned)
	return priority >= LOWEST and priority <= HIGHEST
