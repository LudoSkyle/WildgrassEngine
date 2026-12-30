## The `pc` config: the items kept at the PC. The reference has no such
## storage: off by default.
class_name WgPcConfig
extends WgConfig

## The game keeps items at the PC; false: a new game puts none there. Items
## stored before stay, saved with the game.
@export var item_storage := false
## The most different items the PC holds; 0: no limit.
@export var max_items := 0
## The most of one item the PC holds; 0: no limit.
@export var max_count := 999
## What the PC of a new game holds: item id -> count.
@export var starting_items: Dictionary = {}


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if max_items < 0:
		problems.append("max_items cannot be negative, got %d; using 0" % max_items)
		max_items = 0
	if max_count < 0:
		problems.append("max_count cannot be negative, got %d; using 999" % max_count)
		max_count = 999
	return problems
