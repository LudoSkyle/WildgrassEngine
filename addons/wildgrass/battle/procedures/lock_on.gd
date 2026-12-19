## `lock_on` (design 39): Lock-On and Mind Reader, as the reference's: its
## user takes aim at its target (`effects/lock_on.gd`), "{pokemon} took
## aim at {target}!". It doesn't affect a target its user aims at already,
## nor, as any status move, a Dark type when its user has Prankster.
extends WgMoveProcedure


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return aims(user, target) or super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		user.add_effect(_LockOn.new(target))
		battle.say(aim_words(user, target), {"pokemon": user.name(), "target": target.name()}, user)
	return true


## The key of its words, by both Pokémon's sides: the user's (`key()` of
## `battler.gd`), then a target of the foe's side, wild (`.at_wild`) or a
## trainer's (`.at_foe`).
static func aim_words(user: WgBattler, target: WgBattler) -> String:
	var key := user.key("wg.battle.lock_on")
	if target.side != 0:
		key += ".at_wild" if target.wild else ".at_foe"
	return key
