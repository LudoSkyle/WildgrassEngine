## `multi_hit` (feature 33): `basic`, its blows drawn from the `battle`
## config's `multi_hit_counts` (2 to 5). Each blow draws its own critical
## hit and random factor; they stop once a target or its user faints. The
## effectiveness is said at the last blow that lands (the reference says it
## at the last one drawn only: never when the target faints before), then
## "Hit {count} time(s)!". Its added effect once, after, if its user stands,
## its targets kept whether a doll took their blows or not (Substitute).
## Once a doll faded, the next blows hit its Pokémon.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func _init() -> void:
	goes_past_dolls = true


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var planned := blows(battle, user, move)
	var count := 0
	while count < planned and user.is_alive() and _all_alive(targets):
		count += 1
		for target in targets:
			var critical := is_critical(battle, user, target, move)
			var dealt := damage_of(battle, user, target, move, critical)
			_BattleFormulas.hurt_by_move(
				battle,
				user,
				move,
				target,
				dealt,
				critical,
				effectiveness_of(battle, user, target, move),
				count == planned or dealt >= target.hp
			)
	battle.say("wg.battle.hit_times", {"count": count, "plural": count != 1})
	return user.is_alive()


## How many blows: one of the config's `multi_hit_counts`, drawn.
func blows(battle: WgBattle, _user: WgBattler, _move: WgMove) -> int:
	var counts := battle.config.multi_hit_counts
	return counts[battle.random.randi_range(0, counts.size() - 1)]


static func _all_alive(targets: Array[WgBattler]) -> bool:
	for target in targets:
		if not target.is_alive():
			return false
	return true
