## `shed_tail` (spec MOV-444), as the reference's: Substitute, for half its
## user's max HP, then its user leaves as U-turn's, nothing holding it, its
## doll left to the one coming (`effects/shed_tail.gd`). "But it failed!"
## with no one to come; Substitute's words with half its HP or less, or a
## doll already.
extends "res://addons/wildgrass/battle/procedures/substitute.gd"

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _ShedTail := preload("res://addons/wildgrass/battle/effects/shed_tail.gd")


func _init() -> void:
	part = 2


func refused(battle: WgBattle, user: WgBattler) -> String:
	var why := super(battle, user)
	if why.is_empty() and _BattleTrainer.bench(battle, user).is_empty():
		return "wg.battle.failed"
	return why


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	super(battle, user, move, targets)
	if not user.is_alive():
		return true
	battle.place_effects_at(user.side, user.position).append(_ShedTail.new(user))
	if not battle.switch_requests.any(func(asked: Dictionary) -> bool: return asked["who"] == user):
		battle.switch_requests.append({"who": user})
	return true
