## `ally_switch` (feature 33): Ally Switch, as the reference's: its user
## and the one ally next to it change places (`battle_shift.gd`),
## "{pokemon} and {other} switched places!". "But it failed!" with no ally
## next to it, or two (a triple's middle).
extends WgMoveProcedure

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _beside(battle, user).size() != 1:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var ally: WgBattler = _beside(battle, user)[0]
	_BattleShift.swap(battle, user, ally, &"ally_switch")
	battle.say("wg.battle.ally_switch", {"pokemon": user.name(), "other": ally.name()}, user)
	return true


static func _beside(battle: WgBattle, user: WgBattler) -> Array[WgBattler]:
	return _BattleTargets.near(user, _BattleTargets.allies_of(battle, user))
