## The items doubling a stat of their species (feature 33), as the
## reference's, silently, never used up: Light Ball (Pikachu's Attack and
## Special Attack), Thick Club (Cubone's and Marowak's Attack), Deep Sea
## Tooth and Deep Sea Scale (Clamperl's Special Attack, Special Defense),
## Metal Powder (Ditto's Defense, not transformed), Quick Powder (Ditto's
## Speed, transformed or not, as the reference's).
extends WgItemEffect

## The stat, times this.
const FACTOR := 2.0
## Item → `[stats, species]`.
const BOOSTS := {
	&"light_ball": [[&"attack", &"special_attack"], [&"pikachu"]],
	&"thick_club": [[&"attack"], [&"cubone", &"marowak"]],
	&"deep_sea_tooth": [[&"special_attack"], [&"clamperl"]],
	&"deep_sea_scale": [[&"special_defense"], [&"clamperl"]],
	&"metal_powder": [[&"defense"], [&"ditto"]],
	&"quick_powder": [[&"speed"], [&"ditto"]],
}
## The item doing nothing on a transformed holder.
const NOT_TRANSFORMED := &"metal_powder"


func stat_modifier(stat: StringName) -> float:
	var boost: Array = BOOSTS[name]
	if stat not in boost[0] or holder.pokemon.species not in boost[1]:
		return 1.0
	if name == NOT_TRANSFORMED and holder.transform != null:
		return 1.0
	return FACTOR
