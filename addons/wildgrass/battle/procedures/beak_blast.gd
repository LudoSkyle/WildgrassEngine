## `beak_blast` (design 41, batch 16), as the reference's: at the start of
## the turn, "{pokemon} started heating up its beak!" (59:1880); till its
## user moves, a contact move hitting it burns its user
## (`effects/beak_blast.gd`).
extends "res://addons/wildgrass/battle/procedures/prepared.gd"

const _BeakBlast := preload("res://addons/wildgrass/battle/effects/beak_blast.gd")


func mark(_move: WgMove) -> WgBattleEffect:
	return _BeakBlast.new()


func said() -> String:
	return "wg.battle.beak_blast.heating"


func focused(_battle: WgBattle, _user: WgBattler) -> bool:
	return true
