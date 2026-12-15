## `heal_block` (design 39, batch 1): Heal Block. Each target heals
## nothing for 5 turns (the effect `heal_block`), "{pokemon} was prevented
## from healing!" (19:884). Nothing makes it fail, as the reference's; a
## second use renews the 5 turns and says it again.
extends WgMoveProcedure

const _HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var blocking := target.effect(&"heal_block")
		if blocking != null:
			blocking.counter = _HealBlock.TURNS
		else:
			target.add_effect(_HealBlock.new())
		battle.say("wg.battle.heal_blocked", {"pokemon": target.name()}, target)
	return true
