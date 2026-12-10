## Helping Hand (feature 33, step 8) until the end of the turn:
## `helping_hand` on its user, `helping_hand_mark` on the ally it helps,
## whose moves have 1.5 times their power, as the reference's.
extends WgBattleEffect

## The mark's name, on the ally helped.
const MARK := &"helping_hand_mark"
## The power of the ally's moves, times this.
const POWER := 1.5


func _init(effect_name: StringName) -> void:
	name = effect_name
	counter = 1


func base_power_multiplier(
	user: WgBattler, _target: WgBattler, _move: WgMove, _power: int
) -> float:
	return POWER if name == MARK and user == holder else 1.0
