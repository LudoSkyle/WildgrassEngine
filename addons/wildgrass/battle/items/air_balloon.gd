## Air Balloon (held items, batch 4), as the reference's: its holder,
## coming out off the ground, "{pokemon} floats in the air with its Air
## Balloon!" (19:408); Ground moves but status moves don't affect it,
## Thousand Arrows aside, while nothing holds it on the ground (Gravity, an
## Iron Ball, Smack Down: `battle_field.gd`), whatever the user's ability.
## The first blow of a move it takes, "{pokemon}'s Air Balloon popped!"
## (19:411), and the balloon is gone for good, even when that blow knocks
## it out, unless the blow ends the battle.
extends WgItemEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _Levitate := preload("res://addons/wildgrass/battle/abilities/levitate.gd")


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder or not with.is_alive() or battle.is_grounded(with):
		return
	battle.say("wg.battle.air_balloon", {"pokemon": with.name()}, with)


func on_move_ability_immunity(
	battle: WgBattle, _user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.type != &"ground" or move.category == WgMove.Category.STATUS:
		return false
	return move.id not in _Levitate.REACHING and not battle.is_grounded(holder)


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null:
		return
	if target.held_item != name or not _BattleField.can_go_on(battle):
		return
	battle.say("wg.battle.air_balloon_popped", {"pokemon": target.name()}, target)
	_Items.use_up(battle, target)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
