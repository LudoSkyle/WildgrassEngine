## `psychic_noise` (Psychic Noise, design 39): `basic`, then, as the
## reference's, each target it hurt, alive, is under Heal Block (the
## effect `heal_block`), "{pokemon} was prevented from healing!" (19:884),
## for `TURNS` turns counting this one, as the main games (the reference's:
## 3); one under it already keeps the longer. An Aroma Veil, the target's
## or an ally's, keeps it off, its banner then "{pokemon} is protected by
## Aroma Veil!" (19:1183), unless the user breaks the mold; a Covert Cloak
## keeps it off its holder, as the main games; the blow still hurts.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleMental := preload("res://addons/wildgrass/battle/battle_mental.gd")
const _CovertCloak := preload("res://addons/wildgrass/battle/items/covert_cloak.gd")
const _HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

const TURNS := 2


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not target.is_alive():
			continue
		if _CovertCloak.keeps_off(battle, user, target, move):
			continue
		var veil := _BattleMental.veil_of(battle, target)
		if veil != null and not _BattleAbilities.breaks_the_mold(battle, user, veil.holder):
			veil.show_banner(battle)
			battle.say("wg.battle.aroma_veil.protected", {"pokemon": target.name()}, target)
			continue
		var blocking := target.effect(&"heal_block")
		if blocking != null:
			blocking.counter = maxi(blocking.counter, TURNS)
		else:
			var block := _HealBlock.new()
			block.counter = TURNS
			target.add_effect(block)
		battle.say("wg.battle.heal_blocked", {"pokemon": target.name()}, target)
	return true
