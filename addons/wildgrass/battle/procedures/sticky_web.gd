## `sticky_web` (design 39, batch 5): Sticky Web, as the reference's: a
## sticky web on the foes' side, "A sticky web has been laid out beneath
## the opposing team's feet!"; once, a second "But it failed!". It reaches
## its side whatever its foes do (Protect, Dig, a doll).
extends WgMoveProcedure

const _StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")


func proceed(battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]) -> bool:
	var side := 1 - user.side
	if _BattleStatuses.side_effect(battle, side, &"sticky_web") != null:
		battle.say("wg.battle.failed")
		return false
	_BattleStatuses.add_side_effect(battle, side, _StickyWeb.new(side))
	battle.say("wg.battle.sticky_web" + ("" if side == 0 else ".foe"))
	return true
