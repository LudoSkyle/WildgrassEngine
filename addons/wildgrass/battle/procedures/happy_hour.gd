## `happy_hour` (Happy Hour, design 39), as the reference's: whoever uses
## it, Happy Hour comes on the field, "Everyone is caught up in the happy
## atmosphere!" (18:255); used again while it is on, it does nothing more.
extends WgMoveProcedure

const _HappyHour := preload("res://addons/wildgrass/battle/effects/happy_hour.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	for effect: WgBattleEffect in battle.field_effects:
		if effect.name == &"happy_hour":
			return false
	animate(battle, user, move, targets)
	battle.field_effects.append(_HappyHour.new())
	battle.say("wg.battle.happy_hour")
	return true
