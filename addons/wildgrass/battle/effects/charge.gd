## Charge (design 41, batch 24), as the reference's: its holder's
## Electric moves at twice their power till the end of the next turn, the
## first one not ending it.
extends WgBattleEffect

## The turns it lasts, the end of the turn it came included.
const TURNS := 2


func _init() -> void:
	name = &"charge"
	counter = TURNS


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	return 2.0 if user == holder and move.type == &"electric" else 1.0
