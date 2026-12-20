## `psych_up` (Psych Up, design 41, batch 23), as the reference's: its
## user's stages become its target's, accuracy and evasion too, "{pokemon}
## copied {target}'s stat changes!" (19:1053); its target's Focus Energy
## copied, its own gone if its target has none.
##
## Why: Better than the reference: its user takes a Focus Energy of its
## own; the reference hands it its target's, which works for its target
## alone.
extends WgMoveProcedure

const _FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	var copied := {}
	for stat in WgBattler.STAGED:
		copied[stat] = 0
	for target in targets:
		_copy_focus(battle, user, target)
		for stat in WgBattler.STAGED:
			if target.stages[stat] != 0:
				copied[stat] = target.stages[stat]
		for stat in WgBattler.STAGED:
			_BattleStatuses.set_stage(battle, user, stat, copied[stat])
		battle.say(
			"wg.battle.stages_copied", {"pokemon": user.name(), "target": target.name()}, user
		)
	return true


## `user` takes `target`'s Focus Energy, or loses its own if `target` has
## none.
static func _copy_focus(battle: WgBattle, user: WgBattler, target: WgBattler) -> void:
	var own := user.effect(&"focus_energy")
	if target.effect(&"focus_energy") == null:
		if own != null:
			own.kill()
	elif own == null:
		user.add_effect(_FocusEnergy.new(battle, user))
