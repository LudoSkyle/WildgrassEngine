## Runs what must follow every walker's move each frame, as the reference
## updates them after its characters: the particles, the player's look,
## the lights.
## Processed late.
extends Node

## Each called with the frame's time.
var calls: Array[Callable] = []


func _init() -> void:
	name = "AfterWalkers"
	process_priority = (1 << 20) - 1


func _process(delta: float) -> void:
	for call in calls:
		call.call(delta)
