## `population_bomb`: `triple_kick`, up to ten blows of the same power, 4 to
## 10 drawn with the Loaded Dice. Its effectiveness is said at the tenth
## blow, or at the one its target faints from.
extends "res://addons/wildgrass/battle/procedures/triple_kick.gd"

const MOST := 10
## The fewest blows with the Loaded Dice.
const DICE_LEAST := 4


func kicks(battle: WgBattle, user: WgBattler) -> int:
	if user.ability != &"skill_link" and user.active_item(battle) == &"loaded_dice":
		return battle.random.randi_range(DICE_LEAST, MOST)
	return MOST


func kick_power(move: WgMove, _kick: int) -> int:
	return move.power


func told_at(last: bool, target: WgBattler, dealt: int) -> bool:
	return last or dealt >= target.hp
