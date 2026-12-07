## `smack_down` (feature 33, step 5c): `basic`; once it has hit, a target
## flying (Fly, Bounce) falls, "{pokemon} kept going and crashed!", its
## charge lost; a Flying type, or one that fell, is grounded, "{pokemon}
## fell straight down!": until it leaves the field, Ground moves hit its
## Flying type. Thousand Arrows hits a Flying type.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const _TypeChange := preload("res://addons/wildgrass/battle/effects/type_change.gd")
## The two-turn moves that take their user up in the air.
const IN_THE_AIR: Array[StringName] = [&"fly", &"bounce"]


func type_factors_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> Array[float]:
	var factors := super(battle, user, target, move)
	if move.id == &"thousand_arrows":
		for index in target.types.size():
			if target.types[index] == &"flying":
				factors[index] = 1.0
	return factors


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not target.is_alive() or target.effect(&"smack_down") != null:
			continue
		var forced := target.effect(&"forced_move") as _ForcedMove
		var flying := forced != null and forced.move.id in IN_THE_AIR
		if not flying and not target.has_type(&"flying"):
			continue
		if flying:
			forced.kill()
			var away := target.effect(&"out_of_reach")
			if away != null:
				away.kill()
			battle.say("wg.battle.crashed", {"pokemon": target.name()}, target)
		var by: Array[StringName] = [&"ground"]
		target.add_effect(_TypeChange.new(&"smack_down", &"flying", by))
		battle.say("wg.battle.fell_down", {"pokemon": target.name()}, target)
	return true
