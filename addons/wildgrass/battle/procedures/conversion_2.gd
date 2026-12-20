## `conversion2` (design 41, batch 21), as the reference's: its user takes
## a type drawn among those resisting the type of the move its target used
## last (an immunity counts), a type added after its own kept (`retype()`
## of `battle_field.gd`). "But it failed!" when no target used a move but
## `EXCLUDED` or a typeless one; such a target is never read.
##
## Why: Better than the reference: of its targets, the one that moved last
## with a move it can read, as its test before; the reference reads the one
## that moved last, Struggle or not.
extends WgMoveProcedure

## The moves whose type it never reads.
const EXCLUDED: Array[StringName] = [&"revelation_dance", &"struggle"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(func(target: WgBattler) -> bool: return _read(target) != null):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	var last: WgBattler = null
	for target in targets:
		if (
			_read(target) != null
			and (last == null or target.last_used()["turn"] > last.last_used()["turn"])
		):
			last = target
	var type := _read(last).type if last != null else &""
	var resisting: Array[StringName] = []
	if battle.types != null:
		for id in battle.types.ids():
			if battle.types.factor(type, [id]) < 1.0:
				resisting.append(id)
	if resisting.is_empty():
		return true
	var drawn := resisting[battle.random.randi_range(0, resisting.size() - 1)]
	_BattleField.retype(battle, user, drawn, true)
	return true


## The move `target` used last if it can be read; null if not.
static func _read(target: WgBattler) -> WgMove:
	var last := target.last_used()
	if last.is_empty():
		return null
	var used: WgMove = last["move"]
	return null if used.id in EXCLUDED or used.type.is_empty() else used
