## `ally_switch` (feature 33): Ally Switch, as the reference's: its user
## and the one ally next to it change places (`battle_shift.gd`),
## "{pokemon} and {other} switched places!". "But it failed!" with no ally
## next to it, or two (a triple's middle). After a row of successes, a
## chance of 1 in 3 to the row's power, as Protect (the `battle` config's
## `protect_divisor`, `protect_row_most`), as the main games.
extends WgMoveProcedure

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const _Protect := preload("res://addons/wildgrass/battle/procedures/protect.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _beside(battle, user).size() != 1 or not _drawn(battle, user, move):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


## True if it works after its user's row of successes: 1 in 3 to the row's
## power.
static func _drawn(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	var row := mini(_Protect.successes(user, move.effect), battle.config.protect_row_most)
	return (
		row == 0 or _BattleFormulas.chance(battle, 100.0 / pow(battle.config.protect_divisor, row))
	)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var ally: WgBattler = _beside(battle, user)[0]
	_BattleShift.swap(battle, user, ally, &"ally_switch")
	battle.say("wg.battle.ally_switch", {"pokemon": user.name(), "other": ally.name()}, user)
	return true


static func _beside(battle: WgBattle, user: WgBattler) -> Array[WgBattler]:
	return _BattleTargets.near(user, _BattleTargets.allies_of(battle, user))
