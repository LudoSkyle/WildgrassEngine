## Liquid Voice (feature 33, step 6e'''b): the holder's sound moves are
## Water (`on_move_type_change`). The reference also turns the foe's
## sound moves on the holder.
extends WgAbilityEffect


func on_move_type_change(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove, type: StringName
) -> StringName:
	return &"water" if user == holder and move.has_flag(&"sound") else type
