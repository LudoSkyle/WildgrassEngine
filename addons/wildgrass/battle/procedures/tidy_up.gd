## `tidy_up` (design 39, batch 5): Tidy Up, as the reference's: its stages
## (its user's Attack and Speed up one), then, for each Pokémon on the
## field, the player's first, what Rapid Spin takes away from it (a bind,
## Leech Seed) and its doll (silently, its picture back), then the hazards
## on its side, each with its words.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	for battler in battle.fighting():
		for effect: WgBattleEffect in battler.effects.duplicate():
			if effect.rapid_spin_affected() or effect.name == &"substitute":
				_BattleStatuses.remove_effect(battle, battler.effects, effect)
		var side: Array = battle.side_effects[battler.side]
		for effect: WgBattleEffect in side.duplicate():
			if effect.rapid_spin_affected():
				_BattleStatuses.remove_effect(battle, side, effect)
	return true
