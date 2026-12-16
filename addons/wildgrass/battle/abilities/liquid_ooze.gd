## Liquid Ooze (design 39, batch 4): HP drained from its holder, by a move
## or by Leech Seed, hurt the drainer instead, as much as it would have
## got back (Big Root's × 1.3 too), full or under Heal Block too: its
## banner, the drainer's HP, then "{pokemon} sucked up the liquid ooze!"
## (19:457) before it may faint. As the main games: Leech Seed's drain
## too, and nothing on a drainer with Magic Guard, which gets no HP back
## either; the reference's spares the seed's drainer and hurts Magic
## Guard.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_drain_prevention(
	battle: WgBattle, user: WgBattler, target: WgBattler, amount: int
) -> StringName:
	if target != holder:
		return &""
	if _BattleAbilities.hurt_indirectly(user):
		show_banner(battle)
		var said: Array[WgBattleEvent] = [
			WgBattleEvent.message(user.key("wg.battle.liquid_ooze"), {"pokemon": user.name()}, user)
		]
		battle.hurt(user, amount, &"", said)
	return PREVENT
