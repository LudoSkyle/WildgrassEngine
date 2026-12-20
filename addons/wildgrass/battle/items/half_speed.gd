## The items halving their holder's Speed (feature 33), as the reference's:
## the Power items but the Anklet (the reference leaves it out), Macho
## Brace and Iron Ball; silently, never used up.
extends WgItemEffect

## The Speed, times this.
const FACTOR := 0.5


func stat_modifier(stat: StringName) -> float:
	return FACTOR if stat == &"speed" else 1.0
