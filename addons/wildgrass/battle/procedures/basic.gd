## `basic` (feature 33): damage to each target, then its added effect once
## for all, drawn on `effect_chance` (0: always).
extends WgMoveProcedure


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var hit := false
	for target in targets:
		if not target.is_alive():
			continue
		var critical := _BattleFormulas.is_critical(battle, user, target, move)
		var dealt := battle.damage(user, target, move, critical)
		_BattleFormulas.hurt_by_move(
			battle, target, dealt, critical, _BattleFormulas.type_factor(battle, move.type, target)
		)
		hit = true
	return hit


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var chance := float(move.effect_chance if move.effect_chance > 0 else 100)
	for effect in battle.each_effects([user]):
		chance *= effect.effect_chance_modifier(move)
	return _BattleFormulas.chance(battle, chance)
