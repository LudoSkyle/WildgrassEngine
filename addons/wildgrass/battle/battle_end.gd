## How a battle ends (feature 33): judged once a side has no Pokémon able
## to fight, then finished, as the reference's: the trainer's words and
## money, Honey Gather and Pickup, the party written back. Each takes the
## battle.
extends RefCounted

const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")


## Ends `battle` once a side has no Pokémon able to fight; the foes
## knocked out give their experience first if `give` or none is left (with
## none of the player's left, none would gain).
static func check_over(battle: WgBattle, give := true) -> void:
	if battle.is_over():
		return
	if give or not able(battle, 1):
		_BattleExperience.give_experience(battle)
	if not able(battle, 0):
		finish(battle, &"lost")
	elif not able(battle, 1):
		finish(battle, &"won")


## Whether `side` has a Pokémon able to fight: the player's own only, not
## the ally's (step 8).
static func able(battle: WgBattle, side: int) -> bool:
	return battle.sides[side].any(
		func(battler: WgBattler) -> bool:
			return (
				battler.is_alive()
				and not battler.pokemon.is_egg()
				and (side == 1 or battler.trainer_index == 0)
			)
	)


## Ends `battle` with the result `how` (`won`, `lost`, `fled`, `caught`…).
static func finish(battle: WgBattle, how: StringName) -> void:
	battle.result = how
	_BattleTrainer.finish(battle, how)
	if how != &"lost":
		_BattleItems.gather_honey(battle)
	if how == &"won":
		_BattleItems.pick_up(battle)
	battle.write_back_party()
