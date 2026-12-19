## `torment` (design 41, batch 19), as the reference's: its target can't
## use the same move twice in a row till it leaves (`effects/torment.gd`):
## "{pokemon} was subjected to torment!" (19:577). A target tormented
## already: "It doesn't affect…", as the reference's.
extends WgMoveProcedure

const _Torment := preload("res://addons/wildgrass/battle/effects/torment.gd")


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if target.effect(&"torment") != null:
		return true
	return super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Torment.new())
		battle.say("wg.battle.torment", {"pokemon": target.name()}, target)
	return true
