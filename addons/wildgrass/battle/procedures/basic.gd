## `basic` (feature 33): damage to each target, then its added effect,
## drawn on `effect_chance` (0: always) for each target; sure, no draw,
## with `sure_effect`.
extends WgMoveProcedure

## True if its added effect always works, no draw taken, as the reference's
## sure-effect moves (design 41): Thief, Pay Day, Feint, Knock Off…
var sure_effect := false


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var landed := false
	for target in targets:
		if not target.is_alive():
			continue
		hit(battle, user, move, target)
		landed = true
	return landed


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if sure_effect:
		return true
	var chance := float(move.effect_chance if move.effect_chance > 0 else 100)
	for effect in battle.each_effects([user]):
		chance *= effect.effect_chance_modifier(move)
	return _BattleFormulas.chance(battle, chance)
