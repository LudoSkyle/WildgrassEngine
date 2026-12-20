## `terrain` (feature 33, step 5e): Electric, Grassy, Misty and Psychic
## Terrain start their terrain, "An electric current ran across the
## battlefield!", the one before ending first with its words
## (`effects/terrain.gd`'s `start()`). The same
## terrain already: "But it failed!" (the reference: nothing said, and the
## move a success).
extends WgMoveProcedure

const _Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")


## On the whole field: no target to reach or miss.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _Terrain.appliable(battle, move.id):
		animate(battle, user, move, targets)
	if not _Terrain.start(battle, move.id, user):
		battle.say("wg.battle.failed")
		return false
	return true
