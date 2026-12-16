## `heal_block` (design 39, batch 1): Heal Block. Each target heals
## nothing for 5 turns (the effect `heal_block`), "{pokemon} was prevented
## from healing!" (19:884); a second use renews the 5 turns and says it
## again. A target behind a doll (Substitute) its user's move meets, the
## user no Infiltrator, says "But it failed!" and is not blocked, as the
## main games; the reference's goes through the doll.
extends WgMoveProcedure

const _HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _Substitute.meets(user, target, move) and user.ability != &"infiltrator":
			battle.say("wg.battle.failed")
			continue
		var blocking := target.effect(&"heal_block")
		if blocking != null:
			blocking.counter = _HealBlock.TURNS
		else:
			target.add_effect(_HealBlock.new())
		battle.say("wg.battle.heal_blocked", {"pokemon": target.name()}, target)
	return true
