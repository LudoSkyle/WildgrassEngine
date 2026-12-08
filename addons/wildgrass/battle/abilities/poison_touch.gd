## Poison Touch (feature 33, step 6e'), as the reference's: the holder's
## contact move, both still standing, poisons its target 3 times in 10: its
## banner, the poison's words, then "It poisoned {pokemon}!" (19:472).
## Drawn only when the target could be poisoned; that last line only if
## it was (the reference says it after a refusal too).
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or target == holder or move == null or not move.has_flag(&"contact"):
		return
	if not holder.is_alive():
		return
	if not _BattleStatuses.can_have(target, &"poison"):
		return
	if battle.random.randi_range(0, 99) >= 30:
		return
	show_banner(battle)
	if _BattleStatuses.give_status(battle, target, &"poison", holder):
		battle.say("wg.battle.poison_touch", {"pokemon": target.name()}, target)
