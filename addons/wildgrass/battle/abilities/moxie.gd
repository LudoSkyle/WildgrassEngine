## Moxie, Chilling Neigh and Grim Neigh (feature 33, step 6d'), as the
## reference's: making a foe faint with a move gives the holder a stage of
## its stat (`BOOSTED`), its banner first; not when the battle ends with
## it, nor at +6, nor when the holder fainted too. A faint by Fell Stinger
## waits for its Attack +3 (`raise()`), as the reference's.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
## The stat each raises.
const BOOSTED: Dictionary[StringName, StringName] = {
	&"moxie": &"attack",
	&"chilling_neigh": &"attack",
	&"grim_neigh": &"special_attack",
}


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or target == holder:
		return
	if move.effect != &"fell_stinger":
		raise(battle)


## Its stage, its banner first: not with the holder fainted, at +6, nor
## when the battle ends.
func raise(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	var stat := boosted()
	if (
		stat.is_empty()
		or holder.stages[stat] >= WgBattler.MOST_STAGE
		or not _BattleField.can_go_on(battle)
	):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, stat, 1, holder)


## The stat it raises; none: nothing.
func boosted() -> StringName:
	return BOOSTED.get(name, &"attack")
