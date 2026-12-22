## `raging_bull`: `brick_break`, of the type its user's form gives it (the
## `battle` config's `form_moves`: Paldean Tauros), which no effect changes.
extends "res://addons/wildgrass/battle/procedures/brick_break.gd"

const _ByForm := preload("res://addons/wildgrass/battle/procedures/by_form.gd")


func _init() -> void:
	type_kept = true


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	return _ByForm.typed(battle, user, move)
