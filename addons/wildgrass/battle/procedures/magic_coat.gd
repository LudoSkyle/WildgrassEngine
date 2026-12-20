## `magic_coat` (design 41, batch 20), as the reference's: for the turn,
## its user sends back the `reflectable` status moves reaching it
## (`effects/magic_coat.gd`): "{pokemon} shrouded itself with Magic Coat!"
## (19:761). "But it failed!" when its user acts last this turn.
extends WgMoveProcedure

const _MagicCoat := preload("res://addons/wildgrass/battle/effects/magic_coat.gd")


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if not super(battle, user, move):
		return false
	return battle.fighting().any(
		func(other: WgBattler) -> bool: return other.attack_order > user.attack_order
	)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.add_effect(_MagicCoat.new())
	battle.say("wg.battle.magic_coat", {"pokemon": user.name()}, user)
	return true
