## `belch` (design 41, batch 13): Belch, `basic`; "But it failed!" until its
## user has eaten a berry this battle (`ate_berry`: its own, another's by
## Pluck, one thrown at it, or one it threw), switched out or not.
##
## Why: Better than the reference: only a berry eaten counts, as Poképédia
## and the Pokémon fandom wiki say (the reference counts any berry lost:
## knocked off, burned up, given).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return user.ate_berry and super(battle, user, move)
