## `safe_guard` (design 39): Safeguard, as the reference's: its user's side
## guarded for 5 turns (`effects/safeguard.gd`), "Your team cloaked itself
## in a mystical veil!"; it fails, "But it failed!", when the side has it
## already.
extends WgMoveProcedure

const _Safeguard := preload("res://addons/wildgrass/battle/effects/safeguard.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _BattleStatuses.side_effect(battle, user.side, &"safeguard") != null:
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	_BattleStatuses.add_side_effect(battle, user.side, _Safeguard.new(user.side))
	battle.say("wg.battle.safeguard" + ("" if user.side == 0 else ".foe"))
	return true
