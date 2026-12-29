## A battle's battlers, made as it is: one for each Pokémon of its setup,
## with its trainer, its status's effect and its held item's form. Takes
## the battle.
extends RefCounted

const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


## Fills the battle's sides from its setup, in party order. A Safari
## battle's party stays out of it.
static func fill(battle: WgBattle) -> void:
	var setup := battle.setup
	for side: int in [1] if setup.safari else [0, 1]:
		for index in setup.sides[side].size():
			var pokemon: WgPokemon = setup.sides[side][index]
			var battler := WgBattler.of(pokemon, side, index)
			var owners: Array = setup.trainer_indexes[side]
			battler.trainer_index = int(owners[index]) if index < owners.size() else 0
			battler.wild = side == 1 and setup.kind == &"wild"
			battler.status_effect = _BattleStatuses.make_status(battle, battler, battler.status)
			_BattleForms.by_held_item(battle, battler)
			battle.sides[side].append(battler)
