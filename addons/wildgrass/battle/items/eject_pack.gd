## Eject Pack, as the main games: a stage of its holder lowered, by another
## or by itself (Overheat): the item's banner, the pack used up, and the
## holder leaves once the action is over, its trainer choosing who comes (a
## request of `switch_requests`, as Eject Button's); outside an action (the
## end of the turn, an Intimidate as a foe comes in), at once. Nothing, the
## pack kept, when the holder has no one to come (a wild Pokémon, a
## trainer's last) or is in the middle of its rampage (Outrage), or when
## another already leaves by the same action (Parting Shot's user, a faster
## holder).
extends WgItemEffect

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## True once a stage of its holder was lowered in the action being played.
var _lowered := false


func on_stat_change_post(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	stages: int,
	_launcher: WgBattler,
	_move: WgMove
) -> void:
	if target != holder or stages >= 0:
		return
	_lowered = true
	if battle._acting == null:
		on_post_action_event(battle)


func on_post_action_event(battle: WgBattle) -> void:
	var lowered := _lowered
	_lowered = false
	if not lowered or not holder.on_field() or not holder.is_alive():
		return
	if not battle.switch_requests.is_empty() or not _BattleTrainer.replaceable(battle, holder):
		return
	show_banner(battle)
	_Items.use_up(battle, holder)
	battle.switch_requests.append({"who": holder})
