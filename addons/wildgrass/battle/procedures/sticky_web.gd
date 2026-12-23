## `sticky_web` (design 39, batch 5): Sticky Web, as the reference's: a
## sticky web on the foes' side, "A sticky web has been laid out beneath
## the opposing team's feet!"; once, a second "But it failed!". It reaches
## its side whatever its foes do (Protect, Dig, a doll).
extends WgMoveProcedure

const _StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")


## Sent back (Magic Coat), it lands on its user's side (`thrower()`).
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var by := thrower(battle, user, move, targets)
	var side := 1 - by.side
	if _BattleStatuses.side_effect(battle, side, &"sticky_web") != null:
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	_BattleStatuses.add_side_effect(battle, side, _StickyWeb.new(side, by))
	battle.say("wg.battle.sticky_web" + ("" if side == 0 else ".foe"))
	return true
