## `aura_wheel`: `self_stat`, of the type its user's form gives it (the
## `battle` config's `form_moves`: a hungry Morpeko), which no effect
## changes; Morpeko's alone (`one_species_moves`).
extends "res://addons/wildgrass/battle/procedures/self_stat.gd"

const _ByForm := preload("res://addons/wildgrass/battle/procedures/by_form.gd")


func _init() -> void:
	type_kept = true


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	return _ByForm.typed(battle, user, move)
