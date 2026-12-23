## `fickle_beam`: `basic`; once it reached its target, 30 times in 100, it
## goes all out: "{pokemon} is going all out for this attack!" and twice its
## power. The AI reads its power undoubled.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const ALL_OUT_CHANCE := 30.0

var _all_out := false


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	_all_out = false
	var used := super(battle, user, move, targets)
	_all_out = false
	return used


func on_reached(
	battle: WgBattle, user: WgBattler, _move: WgMove, _reached: Array[WgBattler]
) -> void:
	_all_out = _BattleFormulas.chance(battle, ALL_OUT_CHANCE)
	if _all_out:
		battle.say("wg.battle.fickle_beam", {"pokemon": user.name()})


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return power * 2 if _all_out else power
