## Its holder must recharge (feature 33, step 5, Hyper Beam's kind): next
## turn it chooses nothing and does nothing: "{pokemon} must recharge!".
extends WgBattleEffect

var move: WgMove


func _init(used: WgMove) -> void:
	name = &"recharge"
	move = used
	counter = 2


func forced_choice(_battle: WgBattle) -> WgBattleChoice:
	return WgBattleChoice.force(move)


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	battle.say("wg.battle.must_recharge", {"pokemon": user.name()}, user)
	return PREVENT
