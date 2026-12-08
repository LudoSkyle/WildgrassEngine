## Synchronize (feature 33, step 6e'), as the reference's: poison, bad
## poison, paralysis or a burn given to the holder by another, without that
## status already, is given back: its banner, "It is completely
## synchronized with {pokemon}!" (19:1159, the other named), then the
## status or its refusal's words.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The statuses it gives back.
const SYNCHRONIZED: Array[StringName] = [&"poison", &"toxic", &"paralysis", &"burn"]


func on_post_status_change(
	battle: WgBattle, status: StringName, target: WgBattler, launcher: WgBattler, _move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder:
		return
	if status not in SYNCHRONIZED or launcher.status == status:
		return
	show_banner(battle)
	battle.say("wg.battle.synchronized", {"pokemon": launcher.name()}, launcher)
	_BattleStatuses.give_status(battle, launcher, status, holder)
