## `terrain` (feature 33, step 5e): Electric, Grassy, Misty and Psychic
## Terrain start their terrain, "An electric current ran across the
## battlefield!", the one before ending first with its words. The same
## terrain already: "But it failed!" (the reference: nothing said, and the
## move a success).
extends WgMoveProcedure

const _Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")


## On the whole field: no target to reach or miss.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]) -> bool:
	if (
		not _Terrain.STARTED.has(move.id)
		or (battle.terrain != null and battle.terrain.name == move.id)
	):
		battle.say("wg.battle.failed")
		return false
	var turns := (
		battle.config.terrain_extender_turns
		if user.active_item(battle) == &"terrain_extender"
		else battle.config.terrain_turns
	)
	if battle.terrain != null:
		(battle.terrain as _Terrain).end(battle)
	battle.terrain = _Terrain.new(move.id, turns, battle)
	battle.say(_Terrain.STARTED[move.id])
	return true
