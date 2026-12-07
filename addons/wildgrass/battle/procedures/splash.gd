## `splash` (feature 33, step 5d): Splash, Celebrate, Hold Hands; "But
## nothing happened!", as the reference's.
extends WgMoveProcedure


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	battle.say("wg.battle.nothing")
	return true
