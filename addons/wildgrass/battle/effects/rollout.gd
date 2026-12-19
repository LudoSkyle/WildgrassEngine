## Rollout's and Ice Ball's roll (design 41, batch 14), as the reference's:
## a forced move for five turns in all, its turns waiting while its holder
## is asleep, frozen or flinched; `uses` its holder's blows so far, each
## doubling the next.
extends "res://addons/wildgrass/battle/effects/forced_move.gd"

## Its holder's blows so far.
var uses := 0


func _init(forced: WgMove, aimed: WgBattler, turns: int) -> void:
	super(forced, aimed, turns)
	pauses = true
