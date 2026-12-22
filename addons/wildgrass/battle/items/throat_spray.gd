## Throat Spray, as the reference's: once its holder's action is over, a
## sound move it used having worked, the item's banner, its Special Attack
## up a stage, "The {item} raised {pokemon}'s Special Attack!" (19:950) in
## place of the stage's words, then the spray used up. Kept when the move
## failed or missed, once the battle is won, or while the stat can't rise,
## as the main games (the reference uses it up all the same).
extends WgItemEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

const STAT := &"special_attack"

## True from its holder's move to the end of that action: a spray got since
## (Symbiosis) does not answer the move before it.
var _using := false


func on_move_prevention_user(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user == holder:
		_using = true
	return &""


func on_post_action_event(battle: WgBattle) -> void:
	var used := _using
	_using = false
	if not used or not holder.on_field() or not holder.is_alive():
		return
	var last := holder.last_used()
	if last.is_empty() or last["turn"] != battle.turn or not last["success"]:
		return
	if not (last["move"] as WgMove).has_flag(&"sound") or not _BattleField.can_go_on(battle):
		return
	if not _BattleStatuses.stage_changes(battle, holder, STAT, 1, holder):
		return
	show_banner(battle)
	# Turned by Contrary, the stage's own words: it fell.
	var turned := holder.ability == &"contrary"
	_BattleStatuses.change_stage(battle, holder, STAT, 1, holder, null, turned)
	if not turned:
		battle.say(
			"wg.battle.throat_spray",
			{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
			holder
		)
	_Items.use_up(battle, holder)
