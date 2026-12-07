## Stamina (feature 33, step 6d'), as the reference's: a damaging move of
## another, the holder still standing, gives it a stage of Defense, its
## banner first; nothing at +6.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if holder.stages[&"defense"] >= WgBattler.MOST_STAGE:
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"defense", 1, holder)
