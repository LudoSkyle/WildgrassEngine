## `splash` (feature 33, step 5d): Splash, Celebrate, Hold Hands; "But
## nothing happened!", as the reference's; Celebrate, "Congratulations,
## {player}!" (`WORDS`), as the main games.
extends WgMoveProcedure

## The moves that say their own words, the player named.
const WORDS: Dictionary[StringName, String] = {&"celebrate": "wg.battle.celebrate"}


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if WORDS.has(move.id):
		battle.say(WORDS[move.id], {"player": battle.setup.player})
	else:
		battle.say("wg.battle.nothing")
	return true
