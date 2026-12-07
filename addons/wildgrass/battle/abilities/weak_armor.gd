## Weak Armor (feature 33, step 6d'), as the reference's: a physical move
## of another, the holder still standing, takes a stage of Defense and
## gives one of Speed (the reference's +1), its banner first.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if move.category != WgMove.Category.PHYSICAL:
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"defense", -1, holder)
	_BattleStatuses.change_stage(battle, holder, &"speed", 1, holder)
