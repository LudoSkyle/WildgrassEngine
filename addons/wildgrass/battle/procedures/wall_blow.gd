## `glitzy_glow` and `baddy_bad` (spec MOV-420): `basic`, then Light
## Screen or Reflect raised on its user's side as the move itself raises it
## (`raise()` of `reflect.gd`), as the reference's; nothing more, unsaid,
## when the side has it already or a doll took the blow.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Reflect := preload("res://addons/wildgrass/battle/procedures/reflect.gd")

## The wall each raises, by the move's `effect`.
const WALLS: Dictionary[StringName, StringName] = {
	&"glitzy_glow": &"light_screen",
	&"baddy_bad": &"reflect",
}


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if WALLS.has(move.effect):
		_Reflect.raise(battle, user, WALLS[move.effect])
	return true
