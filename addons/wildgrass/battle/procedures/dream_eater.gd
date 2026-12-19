## `dream_eater` (design 41, batch 1): `absorb`, as the reference's, but
## a target that does not act asleep (`acts_asleep()` of `WgBattle`) is
## not affected: "It doesn't affect…", nothing drained. Heal Block
## refuses it by its `heal` flag, as Absorb's.
extends "res://addons/wildgrass/battle/procedures/absorb.gd"


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return not WgBattle.acts_asleep(target) or super(battle, user, target, move)
