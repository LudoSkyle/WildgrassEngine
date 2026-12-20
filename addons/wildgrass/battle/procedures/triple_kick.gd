## `triple_kick` (design 41, batch 7): three kicks, the move's power times
## the kick's number (10, 20, 30), each its own critical hit and random
## factor. Before the second and third, its accuracy drawn again for each
## target (not with Skill Link or the Loaded Dice): a target dodging is
## left out ("{pokemon} avoided the attack!"), none left ends the kicks.
## They end too once a target or its user faints. The effectiveness is
## said at the third kick only, as the reference's; then "Hit {count}
## time(s)!". It goes on past a doll, as the multi-hit moves.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Its kicks.
const KICKS := 3


func _init() -> void:
	goes_past_dolls = true
	strikes_many = true


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var kicked: Array[WgBattler] = targets.duplicate()
	var count := 0
	while count < KICKS and user.is_alive() and kicked.all(_alive):
		if count > 0:
			kicked = _still_hit(battle, user, move, kicked)
			if kicked.is_empty():
				break
		count += 1
		if count > 1:
			# Its animation again for each blow after the first, as the reference's.
			animate(battle, user, move, kicked)
		var kick := move.duplicate() as WgMove
		kick.power = move.power * count
		for target in kicked:
			var critical := is_critical(battle, user, target, move)
			_BattleFormulas.hurt_by_move(
				battle,
				user,
				move,
				target,
				damage_of(battle, user, target, kick, critical),
				critical,
				effectiveness_of(battle, user, target, move),
				count == KICKS
			)
	battle.say("wg.battle.hit_times", {"count": count, "plural": count != 1})
	return user.is_alive()


## The targets its next kick reaches, each one's accuracy drawn, as the
## reference's: all with Skill Link or the Loaded Dice.
func _still_hit(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> Array[WgBattler]:
	if user.ability == &"skill_link" or user.active_item(battle) == &"loaded_dice":
		return targets
	var hit: Array[WgBattler] = []
	for target in targets:
		if _BattleFormulas.hits(battle, chance_of_hit(battle, user, target, move)):
			hit.append(target)
		else:
			battle.say("wg.battle.avoided", {"pokemon": target.name()}, target)
	return hit


func _alive(target: WgBattler) -> bool:
	return target.is_alive()
