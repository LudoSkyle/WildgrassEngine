## `multi_hit` (feature 33): `basic`, its blows drawn from the `battle`
## config's `multi_hit_counts` (2 to 5). Each blow draws its own critical
## hit and random factor; they stop once a target or its user faints. The
## effectiveness is said at the last blow that lands (the reference says it
## at the last one drawn only: never when the target faints before), then
## "Hit {count} time(s)!". Its added effect once, after, if its user stands,
## its targets kept whether a doll took their blows or not (Substitute);
## drawn after each blow on a target still standing for one of
## `EFFECT_EACH_BLOW` (Twineedle), as the main games. Once a doll faded,
## the next blows hit its Pokémon.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## The moves whose added effect is drawn after each blow.
const EFFECT_EACH_BLOW: Array[StringName] = [&"twineedle"]
## The ability giving it its most blows.
const SKILL_LINK := &"skill_link"
## The item giving it one of its two most.
const LOADED_DICE := &"loaded_dice"


func _init() -> void:
	goes_past_dolls = true
	strikes_many = true


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var planned := blows(battle, user, move)
	var count := 0
	while count < planned and user.is_alive() and _all_alive(targets):
		count += 1
		if count > 1:
			# Its animation again for each blow after the first, as the reference's.
			animate(battle, user, move, targets)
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
			if move.id in EFFECT_EACH_BLOW and target.is_alive():
				_effect_on(battle, user, move, target)
	battle.say("wg.battle.hit_times", {"count": count, "plural": count != 1})
	return user.is_alive()


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	return move.id not in EFFECT_EACH_BLOW and super(battle, user, move, targets)


## How many blows: the most of the config's `multi_hit_counts` for a
## Skill Link user, as the reference's 5 (design 41, batch 38); else one
## of them, drawn, among its two highest numbers (4 or 5) for a holder of
## Loaded Dice, one as likely as the other, as the main games.
func blows(battle: WgBattle, user: WgBattler, _move: WgMove) -> int:
	var counts := battle.config.multi_hit_counts
	if user.ability == SKILL_LINK:
		return counts.max()
	if user.active_item(battle) == LOADED_DICE:
		var most: int = counts.max()
		return battle.random.randi_range(maxi(most - 1, counts.min()), most)
	return counts[battle.random.randi_range(0, counts.size() - 1)]


static func _all_alive(targets: Array[WgBattler]) -> bool:
	for target in targets:
		if not target.is_alive():
			return false
	return true


## Its added effect drawn on `target` after a blow, as `proceed()` would
## (Sheer Force takes it off).
func _effect_on(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler) -> void:
	var one: Array[WgBattler] = [target]
	if user.ability == &"sheer_force" and has_added_effect(user, move):
		return
	if super.effect_working(battle, user, move, one) and deal_status(battle, user, move, one):
		deal_stats(battle, user, move, one)
