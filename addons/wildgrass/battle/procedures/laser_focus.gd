## `laser_focus` (design 39): Laser Focus, as the reference's: its user
## focuses (`effects/laser_focus.gd`), "{pokemon} is getting pumped!",
## each time it is used.
extends WgMoveProcedure

const _LaserFocus := preload("res://addons/wildgrass/battle/effects/laser_focus.gd")


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_LaserFocus.new())
		battle.say("wg.battle.laser_focus", {"pokemon": target.name()}, target)
	return true
