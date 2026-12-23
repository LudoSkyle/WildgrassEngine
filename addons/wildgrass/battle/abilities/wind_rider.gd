## Wind Rider: another's wind move, a damaging one or one aimed at it
## (Whirlwind; not a Sandstorm), does not reach its holder: its banner, then
## its Attack +1; unless the move's user breaks the mold. Its Attack rises too
## as a Tailwind rises on its side, or as it comes in with one on.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Tailwind := preload("res://addons/wildgrass/battle/effects/tailwind.gd")

## The Tailwind it has felt.
var _felt: WeakRef


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or user == holder or not move.has_flag(&"wind"):
		return false
	if move.category == WgMove.Category.STATUS and not move.has_flag(&"reflectable"):
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	_rise(battle)
	return true


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	var tailwind := _BattleStatuses.side_effect(battle, holder.side, &"tailwind")
	if tailwind != null:
		_felt = weakref(tailwind)
		_rise(battle)


func on_post_action_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	var tailwind := _Tailwind.risen(battle, holder.side)
	if tailwind == null or (_felt != null and _felt.get_ref() == tailwind):
		return
	_felt = weakref(tailwind)
	_rise(battle)


func _rise(battle: WgBattle) -> void:
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"attack", 1, holder)
