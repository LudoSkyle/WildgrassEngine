## Flame Orb and Toxic Orb (held items, batch 4), as the reference's: at
## each end of turn, a standing holder without Magic Guard that its status
## can reach is said to be burned or badly poisoned by the orb (19:258,
## 19:240), then given it, with that status' own words too. Never used
## up.
extends WgItemEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## Each orb's status.
const STATUSES: Dictionary[StringName, StringName] = {
	&"flame_orb": &"burn",
	&"toxic_orb": &"toxic",
}
## Each orb's words.
const KEYS: Dictionary[StringName, String] = {
	&"flame_orb": "wg.battle.flame_orb",
	&"toxic_orb": "wg.battle.toxic_orb",
}


func on_end_turn_event(battle: WgBattle) -> void:
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	var status := STATUSES[name]
	if not _BattleStatuses.status_works(battle, holder, status, holder):
		return
	var words := {"pokemon": holder.name(), "item": _Items.item_name(battle, name)}
	battle.say(KEYS[name], words, holder)
	_BattleStatuses.give_status(battle, holder, status, holder)
