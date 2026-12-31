## The Poké Radar's chain, at the top left of the map, for a game whose
## `encounters` config turns `show_radar_chain` on. The engine's is a label in
## Godot's theme; a game points the screen `radar_counter` to its own scene.
## It never takes a key.
class_name WgRadarCounter
extends Control

## The Label showing the chain.
@export var label: NodePath = ^"Panel/Chain"

## The game's configs, given before it enters the tree: a look's.
var config: WgConfigService
## The chain shown.
var count := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `chained`, said as `said`; hidden with no chain.
func show_chain(chained: int, said: String) -> void:
	count = chained
	visible = chained > 0
	var shown := get_node_or_null(label) as Label
	if shown != null:
		shown.text = said
