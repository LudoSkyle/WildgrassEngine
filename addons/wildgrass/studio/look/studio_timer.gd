## The timer drawn as Studio draws it (feature 27, the reference's timer):
## its minutes and seconds in font 0, colour 9, shadowed, centred in the 48
## pixels at the top right, its line 32 high. Point
## `wildgrass/screens/timer` to its scene.
class_name WgStudioTimer
extends WgTimerDisplay

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## Its box's width and height, against the screen's top right corner.
const BOX := Vector2i(48, 32)
const COLOR := 9

var look: WgStudioLookConfig


## Reads its font and theme as the game starts.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")


func _ready() -> void:
	super._ready()
	if look == null:
		look = _Look.config_of(config)
	theme = _Look.text_theme(look)
	var corner := Control.new()
	corner.name = "Corner"
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var written := _Frame.new(look, null).label(
		corner, Vector2(-BOX.x, 0), BOX.x, HORIZONTAL_ALIGNMENT_CENTER, COLOR, "0", false, BOX.y
	)
	written.name = "Time"
	label = ^"Corner/Time"


func show_seconds(whole_seconds: int) -> void:
	super.show_seconds(whole_seconds)
	_Look.follow_shadow(get_node(label) as Label)
