## `ingrain` (design 41, batch 28): Ingrain, as the reference's: its user
## roots itself (`effects/ingrain.gd`), "{pokemon} planted its roots!",
## its Magnet Rise ended (its words at the end of the turn); "But it
## failed!" when it has roots already.
extends WgMoveProcedure

const _Ingrain := preload("res://addons/wildgrass/battle/effects/ingrain.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return target.effect(&"ingrain") != null):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var rise := target.effect(&"magnet_rise")
		if rise != null:
			rise.kill()
		target.add_effect(_Ingrain.new())
		battle.say("wg.battle.ingrain", {"pokemon": target.name()}, target)
	return true
