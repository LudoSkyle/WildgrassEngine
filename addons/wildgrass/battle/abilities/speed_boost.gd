## Speed Boost (feature 33, step 6c), as the reference's: at each end of
## turn, its banner and a stage of Speed, with its words; nothing, unsaid,
## at +6 or on the turn it came onto the field (by a switch chosen, U-turn
## or Roar: the reference spares only the chosen switch). One sent out
## after a faint at the end of turn has its first at the next.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.came_out == battle.turn:
		return
	if holder.stages.get(&"speed", 0) >= WgBattler.MOST_STAGE:
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"speed", 1, holder)
