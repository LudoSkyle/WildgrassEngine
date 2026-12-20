## Shell Bell (held items, batch 4), as the reference's: each blow of its
## standing holder's move on another that takes HP shows the item's
## banner and gives it back an eighth of the HP taken (at least 1, as
## every heal); not at
## full HP, nor when its Sheer Force took the move's added effect off. A
## blow knocking the target out counts too.
extends WgItemEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The HP taken, divided by this.
const PART := 8


func on_post_damage(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher != holder or target == holder or move == null or lost <= 0:
		return
	if not holder.is_alive() or holder.hp >= holder.max_hp:
		return
	if (
		holder.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(holder, move)
	):
		return
	show_banner(battle)
	@warning_ignore("integer_division")
	_BattleHealth.heal(battle, holder, lost / PART, "")


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)
