## Ion Deluge's (design 41, batch 12), as the reference's: on the field
## till the end of the turn, a Normal move turns Electric
## (`on_move_type_change()`), unless its procedure keeps its type. Plasma
## Fists brings it (`bring()` of its procedure); it ends unsaid.
extends WgBattleEffect


func _init() -> void:
	name = &"ion_deluge"
	counter = 1


func on_move_type_change(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove, type: StringName
) -> StringName:
	return &"electric" if type == &"normal" else type
