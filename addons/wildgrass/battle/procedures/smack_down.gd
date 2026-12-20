## `smack_down` (feature 33, step 5c): `basic`; once it has hit, a target
## flying (Fly, Bounce) falls, "{pokemon} kept going and crashed!", its
## charge lost; a Flying type, or one that fell, is grounded, "{pokemon}
## fell straight down!": until it leaves the field, it is on the ground,
## and Ground moves hit its Flying type (`type_factors()` of the
## formulas). A Pokémon of Levitate is grounded too, and Thousand Arrows
## reaches it (`levitate.gd`), as the main games. Thousand Arrows hits a
## Flying type. A floating one (Magnet Rise) falls too, its float ended
## with its words first, as the reference's; one lifted by Telekinesis
## (design 41, batch 28) the same. Sky Drop's carrier and the one it
## carries don't fall.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _SkyDropped := preload("res://addons/wildgrass/battle/effects/sky_dropped.gd")
const _ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
## The two-turn moves that take their user up in the air.
const IN_THE_AIR: Array[StringName] = [&"fly", &"bounce"]
## The effects that lift their holder, ended as it falls.
const LIFTS: Array[StringName] = [&"magnet_rise", &"telekinesis"]


func type_factors_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> Array[float]:
	var factors := super(battle, user, target, move)
	if move.id == &"thousand_arrows":
		for index in target.types.size():
			if target.types[index] == &"flying":
				factors[index] = 1.0
	return factors


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not target.is_alive() or target.effect(&"smack_down") != null:
			continue
		# Sky Drop's carrier and the one it carries stay up, as the reference's.
		if target.effect(&"sky_drop") != null or target.effect(&"out_of_reach") is _SkyDropped:
			continue
		var forced := target.effect(&"forced_move") as _ForcedMove
		var flying := forced != null and forced.move.id in IN_THE_AIR
		var lifts: Array[WgBattleEffect] = []
		for lift in LIFTS:
			if target.effect(lift) != null:
				lifts.append(target.effect(lift))
		if (
			not flying
			and lifts.is_empty()
			and not target.has_type(&"flying")
			and target.ability != &"levitate"
		):
			continue
		if flying:
			forced.kill()
			var away := target.effect(&"out_of_reach")
			if away != null:
				away.kill()
			battle.show_reach()
			battle.say("wg.battle.crashed", {"pokemon": target.name()}, target)
		for lift in lifts:
			_BattleStatuses.remove_effect(battle, target.effects, lift)
		var grounded := WgBattleEffect.new()
		grounded.name = &"smack_down"
		target.add_effect(grounded)
		battle.say("wg.battle.fell_down", {"pokemon": target.name()}, target)
	return true
