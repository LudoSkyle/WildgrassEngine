## `spite` (design 41, batch 18), as the reference's: the move each target
## tried last loses the `battle` config's `spite_pp` PP, at most those
## left: "It reduced the PP of {pokemon}'s {move} by {count}!" (19:641).
## Its slot is the target's first of that move, else its first slot, as the
## reference's (a move called by another). "But it failed!" when no target
## tried a move yet or has PP left in that slot.
extends WgMoveProcedure


## Its targets' moves tested before it reaches them, as the reference's.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return drained_slot(target) == null):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var slot := drained_slot(target)
		if slot == null:
			continue
		var cut := mini(battle.config.spite_pp, slot.pp)
		slot.pp -= cut
		var values := {"pokemon": target.name(), "move": battle.moves.find(slot.move).name}
		values["count"] = cut
		battle.say("wg.battle.spite", values, target)
	return true


## The slot of the move `target` tried last, with PP left; null if none.
static func drained_slot(target: WgBattler) -> WgMoveSlot:
	var tried := target.last_used().get("move") as WgMove
	if tried == null or target.moves.is_empty():
		return null
	var slot := target.moves[0]
	for mine in target.moves:
		if mine.move == tried.id:
			slot = mine
			break
	return slot if slot.pp > 0 else null
