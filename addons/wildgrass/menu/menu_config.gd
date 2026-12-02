## The `menu` config: how the pause menu keeps its cursor, and the keys that
## open an entry straight from the map.
class_name WgMenuConfig
extends WgConfig

## False: back on the first entry at each opening.
@export var keep_cursor := true
## Entry id -> Godot action: that key, on the map, opens the entry as if
## chosen in the menu, the menu not shown (`{"bag": "open_bag"}`). None by
## default.
@export var keys: Dictionary[String, String] = {}
