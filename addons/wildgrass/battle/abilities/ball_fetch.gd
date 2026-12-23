## Ball Fetch, as the main games: at the end of a turn, the holder, one of
## the player's standing and holding nothing, takes back the first ball
## thrown in the battle that caught nothing (`lost_ball` of the battle),
## kept after it: its banner, nothing said. Once a battle, by the fastest.
## Why: The reference gives back the last ball thrown, not the first.
extends WgAbilityEffect

const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if battle.lost_ball.is_empty() or battle.ball_fetched or not holder.is_alive():
		return
	if not holder.held_item.is_empty() or not _BattleTrainer.is_player_s(holder):
		return
	battle.ball_fetched = true
	show_banner(battle)
	_BattleItems.change_item(battle, holder, battle.lost_ball, null, null)
	holder.kept_item = battle.lost_ball
