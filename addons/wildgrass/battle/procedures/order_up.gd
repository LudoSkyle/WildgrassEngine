## `order_up`: Order Up, as the reference's: `basic`, then, its user having
## its commander in its mouth (`abilities/commander.gd`), a stage of the stat
## of that one's form (`STATS`), sure.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Commander := preload("res://addons/wildgrass/battle/abilities/commander.gd")

## The stat raised by each form: Curly, Droopy, Stretchy.
const STATS: Array[StringName] = [&"attack", &"defense", &"speed"]


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if user.effect(&"commanded") == null:
		return true
	for ally in battle.allies_of(user):
		if _Commander.commands(ally) and ally.form < STATS.size():
			_BattleStatuses.change_stage(battle, user, STATS[ally.form], 1, user, move)
	return true
