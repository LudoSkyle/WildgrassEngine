## `last_respects`: `basic`, its power once more for each time a Pokémon of
## its user's trainer fainted in the battle, one revived counting again; 101
## times at most.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const MOST := 101


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var fallen := 0
	for battler: WgBattler in battle.sides[user.side]:
		if battler.trainer_index != user.trainer_index:
			continue
		for taken in battler.damage_taken:
			fallen += int(taken["ko"])
	return super(battle, user, target, move) * mini(fallen + 1, MOST)
