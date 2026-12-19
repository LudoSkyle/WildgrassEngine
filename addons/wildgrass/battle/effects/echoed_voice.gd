## Echoed Voice's echo (design 41, batch 6), as the reference's: on the
## field, the turns in a row Echoed Voice was used (`turns`), by any
## Pokémon, a use that failed too. Gone at the end of a turn with none.
extends WgBattleEffect

## The ends of turn in a row it was used.
var turns := 0
## It was used this turn.
var used := false


func _init() -> void:
	name = &"echoed_voice"


func on_end_turn_event(_battle: WgBattle) -> void:
	if not used:
		kill()
		return
	turns += 1
	used = false
