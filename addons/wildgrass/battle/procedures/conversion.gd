## `conversion` (design 41, batch 21), as the reference's: its user takes
## the type of its first move as its own, a type added after them kept
## (`retype()` of `battle_field.gd`).
extends WgMoveProcedure


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var first := (
		battle.moves.find(user.moves[0].move)
		if battle.moves != null and not user.moves.is_empty()
		else null
	)
	_BattleField.retype(battle, user, first.type if first != null else &"", true)
	return true
