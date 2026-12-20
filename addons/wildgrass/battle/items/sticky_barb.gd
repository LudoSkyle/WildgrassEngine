## Sticky Barb (held items, batch 4), as the reference's: at each end of
## turn, a standing holder without Magic Guard loses an eighth of its max
## HP (at least 1), "{pokemon} is hurt by its {item}!" (19:1044) before it
## may faint, no banner. A blow of a move making contact with it goes to
## its user holding nothing, silently, even when that blow knocks the
## holder out, unless the battle ends.
extends WgItemEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The max HP lost, divided by this.
const PART := 8


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.on_field() or not holder.is_alive():
		return
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			holder.key("wg.battle.hurt_by_item"),
			{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
			holder
		)
	]
	@warning_ignore("integer_division")
	battle.hurt(holder, maxi(holder.max_hp / PART, 1), &"", said)


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null:
		return
	if not _BattleField.makes_contact(launcher, move) or not _BattleField.can_go_on(battle):
		return
	if not launcher.held_item.is_empty():
		return
	_Items.change_item(battle, launcher, name, null, null)
	_Items.change_item(battle, target, &"", null, null)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
