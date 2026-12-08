## Choice Band, Choice Specs, Choice Scarf, Assault Vest (feature 33, step
## 6f), as the reference's: one of the holder's stats × 1.5
## (`stat_modifier`, after its stage, kept on a critical hit). Their
## refusals: step 6fb.
extends WgItemEffect

## Each item's stat.
const STATS: Dictionary[StringName, StringName] = {
	&"choice_band": &"attack",
	&"choice_specs": &"special_attack",
	&"choice_scarf": &"speed",
	&"assault_vest": &"special_defense",
}
## Its stat, times this.
const FACTOR := 1.5


func stat_modifier(stat: StringName) -> float:
	return FACTOR if STATS.get(name) == stat else 1.0
