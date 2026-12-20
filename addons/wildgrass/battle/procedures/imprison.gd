## `imprison` (design 41, batch 19), as the reference's: its user's foes
## can't use a move it knows till it leaves (`effects/imprison.gd`):
## "{pokemon} sealed any moves its target shares with it!" (19:586). "But
## it failed!" when its user seals already.
extends WgMoveProcedure

const _Imprison := preload("res://addons/wildgrass/battle/effects/imprison.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if user.effect(&"imprison") != null:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.add_effect(_Imprison.new())
	battle.say("wg.battle.imprison", {"pokemon": user.name()}, user)
	return true
