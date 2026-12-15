## `struggle` (feature 33): `basic`, then its user loses max HP / 4 (the
## `battle` config's `struggle_recoil`), as a recoil; none after a blow a
## doll took, as the reference's (`RECOIL_FROM_A_DOLL` of the formulas).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var landed := super(battle, user, move, targets)
	if landed and (_BattleFormulas.RECOIL_FROM_A_DOLL or not _BattleFormulas.doll_took(battle)):
		_BattleHealth.recoil(battle, user, user.max_hp, battle.config.struggle_recoil)
	return landed
