## Eject Button (design 39, batch 5), as the reference's: a move's blow on
## the standing holder: the item's banner, the button used up
## (`use_up()` of `battle_items.gd`), and the holder leaves once the
## action is over, its trainer choosing who comes (a request of
## `switch_requests`: the player is asked); its own move this turn, if
## still to come, is lost. No words of its own. Nothing, the button kept,
## when the holder has no one to come (a wild Pokémon, a trainer's last)
## or is in the middle of its rampage (Outrage), or when the user's Sheer
## Force took its move's added effects off.
extends WgItemEffect

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or not _BattleTrainer.replaceable(battle, holder):
		return
	if (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	):
		return
	battle.switch_requests.append({"who": holder})
	show_banner(battle)
	_Items.use_up(battle, holder)
