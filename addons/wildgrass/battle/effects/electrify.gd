## Electrify's (design 41, batch 28), as the reference's: till the end of
## the turn, its holder's moves turn Electric (`on_move_type_change()`).
## It ends unsaid.
## Why: Better than the reference: it has its own name; the reference's
## shares Soak's mark, so a soaked target couldn't be electrified.
extends WgBattleEffect


func _init() -> void:
	name = &"electrify"
	counter = 1


func on_move_type_change(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove, type: StringName
) -> StringName:
	return &"electric" if user == holder else type
