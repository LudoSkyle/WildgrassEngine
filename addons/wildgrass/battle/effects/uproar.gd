## Uproar's (design 41, batch 14), as the reference's: a forced move for
## three turns in all, its turns waiting while its holder is asleep, frozen
## or flinched. At each end of turn, "{pokemon} is making an uproar!"
## (19:715), at its last "{pokemon} calmed down." (19:718).
extends "res://addons/wildgrass/battle/effects/forced_move.gd"


func _init(forced: WgMove, aimed: WgBattler, turns: int) -> void:
	super(forced, aimed, turns)
	pauses = true


func on_end_turn_event(battle: WgBattle) -> void:
	var said := "wg.battle.uproar.calmed" if counter == 1 else "wg.battle.uproar.making"
	battle.say(said, {"pokemon": holder.name()}, holder)
