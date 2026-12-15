## `struggle` (feature 33): `basic`, then its user loses max HP / 4 (the
## `battle` config's `struggle_recoil`), as a recoil; a Magic Guard too, as
## the main games.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var landed := super(battle, user, move, targets)
	if landed:
		var said: Array[WgBattleEvent] = [
			WgBattleEvent.message(user.key("wg.battle.recoil"), {"pokemon": user.name()}, user)
		]
		@warning_ignore("integer_division")
		battle.hurt(user, maxi(user.max_hp / battle.config.struggle_recoil, 1), &"", said)
	return landed
