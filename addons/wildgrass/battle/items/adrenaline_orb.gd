## Adrenaline Orb, as the main games: a foe's Intimidate having changed its
## holder's Attack (`intimidate.gd`), the item's banner, Speed +1, the orb
## used up. Kept while its Speed can't change (at its highest; at its
## lowest with Contrary).
extends WgItemEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func intimidated(battle: WgBattle) -> void:
	if not _BattleStatuses.stage_changes(battle, holder, &"speed", 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"speed", 1, holder)
	_Items.use_up(battle, holder)
