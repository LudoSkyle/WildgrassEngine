## `struggle` (feature 33): `basic`, then its user loses max HP / 4 (the
## `battle` config's `struggle_recoil`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var hit := super(battle, user, move, targets)
	if hit and user.is_alive():
		@warning_ignore("integer_division")
		battle.hurt(user, maxi(user.max_hp / battle.config.struggle_recoil, 1))
		battle.say("wg.battle.recoil", {"pokemon": user.name()}, user)
	return hit
