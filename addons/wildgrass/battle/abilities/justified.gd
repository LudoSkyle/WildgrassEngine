## Justified (design 41, batch 40), as the reference's: another's Dark
## move hitting its holder, still standing, raises its Attack by one, its
## banner first; nothing, unsaid, when it couldn't rise (`stage_changes()`).
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if move.type != &"dark":
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"attack", 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"attack", 1, holder)
