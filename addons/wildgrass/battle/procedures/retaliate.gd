## `retaliate` (design 41, batch 4): twice the power when a Pokémon of its
## user's own team fainted last turn by losing its HP (their
## `damage_taken`), as the reference's but for the team read.
##
## Why: Better than the reference: the main games read its user's own
## team, as two of the three wikis state and none contradicts; the
## reference reads the player's team whoever uses it.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(battle: WgBattle, user: WgBattler, _target: WgBattler) -> bool:
	for member: WgBattler in battle.sides[user.side]:
		if member.trainer_index != user.trainer_index:
			continue
		for taken in member.damage_on(battle.turn - 1):
			if taken["ko"]:
				return true
	return false
