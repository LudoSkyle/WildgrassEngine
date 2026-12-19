## Encore's (design 41, batch 19), as the reference's: its holder can use
## only `move_id` for the `battle` config's `encore_turns` turns, the turn
## it came counted; they wait while its holder is asleep, frozen or
## flinched, unless the move takes two turns. Chosen, another move: "{pokemon}
## cannot use {move}!" (19:911); used anyway, "But it failed!". Struggle
## goes through, as the main games (an Encore'd move disabled). Ends once
## the move has no PP left: "{pokemon}'s encore ended!" (19:562). Gone
## when its holder leaves.
extends WgBattleEffect

const _ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")

## The moves whose turns go on while their user is held up, as the
## reference's.
const NEVER_PAUSED: Array[StringName] = [
	&"freeze_shock",
	&"geomancy",
	&"ice_burn",
	&"razor_wind",
	&"skull_bash",
	&"sky_attack",
	&"solar_beam",
	&"electro_shot",
]

## The move it must use.
var move_id: StringName


func _init(encored: WgMove, turns: int) -> void:
	name = &"encore"
	move_id = encored.id
	counter = turns


func count_down() -> void:
	if move_id not in NEVER_PAUSED and _ForcedMove.held_up(holder):
		return
	super()


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or move.id == move_id:
		return []
	return [
		WgBattleEvent.message(
			user.key("wg.battle.cannot_use"), {"pokemon": user.name(), "move": move.name}, user
		)
	]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if move.id == move_id or move.id == &"struggle":
		return &""
	battle.say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	battle.say("wg.battle.failed")
	return PREVENT


## Its move without PP left (or forgotten) ends it.
func on_post_action_event(_battle: WgBattle) -> void:
	for slot in holder.moves:
		if slot.move == move_id and slot.pp > 0:
			return
	kill()


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.encore.ended", {"pokemon": holder.name()}, holder)
