## `ivy_cudgel`: `type_by_item`, by the mask its user holds (the `battle`
## config's `mask_types`), else the move's own type.
extends "res://addons/wildgrass/battle/procedures/type_by_item.gd"


func type_of(battle: WgBattle, user: WgBattler, move: WgMove) -> StringName:
	return StringName(battle.config.mask_types.get(String(user.held_item), String(move.type)))
