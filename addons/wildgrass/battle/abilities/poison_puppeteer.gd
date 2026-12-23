## Poison Puppeteer, as the reference's: a Pokémon poisoned, badly or not,
## by its holder's move is confused too, its banner first; not one confused
## already, nor by what no move does (Toxic Spikes). The main games keep it
## to Pecharunt; the reference, as here, asks no species.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_status_change(
	battle: WgBattle, status: StringName, target: WgBattler, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or target == holder or move == null:
		return
	if status not in [&"poison", &"toxic"]:
		return
	if not _BattleStatuses.status_works(battle, target, &"confusion", holder):
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, target, &"confusion", holder)
