## Freeze (feature 33): 1 in 5 thaws at each try to act (`thaw_chance`); a
## thawing move thaws its user and is used; a blow of a Fire move or of a
## thawing one (Scald) thaws its holder, as the main games'.
extends "res://addons/wildgrass/battle/effects/status_base.gd"

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _chance := 20


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	name = &"freeze"
	already = "wg.battle.already.freeze"
	same = [&"freeze"]
	_chance = battle.config.thaw_chance


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if user != holder:
		return &""
	if not _BattleFormulas.chance(battle, _chance):
		if not move.has_flag(&"thaws"):
			_BattleAnimate.play(battle, user, &"statuses", &"freeze")
			battle.say("wg.battle.frozen", {"pokemon": user.name()}, user)
			return PREVENT
		battle.say("wg.battle.melted", {"pokemon": user.name(), "move": move.name}, user)
	else:
		battle.say("wg.battle.thawed", {"pokemon": user.name()}, user)
	battle.cure(user)
	return &""


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == holder or move == null:
		return
	if move.type == &"fire" or move.has_flag(&"thaws"):
		battle.cure(holder, true)
