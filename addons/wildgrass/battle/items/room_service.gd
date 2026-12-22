## Room Service, as the main games: Trick Room on, its holder's Speed falls
## a stage, once the move that brought it is over or as the holder comes in
## under it; the item's banner, the stage's words, then the item used up.
## Kept while its Speed can't change (at its lowest).
extends WgItemEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_post_action_event(battle: WgBattle) -> void:
	if not holder.on_field() or not holder.is_alive():
		return
	if _BattleField.on_field(battle, &"trick_room") == null:
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"speed", -1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"speed", -1, holder)
	_Items.use_up(battle, holder)
