## `techno_blast` (design 41, batch 8): `basic`; Genesect's alone (the
## `battle` config's `one_species_moves`: "But it failed!" from another),
## of the type its drive gives (`drive_types`), as the reference's drives:
## the item that works is read (`active_item()`), so Klutz, Embargo and
## Magic Room leave it Normal. The move played is a copy of it with that
## type (`played_move()`); its user's effects may still change it.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var drive := String(user.active_item(battle))
	if not battle.config.drive_types.has(drive):
		return move
	var played := move.duplicate() as WgMove
	played.type = StringName(battle.config.drive_types[drive])
	return played
