## Magnet Rise (design 39), as the reference's: its holder floats
## (`is_grounded()` of `battle_field.gd`) till the end of the fifth turn,
## the one it came included: a Ground move but a status one doesn't affect
## it, nor do the hazards on the ground, unless it is held down (an Iron
## Ball). Thousand Arrows reaches it (`REACHING` of `levitate.gd`). As it
## ends, "{pokemon}'s electromagnetism wore off!". Passed by Baton Pass,
## anew; gone when its holder leaves.
extends WgBattleEffect

const _Levitate := preload("res://addons/wildgrass/battle/abilities/levitate.gd")
## The turns it lasts, the end of the turn it came included.
const TURNS := 5


func _init() -> void:
	name = &"magnet_rise"
	counter = TURNS


## Passed by Baton Pass, as the reference's: a new one, its five turns.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new() as WgBattleEffect


func on_move_ability_immunity(
	battle: WgBattle, _user: WgBattler, _target: WgBattler, move: WgMove
) -> bool:
	if move.type != &"ground" or move.category == WgMove.Category.STATUS:
		return false
	return move.id not in _Levitate.REACHING and not battle.is_grounded(holder)


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.magnet_rise.ended", {"pokemon": holder.name()}, holder)
