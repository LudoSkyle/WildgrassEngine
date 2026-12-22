## `triple_arrows`: `basic`, its statuses then its stages each drawn apart,
## for each target, its user's effects counting (Serene Grace).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const STATUS_CHANCE := 30.0
const STATS_CHANCE := 50.0


func _init() -> void:
	sure_effect = true


func deal_status(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	return super(battle, user, move, _drawn(battle, user, move, targets, STATUS_CHANCE))


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	return super(battle, user, move, _drawn(battle, user, move, targets, STATS_CHANCE))


## Those of `targets` a draw of `chance` in 100 picks.
static func _drawn(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler], chance: float
) -> Array[WgBattler]:
	for effect in battle.each_effects([user]):
		chance *= effect.effect_chance_modifier(move)
	var found: Array[WgBattler] = []
	for target in targets:
		if _BattleFormulas.chance(battle, chance):
			found.append(target)
	return found
