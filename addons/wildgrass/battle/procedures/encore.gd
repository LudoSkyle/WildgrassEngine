## `encore` (design 41, batch 19), as the reference's: its target must use
## the move it used last again for the `battle` config's `encore_turns`
## turns (`effects/encore.gd`): "{pokemon} received an encore!" (19:559).
## Its move left this turn becomes that move, on the place it aimed at.
## "But it failed!" on a target that tried no move, already made to use a
## move (an Encore, a rampage, a second turn), setting a Shell Trap, whose
## move is one of the `battle` config's `encore_excluded`, has no PP left
## or is not its own (called by another).
extends WgMoveProcedure

const _Encore := preload("res://addons/wildgrass/battle/effects/encore.gd")
const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")

## The effects already making a Pokémon use a move.
const FORCING: Array[StringName] = [&"encore", &"forced_move", &"shell_trap"]


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var reason := super(battle, user, target, move)
	if reason != &"":
		return reason
	if encored_slot(battle, target) < 0:
		battle.say("wg.battle.failed")
		return &"blocked"
	return &""


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	# Each target reached has a move to use again (`reach()`).
	for target in targets:
		var slot := encored_slot(battle, target)
		var last := target.last_used()
		var encored := last["move"] as WgMove
		target.add_effect(_Encore.new(encored, battle.config.encore_turns))
		battle.say("wg.battle.encore", {"pokemon": target.name()}, target)
		_BattleOrder.replace_move(battle, target, slot, last["side"], last["position"])
	return true


## The slot of the move Encore would have `target` use again: its last
## one tried, its own with PP left; -1 if none, or if it can't be.
static func encored_slot(battle: WgBattle, target: WgBattler) -> int:
	var last := target.last_used().get("move") as WgMove
	if (
		last == null
		or String(last.id) in battle.config.encore_excluded
		or FORCING.any(func(forcing: StringName) -> bool: return target.effect(forcing) != null)
	):
		return -1
	for index in target.moves.size():
		if target.moves[index].move == last.id:
			return index if target.moves[index].pp > 0 else -1
	return -1
