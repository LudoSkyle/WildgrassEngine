## Mirror Herb, as the reference's: the stats a foe raised in an action (its
## own Swords Dance, or as it came in) rise as much for the holder once that
## action is over; outside an action (the end of the turn), at once: the
## item's banner, "{pokemon} used its Mirror Herb to mirror its opponent's
## stat changes!" (19:1253), each rise in order with its words, then the
## herb used up. A rise a foe took by a Mirror Herb of its own is not
## mirrored (`copying_rises` of `WgBattler`).
extends WgItemEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The rises seen since the last action: `{stat, stages}`, in order.
var _seen: Array[Dictionary] = []


func on_foe_stat_rise(battle: WgBattle, _foe: WgBattler, stat: StringName, stages: int) -> void:
	_seen.append({"stat": stat, "stages": stages})
	if battle._acting == null:
		on_post_action_event(battle)


func on_post_action_event(battle: WgBattle) -> void:
	var seen := _seen
	_seen = []
	if seen.is_empty() or not holder.on_field() or not holder.is_alive():
		return
	show_banner(battle)
	battle.say("wg.battle.mirror_herb", {"pokemon": holder.name()}, holder)
	holder.copying_rises = true
	for rise in seen:
		_BattleStatuses.change_stage(battle, holder, rise["stat"], rise["stages"], holder)
	holder.copying_rises = false
	_Items.use_up(battle, holder)
