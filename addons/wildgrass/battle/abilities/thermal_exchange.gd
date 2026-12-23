## Thermal Exchange: Water Veil's rule for its holder (`status_immunity.gd`),
## no burn, one it has all the same cured; and another's Fire move hitting it,
## still standing, raises its Attack by one, its banner first; nothing,
## unsaid, when it couldn't rise.
extends "res://addons/wildgrass/battle/abilities/status_immunity.gd"

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if move.type != &"fire":
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"attack", 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"attack", 1, holder)
