## `instruct` (design 41, batch 15), as the reference's: its target uses
## its last move again, played next, on the place it aimed at, as a move
## chosen (its PP spent, anything able to stop it). "But it failed!" if the
## target has none it may use again: a move forced on it or out of reach
## (Fly), a move charged or recharged, one of the `battle` config's
## `calling.instruct_excluded`, one no longer among its moves or without PP.
extends WgMoveProcedure

const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const _Instructed := preload("res://addons/wildgrass/battle/effects/instructed.gd")
## The effects on a target that keep it from being instructed.
const BUSY: Array[StringName] = [&"forced_move", &"out_of_reach"]
## The flags of a move it doesn't have used again.
const REFUSED_FLAGS: Array[StringName] = [&"charge", &"recharge"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(func(target: WgBattler) -> bool: return repeated(battle, target) >= 0):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var last := target.last_used()
		_BattleOrder.add_next(
			battle, target, repeated(battle, target), int(last["side"]), int(last["position"])
		)
		target.add_effect(_Instructed.new(target))
	return true


## The slot of `target`'s last move it may use again; -1 if none.
static func repeated(battle: WgBattle, target: WgBattler) -> int:
	for busy in BUSY:
		if target.effect(busy) != null:
			return -1
	var last := target.last_used()
	if last.is_empty():
		return -1
	var used: WgMove = last["move"]
	if (
		REFUSED_FLAGS.any(func(flag: StringName) -> bool: return flag in used.flags)
		or String(used.id) in battle.config.calling.instruct_excluded
	):
		return -1
	for index in target.moves.size():
		if target.moves[index].move == used.id:
			return index if target.moves[index].pp > 0 else -1
	return -1
