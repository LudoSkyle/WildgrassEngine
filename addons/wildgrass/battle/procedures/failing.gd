## A status move whose procedure the engine does not have yet (feature 33):
## "But it failed!".
extends WgMoveProcedure


func proceed(battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]) -> bool:
	battle.say("wg.battle.failed")
	return false
