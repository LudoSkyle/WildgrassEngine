## A battle's battlers, made as it is: one for each Pokémon of its setup,
## with its trainer, its status's effect and its held item's form. Takes
## the battle.
extends RefCounted

const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")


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
			if not battler.status.is_empty() and WgBattle.STATUS_EFFECTS.has(battler.status):
				battler.status_effect = WgBattle.STATUS_EFFECTS[battler.status].new(battle, battler)
			_BattleForms.by_held_item(battle, battler)
			battle.sides[side].append(battler)
