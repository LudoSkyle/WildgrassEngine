## `revenge` (design 41, batch 4), as the reference's, Avalanche's too:
## twice the power on a target that hurt its user this turn (its
## `damage_taken`), a blow its doll took aside.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(battle: WgBattle, user: WgBattler, target: WgBattler) -> bool:
	for taken in user.damage_on(battle.turn):
		if WgBattler.dealer(taken) == target:
			return true
	return false
