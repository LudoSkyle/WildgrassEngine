## `synchronoise` (design 41, batch 10): `basic` on the targets sharing a
## type with its user, the others left untouched, silently, as the
## reference's; "But it failed!" before any target is asked when none
## shares one (a typeless user shares none).
## Why: Better than the reference: it hits only a Pokémon of one of its
## user's types, as Poképédia and the Pokémon fandom wiki say; the
## reference lets a single-type user share with any single-type target.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(shares_type.bind(user)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	return super(battle, user, move, targets.filter(shares_type.bind(user)))


## True if `target` has one of `user`'s types.
static func shares_type(target: WgBattler, user: WgBattler) -> bool:
	return user.types.any(target.has_type)
