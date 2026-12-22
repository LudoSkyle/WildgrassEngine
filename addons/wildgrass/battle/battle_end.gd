## How a battle ends (feature 33): judged once a side has no Pokémon able
## to fight, then finished, as the reference's: the trainer's words and
## money, Burmy's cloak, Natural Cure, Honey Gather and Pickup, the party
## written back. Each takes the battle.
extends RefCounted

const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")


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
## the ally's (step 8), unless the ally may win alone (`ally_can_win`).
static func able(battle: WgBattle, side: int) -> bool:
	var ally_too := side == 1 or battle.setup.ally_can_win
	return battle.sides[side].any(
		func(battler: WgBattler) -> bool:
			return (
				battler.is_alive()
				and not battler.pokemon.is_egg()
				and (ally_too or battler.trainer_index == 0)
			)
	)


## Ends `battle` with the result `how` (`won`, `lost`, `fled`, `caught`…).
static func finish(battle: WgBattle, how: StringName) -> void:
	battle.result = how
	_BattleTrainer.finish(battle, how)
	_BattleForms.cloak(battle)
	if how != &"lost":
		_cure_naturally(battle)
		_BattleItems.gather_honey(battle)
	if how == &"won":
		_BattleItems.pick_up(battle)
	battle.write_back_party()
	_BattleForms.settle(battle)


## Natural Cure (design 41, batch 39), as the reference's: as a battle ends
## but in a defeat, each of the player's own Pokémon whose own ability is
## Natural Cure is cured, on the field or not, unsaid and unseen (the
## battle is over: no `status` event).
static func _cure_naturally(battle: WgBattle) -> void:
	for battler: WgBattler in battle.sides[0]:
		if battler.trainer_index != 0 or battler.pokemon.ability != &"natural_cure":
			continue
		battler.status = &""
		battler.status_count = 0
		if battler.status_effect != null:
			battler.status_effect.kill()
		battler.status_effect = null
