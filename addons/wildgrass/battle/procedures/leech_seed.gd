## `leech_seed` (design 39, batch 1): Leech Seed. Each target is seeded (the
## effect `leech_seed`), "{pokemon} was seeded!" (19:607). It doesn't
## affect a Grass type, one seeded already, or one behind a doll its move
## meets (Substitute), as the reference's: "It doesn't affect {pokemon}...".
## A user with Infiltrator seeds one behind a doll, as the main games; the
## reference's does not.
extends WgMoveProcedure

const _LeechSeed := preload("res://addons/wildgrass/battle/effects/leech_seed.gd")


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if target.has_type(&"grass") or target.effect(&"leech_seed") != null:
		return true
	if _Substitute.meets(user, target, move):
		return true
	return super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		plant(battle, user, move, target)
	return true


## Seeds `target`, drained by `user`, with its words.
static func plant(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler) -> void:
	target.add_effect(_LeechSeed.new(user, move))
	battle.say("wg.battle.leech_seed.seeded", {"pokemon": target.name()}, target)
