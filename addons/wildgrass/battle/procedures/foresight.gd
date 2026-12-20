## `foresight` (feature 33, step 5c): Foresight, Odor Sleuth; its target
## is identified, "{pokemon} was identified!": until it leaves the field,
## Normal and Fighting moves hit its Ghost type, and its evasion raised no
## longer counts. Said again on a target already identified, as the
## reference's. Miracle Eye (design 41, batch 28) the same, Psychic moves
## hitting its Dark type; a Prankster's reaches a Dark type, as the
## reference's.
## Why: Better than the reference: the main games ignore the evasion
## raised after Miracle Eye, as after Foresight; the reference's Miracle
## Eye leaves it.
extends WgMoveProcedure

const _TypeChange := preload("res://addons/wildgrass/battle/effects/type_change.gd")

## By move effect: the effect's name, the type hit, and the types hitting it.
const IDENTIFYING: Dictionary[StringName, Array] = {
	&"foresight": [&"foresight", &"ghost", [&"normal", &"fighting"]],
	&"miracle_eye": [&"miracle_eye", &"dark", [&"psychic"]],
}


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return move.effect != &"miracle_eye" and super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var kind: Array = IDENTIFYING[move.effect]
	for target in targets:
		if target.effect(kind[0]) == null:
			var by: Array[StringName] = []
			by.assign(kind[2])
			target.add_effect(_TypeChange.new(kind[0], kind[1], by))
		battle.say("wg.battle.identified", {"pokemon": target.name()}, target)
	return true
