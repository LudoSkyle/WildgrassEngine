## `doodle` (spec MOV-436): its user, then each of its allies on the field,
## takes its target's ability (`give()` of `ability_change.gd`), as the
## reference's; not one that has it already or can't take it
## (`can_change()` of `battle_abilities.gd`); "But it failed!" when none
## can.
extends WgMoveProcedure

const _AbilityChange := preload("res://addons/wildgrass/battle/procedures/ability_change.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	for target in targets:
		if not _receivers(battle, user, target).is_empty():
			return super(battle, user, move, targets)
	battle.say("wg.battle.failed")
	return false


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var ability := target.ability
		for receiver in _receivers(battle, user, target):
			_AbilityChange.give(battle, receiver, ability)
	return true


## Those of `user`'s side on the field that can take `target`'s ability.
static func _receivers(battle: WgBattle, user: WgBattler, target: WgBattler) -> Array[WgBattler]:
	var side: Array[WgBattler] = [user]
	side.append_array(_BattleTargets.allies_of(battle, user))
	return side.filter(
		func(battler: WgBattler) -> bool:
			return (
				battler != target
				and battler.ability != target.ability
				and _BattleAbilities.can_change(battler, target)
			)
	)
