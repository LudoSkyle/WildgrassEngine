## Gravity (design 41, batch 25), as the reference's: on the field for
## `TURNS` turns, counted at the end of each. Every battler is on the ground
## (`is_grounded()` of `battle_field.gd`); a move but a one-hit KO hits 5/3
## as often; the moves flagged `gravity` (Fly, Bounce, High Jump Kick…) are
## refused: chosen or used, "{pokemon} can't use {move} because of
## gravity!" (19:1092). As it comes, "Gravity intensified!" (18:123), then
## Magnet Rise and Telekinesis end, and a battler gone up by a `gravity`
## move (Fly, Bounce) comes down: "{pokemon} couldn't stay airborne
## because of gravity!" (19:1089).
## Why: Better than the reference: it says 19:908, High Jump Kick's
## "kept going and crashed!", a slip for the words the main games show.
## As it ends, "Gravity returned to normal!" (18:124).
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")

## Its turns.
const TURNS := 5


func _init() -> void:
	name = &"gravity"
	counter = TURNS


## Said as it comes: the battlers on `battle`'s field held down.
func ground(battle: WgBattle) -> void:
	battle.say("wg.battle.gravity")
	for battler in battle.fighting():
		for lifting: StringName in [&"magnet_rise", &"telekinesis"]:
			var effect := battler.effect(lifting)
			if effect != null:
				_BattleStatuses.remove_effect(battle, battler.effects, effect)
		var forced := battler.effect(&"forced_move") as _ForcedMove
		if (
			battler.effect(&"out_of_reach") != null
			and forced != null
			and forced.move.has_flag(&"gravity")
		):
			for effect_name: StringName in [&"out_of_reach", &"forced_move"]:
				_BattleStatuses.remove_effect(battle, battler.effects, battler.effect(effect_name))
			battle.say("wg.battle.grounded", {"pokemon": battler.name()}, battler)


func chance_of_hit_multiplier(_user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return 5.0 / 3.0


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if not move.has_flag(&"gravity"):
		return []
	return [_words(user, move)]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if not move.has_flag(&"gravity"):
		return &""
	battle.events.append(_words(user, move))
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.gravity.ended")


func _words(user: WgBattler, move: WgMove) -> WgBattleEvent:
	return WgBattleEvent.message(
		user.key("wg.battle.gravity.refused"), {"pokemon": user.name(), "move": move.name}, user
	)
