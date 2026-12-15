## The `particles` config: the set of particles read where the ground names
## none, chosen by a story value.
class_name WgParticlesConfig
extends WgConfig

## The story value naming the set: its number, above 0, is put into
## `set_format`; empty, or 0: no set.
@export var set_value := ""
## The set's name from the number, `%d` standing for it.
@export var set_format := "%d"


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if not set_format.contains("%d"):
		problems.append("set_format must hold %%d, got '%s'; using '%%d'" % set_format)
		set_format = "%d"
	return problems
