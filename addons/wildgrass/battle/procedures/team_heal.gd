## `life_dew` and `jungle_healing` (spec MOV-432): `heal`, a quarter of the
## max HP of each of its targets, its user and its allies on the field;
## Jungle Healing then cures the status of each, as the reference's.
extends "res://addons/wildgrass/battle/procedures/heal.gd"


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.effect != &"jungle_healing":
		return super(battle, user, move, targets)
	# Each healed, then cured, before the next.
	for target in targets:
		var one: Array[WgBattler] = [target]
		super(battle, user, move, one)
		if not target.status.is_empty():
			battle.cure(target, true)
	return true


## Jungle Healing: a status to cure counts too.
func helps(target: WgBattler, move: WgMove) -> bool:
	return (
		super(target, move) or (move.effect == &"jungle_healing" and not target.status.is_empty())
	)


func amount_of(_battle: WgBattle, target: WgBattler, _move: WgMove) -> int:
	@warning_ignore("integer_division")
	return target.max_hp / 4
