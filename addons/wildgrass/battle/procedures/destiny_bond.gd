## `destiny_bond` (design 41, batch 16), as the reference's: "{pokemon} is
## hoping to take its attacker down with it!" (19:626), then a foe's move
## knocking its user out knocks that foe out too (`effects/destiny_bond.gd`).
## "But it failed!" right after a Destiny Bond used with success the turn
## before, its user out since.
extends WgMoveProcedure

const _DestinyBond := preload("res://addons/wildgrass/battle/effects/destiny_bond.gd")


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	var last := user.last_used(true)
	if (
		not last.is_empty()
		and (last["move"] as WgMove).id == move.id
		and int(last["turn"]) == battle.turn - 1
		and int(last["turn"]) > user.came_out
	):
		return false
	return super(battle, user, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		battle.say("wg.battle.destiny_bond", {"pokemon": target.name()}, target)
		target.add_effect(_DestinyBond.new())
	return true
