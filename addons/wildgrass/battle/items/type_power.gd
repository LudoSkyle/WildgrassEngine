## Sea Incense, Sharp Beak (feature 33, step 6f), as the reference's: the
## holder's moves of the item's type × 1.2 in power. The type played
## counts (Liquid Voice's, Weather Ball's); the reference reads the move's
## own.
extends WgItemEffect

## Each item's type.
const TYPES: Dictionary[StringName, StringName] = {
	&"sea_incense": &"water",
	&"sharp_beak": &"flying",
}
## The power, times this.
const FACTOR := 1.2


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	return FACTOR if user == holder and TYPES.get(name) == move.type else 1.0
