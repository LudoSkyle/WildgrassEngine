## Octolock's (spec MOV-440), as the reference's: Bind's
## (`effects/bound.gd`), with no end but its user's leaving; at each end of
## turn "{pokemon} can no longer escape because of Octolock!" (59:1978),
## then its holder's Defense and Special Defense are lowered by 1, no HP
## lost. Rapid Spin frees from it.
extends "res://addons/wildgrass/battle/effects/bound.gd"

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	battle.say("wg.battle.octolock", {"pokemon": holder.name()}, holder)
	for stat: StringName in [&"defense", &"special_defense"]:
		_BattleStatuses.change_stage(battle, holder, stat, -1, user)
