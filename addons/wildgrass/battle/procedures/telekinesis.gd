## `telekinesis` (design 41, batch 28): Telekinesis, as the reference's:
## its target is hurled into the air (`effects/telekinesis.gd`), "{pokemon}
## was hurled into the air!". It fails, "But it failed!", under Gravity or
## on a target held down already: floating so, rooted (Ingrain) or
## smacked down. Diglett, Dugtrio, Sandygast, Palossand and Mega Gengar
## are left out: "It doesn't affect…". Sent back on its user held down,
## nothing.
extends WgMoveProcedure

const _Telekinesis := preload("res://addons/wildgrass/battle/effects/telekinesis.gd")
## The effects it fails on.
const HELD_BY: Array[StringName] = [&"telekinesis", &"ingrain", &"smack_down"]
## The species it never lifts, and the one it doesn't once Mega Evolved.
const UNLIFTED: Array[StringName] = [&"diglett", &"dugtrio", &"sandygast", &"palossand"]
const UNLIFTED_MEGA := &"gengar"


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _BattleField.has_gravity(battle) or targets.all(_held):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	var species := target.pokemon.species
	return (
		species in UNLIFTED
		or (target.mega and species == UNLIFTED_MEGA)
		or super(battle, user, target, move)
	)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		# Sent back (Magic Coat) on a user held down: nothing, as the reference's.
		if _held(target):
			continue
		target.add_effect(_Telekinesis.new())
		battle.say("wg.battle.telekinesis", {"pokemon": target.name()}, target)
	return true


static func _held(target: WgBattler) -> bool:
	return HELD_BY.any(func(held: StringName) -> bool: return target.effect(held) != null)
