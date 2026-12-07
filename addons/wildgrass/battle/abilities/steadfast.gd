## Steadfast (feature 33, step 6d'), as the reference's: flinching gives
## the holder a stage of Speed, its banner first. A flinch is given only
## before the holder acts, so it comes as it is made to flinch.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_status_change(
	battle: WgBattle, status: StringName, target: WgBattler, _launcher: WgBattler, _move: WgMove
) -> void:
	if target != holder or status != &"flinch":
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"speed", 1, holder)
