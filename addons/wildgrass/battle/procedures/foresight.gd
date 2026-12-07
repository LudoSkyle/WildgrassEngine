## `foresight` (feature 33, step 5c): Foresight, Odor Sleuth; its target
## is identified, "{pokemon} was identified!": until it leaves the field,
## Normal and Fighting moves hit its Ghost type, and its evasion raised no
## longer counts. Said again on a target already identified, as the
## reference's.
extends WgMoveProcedure

const _TypeChange := preload("res://addons/wildgrass/battle/effects/type_change.gd")


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.effect(&"foresight") == null:
			var by: Array[StringName] = [&"normal", &"fighting"]
			target.add_effect(_TypeChange.new(&"foresight", &"ghost", by))
		battle.say("wg.battle.identified", {"pokemon": target.name()}, target)
	return true
