## Flinching (feature 33): this turn only, its holder cannot act.
extends WgBattleEffect

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")


func _init(_battle: WgBattle, battler: WgBattler) -> void:
	name = &"flinch"
	holder = battler
	counter = 1


func on_status_prevention(
	_battle: WgBattle, target: WgBattler, status: StringName, _launcher: WgBattler, _move: WgMove
) -> StringName:
	return PREVENT if target == holder and status == &"flinch" else &""


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user != holder:
		return &""
	_BattleAnimate.play(battle, user, &"effects", &"flinch")
	battle.say("wg.battle.flinched", {"pokemon": user.name()}, user)
	return PREVENT
