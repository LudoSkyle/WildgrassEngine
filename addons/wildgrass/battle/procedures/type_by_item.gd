## `type_by_item` (design 41, batch 8): `basic`, of the type its user's held
## item gives, as the reference's: Judgment by a plate (the `battle`
## config's `plate_types`), Multi-Attack by a memory (`memory_types`);
## Normal with another item or none. The item held is read, so Klutz,
## Embargo and Magic Room don't change it, as the reference's. The move
## played is a copy of it with that type (`played_move()`), which no
## effect changes (`type_kept`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## The config's table each move reads, by its effect.
const TABLES: Dictionary[StringName, StringName] = {
	&"judgment": &"plate_types",
	&"multi_attack": &"memory_types",
}


func _init() -> void:
	type_kept = true


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var played := move.duplicate() as WgMove
	played.type = type_of(battle, user, move)
	return played


## The type `user`'s held item gives `move`.
func type_of(battle: WgBattle, user: WgBattler, move: WgMove) -> StringName:
	var table: Dictionary = battle.config.get(TABLES.get(move.effect, &"plate_types"))
	return StringName(table.get(String(user.held_item), "normal"))
