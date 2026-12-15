## `recoil` (feature 33): `basic`, then its user loses the damage it dealt
## each target / its factor (the `battle` config's `recoil_factors`, else
## `recoil_factor`), at least 1; none after a blow a doll took, as the
## reference's (`RECOIL_FROM_A_DOLL` of the formulas).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var landed := false
	for target in targets:
		if not target.is_alive():
			continue
		var dealt := hit(battle, user, move, target)
		landed = true
		if _BattleFormulas.doll_took(battle) and not _BattleFormulas.RECOIL_FROM_A_DOLL:
			continue
		dealt = _BattleFormulas.dealt_for(battle, dealt, true)
		_BattleHealth.recoil(
			battle,
			user,
			dealt,
			battle.config.recoil_factors.get(String(move.id), battle.config.recoil_factor)
		)
	return landed
