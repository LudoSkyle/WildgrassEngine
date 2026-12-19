## `flying_press` (design 41, batch 9): `stomp`, and Flying's factors on
## the target's types after its own type's, as the reference's: both count
## for its immunity, its damage and its effectiveness.
extends "res://addons/wildgrass/battle/procedures/stomp.gd"

## The type it hits with as well.
const SECOND_TYPE := &"flying"


func type_factors_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> Array[float]:
	var factors := super(battle, user, target, move)
	factors.append_array(_BattleFormulas.type_factors(battle, SECOND_TYPE, target, user))
	return factors
