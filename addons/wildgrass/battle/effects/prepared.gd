## A move made ready (design 41, batch 16), as the reference's: given at
## the start of the turn to a Pokémon about to use Focus Punch, Beak Blast
## or Shell Trap (`procedures/prepared.gd`), named after the move, gone at
## the end of the turn. Without it, the move fails.
extends WgBattleEffect


func _init(move_id: StringName) -> void:
	name = move_id
	counter = 1
