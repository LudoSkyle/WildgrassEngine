## Shell Trap's trap (design 41, batch 16), as the reference's: a physical
## move of a foe hitting its holder, still standing, sets it off: its
## Shell Trap is played next (`play_next()` of `battle_order.gd`). A doll
## taking the blow, an ally's move or Sheer Force taking off the move's
## added effect does not.
extends "res://addons/wildgrass/battle/effects/prepared.gd"

const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")

## Set off this turn.
var sprung := false


func _init() -> void:
	super(&"shell_trap")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if (
		target != holder
		or move == null
		or move.category != WgMove.Category.PHYSICAL
		or launcher == null
		or launcher.side == holder.side
		or (
			launcher.ability == &"sheer_force"
			and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
		)
	):
		return
	if _BattleOrder.play_next(battle, holder):
		sprung = true
