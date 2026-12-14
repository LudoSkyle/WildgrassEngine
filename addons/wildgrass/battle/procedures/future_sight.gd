## `future_sight` (feature 33, step 5): no damage now; its target's
## position is hit at the end of the turn after next, the damage counted
## then ("{pokemon} took the Future Sight attack!"). "{pokemon} foresaw an
## attack!"; a position already foreseen: "But it failed!".
extends WgMoveProcedure

const _FutureAttack := preload("res://addons/wildgrass/battle/effects/future_attack.gd")


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _foreseen(battle, target):
			battle.say("wg.battle.failed")
			continue
		battle.place_effects_at(target.side, target.position).append(
			_FutureAttack.new(user, move, target, battle.config.future_turns)
		)
		battle.say("wg.battle.foresaw", {"pokemon": user.name()}, user)
	return true


static func _foreseen(battle: WgBattle, target: WgBattler) -> bool:
	for effect: WgBattleEffect in battle.place_effects_at(target.side, target.position):
		if effect is _FutureAttack:
			return true
	return false
