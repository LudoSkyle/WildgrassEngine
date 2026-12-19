## Aerilate, Galvanize, Pixilate, Refrigerate and Normalize (design 41,
## batch 33), as the reference's. The first four turn the holder's Normal
## moves into their type (`on_move_type_change`), and strengthen at × 1.3
## each of its moves Normal by its data, one whose procedure gave it
## another type too (Weather Ball in the sun, Hidden Power). Normalize
## turns all its moves Normal, with no boost. Neither turns Weather Ball;
## a procedure keeping its type (Hidden Power) is turned by none.
extends WgAbilityEffect

## The type each turns its moves into.
const TYPES: Dictionary[StringName, StringName] = {
	&"aerilate": &"flying",
	&"galvanize": &"electric",
	&"pixilate": &"fairy",
	&"refrigerate": &"ice",
	&"normalize": &"normal",
}
## The power of a Normal move of the holder of all but Normalize.
const BOOST := 1.3


func on_move_type_change(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove, type: StringName
) -> StringName:
	if user != holder or move.effect == &"weather_ball" or not TYPES.has(name):
		return type
	if name != &"normalize" and type != &"normal":
		return type
	return TYPES[name]


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	if user != holder or name == &"normalize" or not TYPES.has(name):
		return 1.0
	return BOOST if _data_type(move) == &"normal" else 1.0


## `move`'s type by its data, before any change.
func _data_type(move: WgMove) -> StringName:
	var battle := current_battle
	var known: WgMove = (
		battle.moves.find(move.id) if battle != null and battle.moves != null else null
	)
	return known.type if known != null else move.type
