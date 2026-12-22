## `reflect` (feature 33, steps 5d and 6b): Reflect, Light Screen and
## Aurora Veil raise their wall on their user's side, "Reflect raised your
## team's Defense!"; it fails when the side has it already, and Aurora
## Veil fails out of hail or snow felt. Aurora Veil's words are the engine's, the
## main games' (Studio has none: decision 10).
extends WgMoveProcedure

const _Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
## Each wall's words as it is raised, on the player's side (the foe's:
## `.foe`).
const RAISED: Dictionary[StringName, String] = {
	&"reflect": "wg.battle.reflect",
	&"light_screen": "wg.battle.light_screen",
	&"aurora_veil": "wg.battle.aurora_veil",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		not RAISED.has(move.id)
		or _BattleStatuses.side_effect(battle, user.side, move.id) != null
		or (move.id == &"aurora_veil" and not _BattleField.feels(battle, &"hail"))
	):
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	raise(battle, user, move.id)
	return true


## Raises `wall` (a key of `RAISED`) on `user`'s side, with its words, for
## the `battle` config's `wall_turns` (`light_clay_turns` when `user` holds
## a Light Clay); nothing if the side has it already.
static func raise(battle: WgBattle, user: WgBattler, wall: StringName) -> void:
	if _BattleStatuses.side_effect(battle, user.side, wall) != null:
		return
	var turns := (
		battle.config.light_clay_turns
		if user.active_item(battle) == &"light_clay"
		else battle.config.wall_turns
	)
	_BattleStatuses.add_side_effect(battle, user.side, _Wall.new(battle, wall, user.side, turns))
	battle.say(RAISED[wall] + ("" if user.side == 0 else ".foe"))
