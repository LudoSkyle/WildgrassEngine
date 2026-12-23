## `salt_cure` and `syrup_bomb` (specs MOV-441, MOV-442), as the
## reference's: `basic`, then their target is coated, their words said,
## what follows at each end of turn their effect's (`effects/salt_cure.gd`,
## `effects/syrup_bomb.gd`); not one coated already, fainted, or whose doll
## took the blow, unsaid, nor by Salt Cure one with a Covert Cloak.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _CovertCloak := preload("res://addons/wildgrass/battle/items/covert_cloak.gd")
const _SaltCure := preload("res://addons/wildgrass/battle/effects/salt_cure.gd")
const _SyrupBomb := preload("res://addons/wildgrass/battle/effects/syrup_bomb.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var syrup := move.effect == &"syrup_bomb"
	for target in targets:
		if not target.is_alive() or target.effect(move.effect) != null:
			continue
		if not syrup and _CovertCloak.keeps_off(battle, user, target, move):
			continue
		target.add_effect(_SyrupBomb.new(user) if syrup else _SaltCure.new(move))
		battle.say(
			"wg.battle.syrup_bomb" if syrup else "wg.battle.salt_cure",
			{"pokemon": target.name()},
			target
		)
	return true
