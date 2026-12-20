## `teleport` (design 41, batch 29): Teleport, as the reference's, at the
## priority Studio gives it (0). In a wild battle its user flees, either
## side's: "{pokemon} fled from battle!", the battle over. In a trainer's
## its user leaves as U-turn's (the player chooses who comes, a trainer's
## draws one; with no one to come, it stays). Nothing happens, unsaid,
## when a wild battle can't be fled or its user is held (Wrap, Mean Look,
## as a switch is: `held()` of `battle_choosing.gd`), but not by its own
## roots (Ingrain); a Smoke Ball lets it go all the same.
extends WgMoveProcedure

const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

## The item letting it go, held or not.
const SMOKE_BALL := &"smoke_ball"
## The effect that doesn't hold it.
const INGRAIN := &"ingrain"


func effect_working(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	var running := battle.setup.kind != &"trainer"
	# A trainer's battle is never fled: Teleport switches its user there.
	if running and not battle.setup.can_flee:
		return false
	for target in targets:
		if target.active_item(battle) == SMOKE_BALL:
			return true
		if _BattleAi.held_unsaid(battle, target, running, INGRAIN):
			return false
	return true


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if battle.setup.kind == &"trainer":
			battle.switch_requests.append({"who": target})
		else:
			battle.say("wg.battle.fled", {"pokemon": target.name()}, target)
			_BattleEnd.finish(battle, &"foe_fled" if target.side == 1 else &"fled")
	return true
