## Opportunist: the stats a foe raised in an action rise as much for its
## holder once that action is over, those of one stat added up; outside an
## action (the end of the turn), at once: its banner, each rise with its
## words. A rise a foe took by copying (its own Opportunist, a Mirror Herb)
## is not copied (`copying_rises` of `WgBattler`). A foe's Focus Energy or
## Dragon Cheer too, as the reference's: its banner, "{pokemon} is getting
## pumped!".
## Why: The reference copies each rise as it happens, in the move.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _DragonCheer := preload("res://addons/wildgrass/battle/effects/dragon_cheer.gd")
const _FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")

## The rises seen since the last action, by stat, in order.
var _seen: Dictionary[StringName, int] = {}
## The focus a foe took since, null if none.
var _focus: WgBattleEffect


func on_foe_stat_rise(battle: WgBattle, _foe: WgBattler, stat: StringName, stages: int) -> void:
	_seen[stat] = _seen.get(stat, 0) + stages
	if battle._acting == null:
		on_post_action_event(battle)


func on_foe_focus(_battle: WgBattle, _foe: WgBattler, focus: WgBattleEffect) -> void:
	_focus = focus


func on_post_action_event(battle: WgBattle) -> void:
	var seen := _seen
	var focus := _focus
	_seen = {}
	_focus = null
	if not holder.on_field() or not holder.is_alive():
		return
	if holder.effect(&"focus_energy") != null:
		focus = null
	if seen.is_empty() and focus == null:
		return
	show_banner(battle)
	holder.copying_rises = true
	for stat in seen:
		_BattleStatuses.change_stage(battle, holder, stat, seen[stat], holder)
	if focus is _DragonCheer:
		_FocusEnergy.take(battle, holder, _DragonCheer.new(battle, holder))
	elif focus != null:
		_FocusEnergy.take(battle, holder, _FocusEnergy.new(battle, holder))
	holder.copying_rises = false
