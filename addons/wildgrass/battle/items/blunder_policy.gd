## Blunder Policy, as the main games: its holder's move having missed a
## target on its accuracy, even one of several, its Speed up two stages: the
## item's banner, the stage's words, then the policy used up. Not for a
## one-hit KO move, nor while the Speed can't change; Triple Kick's kicks
## after the first don't count.
extends WgItemEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

const STAGES := 2


func on_move_missed(battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove) -> void:
	if user != holder or not holder.on_field() or move.effect == &"ohko":
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"speed", STAGES, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"speed", STAGES, holder)
	_Items.use_up(battle, holder)
