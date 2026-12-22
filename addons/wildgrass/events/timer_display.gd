## The timer's display (RPG Maker's Control Timer): its minutes and seconds,
## `MM:SS`, at the top right. The engine's is a label in Godot's theme; a
## game's points the screen `timer` to its own scene. It never takes a key.
class_name WgTimerDisplay
extends Control

## The Label showing the time.
@export var label: NodePath = ^"Time"

## The game's configs, given before it enters the tree: a look's.
var config: WgConfigService
## The whole seconds shown.
var seconds := 0


## Called once as the game starts, its scene read, as a screen's: builds
## ahead what its first showing would (a look's font).
static func _prepare(_services: WgServices) -> void:
	pass


## The time as shown: minutes, then seconds, two digits each at least.
static func text_of(whole_seconds: int) -> String:
	var at := maxi(whole_seconds, 0)
	return "%02d:%02d" % [floori(at / 60.0), at % 60]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `whole_seconds`.
func show_seconds(whole_seconds: int) -> void:
	seconds = whole_seconds
	var shown := get_node_or_null(label) as Label
	if shown != null:
		shown.text = text_of(whole_seconds)
