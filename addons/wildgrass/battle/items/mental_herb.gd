## Mental Herb (design 39, batch 2): once an action is over, its holder
## under a mental effect (`battle_mental.gd`): the item's banner, the herb
## used up, then every mental effect ends at once, each with its own words,
## as the main games; the reference's ends only the first. No line of its
## own: the reference's is past Studio's table.
extends WgItemEffect

const _BattleMental := preload("res://addons/wildgrass/battle/battle_mental.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


## Thrown by Fling, its holder freed of the same effects, as the
## reference's.
func on_flung(battle: WgBattle) -> void:
	_BattleMental.cure(battle, holder, _BattleMental.EFFECTS)


func on_post_action_event(battle: WgBattle) -> void:
	if not _BattleMental.has_any(holder, _BattleMental.EFFECTS):
		return
	show_banner(battle)
	_Items.use_up(battle, holder)
	_BattleMental.cure(battle, holder, _BattleMental.EFFECTS)
