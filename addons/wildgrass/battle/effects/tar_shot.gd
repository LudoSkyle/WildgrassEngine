## Tar Shot's (spec MOV-443), as the reference's: the Fire type hits its
## holder twice as hard, the factor on its first type doubled (two types
## not each). Gone when its holder leaves.
extends WgBattleEffect

## The type hitting harder, and by how much.
const TYPE := &"fire"
const FACTOR := 2.0


func _init(battle: WgBattle) -> void:
	name = &"tar_shot"
	current_battle = battle


func type_factor(type: StringName, defending: StringName) -> float:
	if type != TYPE or defending != holder.types[0]:
		return -1.0
	return current_battle.types.factor(type, [defending]) * FACTOR
