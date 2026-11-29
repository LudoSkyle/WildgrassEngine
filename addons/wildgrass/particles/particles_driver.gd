## Moves the particles on each frame once every walker has moved, as the
## reference updates them after its characters: processed late.
extends Node

var particles: RefCounted


func _init() -> void:
	name = "Particles"
	process_priority = (1 << 20) - 1


func _process(delta: float) -> void:
	particles.call(&"advance", delta)
