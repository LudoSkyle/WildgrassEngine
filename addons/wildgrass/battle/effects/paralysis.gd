## Paralysis (feature 33): speed × 0.25 (`paralysis_speed`), but with Quick
## Feet; 1 in 4 cannot act (`paralysis_chance`).
extends "res://addons/wildgrass/battle/effects/status_base.gd"

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _speed := 0.25
var _chance := 25


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	name = &"paralysis"
	already = "wg.battle.already.paralysis"
	same = [&"paralysis"]
	_speed = battle.config.paralysis_speed
	_chance = battle.config.paralysis_chance


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user != holder or not _BattleFormulas.chance(battle, _chance):
		return &""
	_BattleAnimate.play(battle, user, &"statuses", &"paralysis")
	battle.say("wg.battle.fully_paralyzed", {"pokemon": user.name()}, user)
	return PREVENT


func stat_modifier(stat: StringName) -> float:
	return _speed if stat == &"speed" and holder.ability != &"quick_feet" else 1.0
