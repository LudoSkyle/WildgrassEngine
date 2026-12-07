## Water Veil (feature 33, step 6d), as the reference's: no burn for the
## holder (`status_guard.gd`, "{pokemon} cannot be burned!", 19:270, with
## no launcher too); burnt all the same (a mold broken), its banner and a
## cure, on entering and after each action.
extends "res://addons/wildgrass/battle/abilities/status_guard.gd"


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		_cure(battle)


func on_post_action_event(battle: WgBattle) -> void:
	_cure(battle)


func _cure(battle: WgBattle) -> void:
	if holder.is_alive() and holder.status == &"burn":
		show_banner(battle)
		battle.cure(holder, true)
