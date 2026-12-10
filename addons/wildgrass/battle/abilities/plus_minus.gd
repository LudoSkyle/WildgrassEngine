## Plus and Minus (feature 33, step 8): the holder's Sp. Atk × 1.5 while
## its ally on the field has Plus or Minus, as the reference's.
extends WgAbilityEffect

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
## The abilities that raise each other.
const PARTNERS: Array[StringName] = [&"plus", &"minus"]


func stat_modifier(stat: StringName) -> float:
	var battle := current_battle
	if stat != &"special_attack" or battle == null:
		return 1.0
	for ally in _BattleTargets.allies_of(battle, holder):
		if ally.ability in PARTNERS:
			return 1.5
	return 1.0
