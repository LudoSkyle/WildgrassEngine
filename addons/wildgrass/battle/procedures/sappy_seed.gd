## `sappy_seed` (spec MOV-423): `basic`, then its target is seeded as
## by Leech Seed (`plant()` of `leech_seed.gd`), as the reference's; not one
## fainted, of the Grass type, seeded already, or whose doll took the blow,
## unsaid, nor one with a Covert Cloak.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _CovertCloak := preload("res://addons/wildgrass/battle/items/covert_cloak.gd")
const _LeechSeed := preload("res://addons/wildgrass/battle/procedures/leech_seed.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if (
			target.is_alive()
			and not target.has_type(&"grass")
			and target.effect(&"leech_seed") == null
			and not _CovertCloak.keeps_off(battle, user, target, move)
		):
			_LeechSeed.plant(battle, user, move, target)
	return true
