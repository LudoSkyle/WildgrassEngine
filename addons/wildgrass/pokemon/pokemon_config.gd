## The `pokemon` config: how far Pokémon grow.
class_name WgPokemonConfig
extends WgConfig

## The highest level.
@export var max_level := 100
## The most effort values in a stat, and in all of them.
@export var max_ev := 252
@export var max_ev_total := 510
## The game's egg (feature 30): `{icon, front}`, pictures' paths, shown for
## an egg whose form gives none. Empty: such an egg shows no picture.
@export var egg_pictures: Dictionary = {}


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if max_level < 1:
		problems.append("max_level %d is below 1; using 100" % max_level)
		max_level = 100
	if max_ev < 0:
		problems.append("max_ev %d is below 0; using 252" % max_ev)
		max_ev = 252
	if max_ev_total < 0:
		problems.append("max_ev_total %d is below 0; using 510" % max_ev_total)
		max_ev_total = 510
	return problems
