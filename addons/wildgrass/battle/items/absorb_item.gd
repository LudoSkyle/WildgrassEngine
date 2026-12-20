## Luminous Moss, Snowball, Absorb Bulb, Cell Battery (held items, batch
## 4), as the reference's: a blow of a move of the item's type on its
## standing holder shows the item's banner, raises a stat a stage, then the
## item is used up; only if that stat can change (Contrary turning it).
extends WgItemEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## Each item's type of move.
const TYPES: Dictionary[StringName, StringName] = {
	&"luminous_moss": &"water",
	&"snowball": &"ice",
	&"absorb_bulb": &"water",
	&"cell_battery": &"electric",
}
## Each item's stat.
const STATS: Dictionary[StringName, StringName] = {
	&"luminous_moss": &"special_defense",
	&"snowball": &"attack",
	&"absorb_bulb": &"special_attack",
	&"cell_battery": &"attack",
}


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or move == null or move.type != TYPES.get(name):
		return
	var stat := STATS[name]
	if not _BattleStatuses.stage_changes(battle, holder, stat, 1):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, stat, 1)
	_Items.use_up(battle, holder)
