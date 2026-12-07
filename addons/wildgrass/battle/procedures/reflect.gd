## `reflect` (feature 33, step 5d): Reflect and Light Screen raise their
## wall on their user's side, "Reflect raised your team's Defense!"; it
## fails when the side has it already. Aurora Veil fails: Studio has no
## words for it (a decision for Ludovic, feature 33).
extends WgMoveProcedure

const _Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
## Each wall's words as it is raised, on the player's side (the foe's:
## `.foe`).
const RAISED: Dictionary[StringName, String] = {
	&"reflect": "wg.battle.reflect",
	&"light_screen": "wg.battle.light_screen",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]) -> bool:
	if not RAISED.has(move.id) or _BattleStatuses.side_effect(battle, user.side, move.id) != null:
		battle.say("wg.battle.failed")
		return false
	var turns := (
		battle.config.light_clay_turns
		if user.held_item == &"light_clay"
		else battle.config.wall_turns
	)
	_BattleStatuses.add_side_effect(battle, user.side, _Wall.new(battle, move.id, user.side, turns))
	battle.say(RAISED[move.id] + ("" if user.side == 0 else ".foe"))
	return true
