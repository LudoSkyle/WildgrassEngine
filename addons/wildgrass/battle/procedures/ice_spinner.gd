## `ice_spinner` and `steel_roller` (spec MOV-425): `basic`, then the
## terrain ends with its words, as the reference's; Steel Roller, "But it
## failed!" with no terrain on. The terrain stays when a doll took the
## blow.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")


func _init() -> void:
	sure_effect = true


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if move.effect == &"steel_roller" and battle.terrain == null:
		return false
	return super(battle, user, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var terrain := battle.terrain as _Terrain
	if terrain != null:
		terrain.end(battle)
	return true
