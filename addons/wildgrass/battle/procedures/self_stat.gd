## `self_stat` (feature 33): as `basic`, its stages on its user. Howl's on
## its allies on the field too, as the main games (`WITH_ALLIES`), but an
## ally of Soundproof.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
## The moves whose stages go on its user's allies too.
const WITH_ALLIES: Array[StringName] = [&"howl"]


func stat_targets(user: WgBattler, _targets: Array[WgBattler]) -> Array[WgBattler]:
	return [user]


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	super(battle, user, move, targets)
	if move.id not in WITH_ALLIES:
		return true
	for ally in _BattleTargets.allies_of(battle, user):
		if not ally.is_alive() or (move.has_flag(&"sound") and ally.ability == &"soundproof"):
			continue
		for change: Dictionary in move.stat_changes:
			_BattleStatuses.change_stage(
				battle,
				ally,
				StringName(str(change.get("stat", ""))),
				int(change.get("stages", 0)),
				user,
				move
			)
	return true
