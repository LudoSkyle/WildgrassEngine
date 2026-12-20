## Defiant (feature 33, step 6e''b), as the reference's: a stage of the
## holder lowered by a foe, or by no one (Gooey, Sticky Web): its banner,
## then its Attack +2, with its words. Once for each stage lowered; not for
## its own drops (Close Combat), nor one kept off. Competitive (design 41,
## batch 36) raises the Special Attack instead, as the reference's.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The stat each raises.
const RAISED: Dictionary[StringName, StringName] = {
	&"defiant": &"attack",
	&"competitive": &"special_attack",
}


func on_stat_change_post(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> void:
	if target != holder or stages >= 0:
		return
	if launcher != null and launcher.side == holder.side:
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, RAISED.get(name, &"attack"), 2, holder)
