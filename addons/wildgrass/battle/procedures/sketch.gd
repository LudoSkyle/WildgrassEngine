## `sketch` (design 41, batch 18), as the reference's: its slot becomes for
## good the move its target tried last, with all its PP, in its Pokémon's
## own moves too (a battle fought by copies keeps nothing): "{pokemon}
## sketched {move}!" (19:691). "But it failed!" when its target tried no
## move yet, its user is transformed or doesn't know Sketch (called by
## another), or, as the main games, the move is one of the `battle`
## config's `calling.sketch_excluded` (Chatter, Struggle; the reference:
## none).
extends "res://addons/wildgrass/battle/procedures/mimic.gd"


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return super(battle, user, move) and not user.is_transformed() and slot_of(user, move.id) >= 0


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var copied := copied_move(targets, excluded(battle))
	var sketched := WgMoveSlot.of(copied.id, copied.pp)
	user.moves[slot_of(user, move.id)] = sketched
	var own := user.pokemon.moves
	for index in own.size():
		if own[index] != null and own[index].move == move.id:
			own[index] = sketched.duplicate() as WgMoveSlot
			break
	battle.say("wg.battle.sketch", {"pokemon": user.name(), "move": copied.name}, user)
	return true


func excluded(battle: WgBattle) -> Array[String]:
	return battle.config.calling.sketch_excluded
