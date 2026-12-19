## `snore` (design 41, batch 10): `basic`, "But it failed!" from a user
## that doesn't act asleep (`acts_asleep()` of `WgBattle`: asleep, or of
## Comatose), as the reference's. Asleep, its user still uses it
## (`SLEEPING_MOVES`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return super(battle, user, move) and WgBattle.acts_asleep(user)
