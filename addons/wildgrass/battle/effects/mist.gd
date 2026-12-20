## Mist (feature 33): on a side for 5 turns, the other side lowers none of
## its stats, as the reference's (Guard Spec gives it, step 4; the move,
## step 5), but a launcher with Infiltrator, as the main games; nor does a
## drop with no launcher (Sticky Web), as the reference's. Its words as it
## ends.
extends WgBattleEffect

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(_battle: WgBattle, on_side: int) -> void:
	name = &"mist"
	side = on_side
	counter = 5


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> StringName:
	if (
		target.side != side
		or (launcher != null and (launcher.side == side or launcher.ability == &"infiltrator"))
	):
		return &""
	battle.say("wg.battle.mist.protected", {"pokemon": target.name()}, target)
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.mist.ended" + ("" if side == 0 else ".foe"))
