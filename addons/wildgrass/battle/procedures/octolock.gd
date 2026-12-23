## `octolock` (spec MOV-440), as the reference's: each target can neither
## run away nor switch out, and loses Defense and Special Defense at each
## end of turn (`effects/octolock.gd`), unsaid at first; "But it failed!"
## on one Bind or its kind holds already.
extends WgMoveProcedure

const _Octolock := preload("res://addons/wildgrass/battle/effects/octolock.gd")


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.effect(&"bind") != null:
			battle.say("wg.battle.failed")
		else:
			target.add_effect(_Octolock.new(user, move, -1))
	return true
