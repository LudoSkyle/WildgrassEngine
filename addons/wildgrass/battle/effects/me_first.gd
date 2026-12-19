## Me First's mark on its user while the move it copied plays
## (`procedures/me_first.gd`): 1.5 times that move's damage, as the
## reference's (after the random factor), and sure to hit
## (`chance_of_hit()` of `WgMoveProcedure`).
extends WgBattleEffect

## The damage of the move copied, times this.
const DAMAGE := 1.5


func _init() -> void:
	name = &"me_first"


func mod2_multiplier(_user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return DAMAGE
