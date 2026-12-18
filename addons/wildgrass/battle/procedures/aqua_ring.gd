## `aqua_ring` (design 39): Aqua Ring, as the reference's: its user wrapped
## in a veil of water (`effects/aqua_ring.gd`), "{pokemon} surrounded
## itself with a veil of water!"; "But it failed!" when it has one
## already.
extends WgMoveProcedure

const _AquaRing := preload("res://addons/wildgrass/battle/effects/aqua_ring.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return target.effect(&"aqua_ring") != null):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_AquaRing.new())
		battle.say("wg.battle.aqua_ring", {"pokemon": target.name()}, target)
	return true
