## `embargo` (Embargo, design 39, batch 6), as the reference's: its target
## can't use its item nor have one of the bag used on it for `TURNS` turns,
## "{pokemon} can't use items anymore!" (19:727). "But it failed!" on one
## already under Embargo.
extends WgMoveProcedure

const _Embargo := preload("res://addons/wildgrass/battle/effects/embargo.gd")

const TURNS := 5


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var reason := super(battle, user, target, move)
	if reason != &"":
		return reason
	if target.effect(&"embargo") != null:
		battle.say("wg.battle.failed")
		return &"blocked"
	return &""


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Embargo.new(TURNS))
		battle.say("wg.battle.embargo", {"pokemon": target.name()}, target)
	return true
