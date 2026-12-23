## Justified (design 41, batch 40), as the reference's: another's Dark
## move hitting its holder, still standing, raises its Attack by one, its
## banner first; nothing, unsaid, when it couldn't rise (`stage_changes()`).
## Steam Engine: a Fire or Water move, its Speed by six, as the main games
## (the reference: three).
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The types each answers, its stat and its stages.
const ANSWERS: Dictionary[StringName, Array] = {
	&"justified": [[&"dark"], &"attack", 1],
	&"steam_engine": [[&"fire", &"water"], &"speed", 6],
}


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	var answer: Array = ANSWERS.get(name, [[], &"", 0])
	if move.type not in answer[0]:
		return
	if not _BattleStatuses.stage_changes(battle, holder, answer[1], answer[2], holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, answer[1], answer[2], holder)
