## Micle Berry's aim (held items, batch 2), as the reference's: its
## holder's moves 1.2 times as sure (`chance_of_hit_multiplier()`) till it
## has used one, the move of the action the berry was eaten in not
## counted: after any action, a move more in its history ends it.
extends WgBattleEffect

const NAME := &"micle_berry"
## How much surer its holder's moves are.
const FACTOR := 1.2

## Its holder's moves used as it came.
var _used := 0


func _init(battler: WgBattler) -> void:
	name = NAME
	holder = battler
	_used = battler.history.size()


func chance_of_hit_multiplier(user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return FACTOR if user == holder else 1.0


func on_post_action_event(_battle: WgBattle) -> void:
	if holder.history.size() > _used:
		kill()
