## `assurance` (design 41, batch 4), as the reference's: twice the power
## on a target that lost HP this turn, whatever hurt it (its
## `damage_taken`), a blow its doll took aside.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return not target.damage_on(battle.turn).is_empty()
