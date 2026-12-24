## Sets the generation a test's world follows, as its `config/rules.json`
## would from the start.
extends RefCounted

const World := preload("res://tests/support/walking_world.gd")


## `world` reads its configs again, `generation` and `more` in its `rules`.
static func follow(world: World, generation: int, more := {}) -> void:
	var fields := {"generation": generation}
	fields.merge(more)
	world.sandbox.write_json("config/rules.json", fields)
	world.config._loaded.clear()
