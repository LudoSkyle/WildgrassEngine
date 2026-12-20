## `2turns` (feature 33, step 5): its first turn charges ("{pokemon} flew
## up high!", the key `wg.battle.charge.<move>`), with its stages there
## (the `battle` config's `charge_stages`: Skull Bash's Defense), out of
## reach for those of `out_of_reach_moves` (Fly, Dig…); the next turn it is
## used again, chosen by no one and without its PP, as `basic`. Stopped
## (asleep, missed…), the charge is lost.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const _OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if is_second_turn(user, move):
		_end_charge(user)
		battle.show_reach()
		return super(battle, user, move, targets)
	# Its first turn's animation, the table's `charge`: none in the
	# reference's own tables.
	animate(battle, user, move, targets, &"charge")
	battle.say("wg.battle.charge." + String(move.id), {"pokemon": user.name()}, user)
	var stages: Dictionary = battle.config.charge_stages.get(String(move.id), {})
	for stat: String in stages:
		_BattleStatuses.change_stage(battle, user, StringName(stat), int(stages[stat]), user, move)
	if shortcut(battle, user, move):
		return super(battle, user, move, targets)
	user.add_effect(_ForcedMove.new(move, targets[0] if not targets.is_empty() else null, 2))
	if battle.config.out_of_reach_moves.has(String(move.id)):
		user.add_effect(
			_OutOfReach.new(
				battle.config.out_of_reach_moves[String(move.id)],
				battle.config.reaching_procedures,
				battle.config.out_of_reach_doubled.get(String(move.id), [])
			)
		)
		battle.show_reach()
	return true


func on_failure(
	battle: WgBattle,
	user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	_end_charge(user)
	battle.show_reach()


## True if `user` charged `move` last turn.
func is_second_turn(user: WgBattler, _move: WgMove) -> bool:
	return user.effect(&"forced_move") != null


## True if the move hits on its first turn: one of `user`'s effects says
## so (`on_two_turn_shortcut()`: Power Herb), as the reference's; a
## procedure may add its own (Solar Beam in the sun, with the weather).
func shortcut(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	for effect in battle.each_effects([user]):
		if effect.on_two_turn_shortcut(battle, user, move):
			return true
	return false


static func _end_charge(user: WgBattler) -> void:
	for effect_name: StringName in [&"forced_move", &"out_of_reach"]:
		var effect := user.effect(effect_name)
		if effect != null:
			effect.kill()
