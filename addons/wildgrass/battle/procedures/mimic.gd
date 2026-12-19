## `mimic` (design 41, batch 18), as the reference's: its slot becomes the
## move its target tried last, with `PP` PP, till its user leaves the field
## (`mimic()` of `battler.gd`): "{pokemon} learned {move}!" (19:688). "But
## it failed!" when its target tried no move yet, or its last is one of the
## `battle` config's `calling.mimic_excluded`. Called by another (not among
## its user's moves), it does nothing more.
extends WgMoveProcedure

## The PP of the move copied, as the reference's.
const PP := 5


## Its target's move tested before it reaches it, as the reference's.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if copied_move(targets, excluded(battle)) == null:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var index := slot_of(user, move.id)
	if index < 0:
		return true
	var copied := copied_move(targets, excluded(battle))
	user.mimic(index, WgMoveSlot.of(copied.id, PP))
	battle.say("wg.battle.mimic", {"pokemon": user.name(), "move": copied.name}, user)
	return true


## The moves it never copies.
func excluded(battle: WgBattle) -> Array[String]:
	return battle.config.calling.mimic_excluded


## The move the first of `targets` tried last; null if none or one of
## `excluded`.
static func copied_move(targets: Array[WgBattler], left_out: Array[String]) -> WgMove:
	if targets.is_empty():
		return null
	var tried := targets[0].last_used().get("move") as WgMove
	if tried == null or String(tried.id) in left_out:
		return null
	return tried


## The index of `battler`'s first slot of the move `id`; -1 if none.
static func slot_of(battler: WgBattler, id: StringName) -> int:
	for index in battler.moves.size():
		if battler.moves[index].move == id:
			return index
	return -1
