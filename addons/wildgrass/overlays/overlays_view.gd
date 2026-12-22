## Draws `Wildgrass.overlays` each frame (feature 48), as the reference's
## order: over the map, the map's fog, then the overlay over the map and the
## fog, both under the screen's tone; each a full-screen rectangle whose
## shader reads the screen under it, its material made once. In the map's
## picture (`WgScreenService.picture_of_map`). Made by the engine; a game
## does not place it.
extends Node

const _Overlays := preload("res://addons/wildgrass/overlays/overlays.gd")
const _ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")

## The canvas layer of the overlays: over the map (0), under the screen's
## tone (10).
const LAYER := 5

var overlays: _Overlays
## The map's fog's rectangle and the overlay's.
var fog: ColorRect
var overlay: ColorRect

var _maps: WgMapsService


func _init(shown: _Overlays, maps: WgMapsService) -> void:
	overlays = shown
	_maps = maps
	name = "Overlays"
	# After the walkers' moves: a ripple follows the player where it shows.
	process_priority = 1 << 20
	var layer := CanvasLayer.new()
	layer.name = "Overlays"
	layer.layer = LAYER
	layer.add_to_group(_ScreenView.IN_PICTURE)
	add_child(layer)
	fog = _rectangle(layer, "MapFog")
	overlay = _rectangle(layer, "Overlay")


func _process(_delta: float) -> void:
	draw()


## Shows the overlays as they are now; nothing without a map.
func draw() -> void:
	var on_map := _maps.current != null
	_draw(fog, overlays.map_fog if on_map else null, 0.0, overlays.fog_offset)
	_draw(overlay, overlays.current if on_map else null, overlays.time, overlays.offset)


## `rectangle` showing `shown` (null: hidden), its clock at `time`, its
## picture drifted by `drift`.
func _draw(rectangle: ColorRect, shown: WgOverlay, time: float, drift: Vector2) -> void:
	rectangle.visible = shown != null and shown.shader != null
	if not rectangle.visible:
		return
	var material := rectangle.material as ShaderMaterial
	if material.shader != shown.shader:
		material.shader = shown.shader
	var screen_size := rectangle.size
	var canvas := Transform2D.IDENTITY
	if _maps.host is CanvasItem and (_maps.host as CanvasItem).is_inside_tree():
		canvas = (_maps.host as CanvasItem).get_canvas_transform()
	var period := screen_size
	if shown.on_map and shown.picture != null:
		period = shown.picture.get_size() * shown.zoom
	material.set_shader_parameter(&"blend", shown.blend)
	material.set_shader_parameter(&"opacity", shown.opacity)
	material.set_shader_parameter(&"color", shown.color)
	material.set_shader_parameter(&"clear_middle", shown.clear_middle)
	material.set_shader_parameter(&"tone", shown.tone)
	material.set_shader_parameter(&"time", time)
	material.set_shader_parameter(&"offset", _wrapped(drift, period))
	material.set_shader_parameter(&"screen_size", screen_size)
	material.set_shader_parameter(&"map_origin", canvas.affine_inverse() * Vector2.ZERO)
	material.set_shader_parameter(&"map_scale", canvas.get_scale().x)
	material.set_shader_parameter(&"on_map", shown.on_map)
	material.set_shader_parameter(&"map_speed", shown.map_speed)
	material.set_shader_parameter(&"zoom", shown.zoom)
	material.set_shader_parameter(&"picture", shown.picture)
	material.set_shader_parameter(&"gradient", shown.gradient)
	material.set_shader_parameter(&"point", point_of(shown, canvas, screen_size))


## Where `shown`'s ripple starts, in screen fractions: the middle of its
## cell, or of the player's.
func point_of(shown: WgOverlay, canvas: Transform2D, screen_size: Vector2) -> Vector2:
	var at := Vector2.ZERO
	if shown.at_player and _maps.traveller != null:
		at = _maps.traveller.global_position
	elif _maps.current != null:
		var tile := float(_maps.tile_size())
		at = _maps.current.global_position + (Vector2(shown.point) + Vector2(0.5, 0.5)) * tile
	return (canvas * at) / screen_size if screen_size.x > 0.0 and screen_size.y > 0.0 else at


## `drift` brought within one `period`: the picture repeats, the shader's
## numbers stay small.
static func _wrapped(drift: Vector2, period: Vector2) -> Vector2:
	if period.x <= 0.0 or period.y <= 0.0:
		return drift
	return Vector2(fposmod(drift.x, period.x), fposmod(drift.y, period.y))


## A full-screen rectangle under a copy of the screen, its shader reading it.
static func _rectangle(layer: CanvasLayer, called: String) -> ColorRect:
	var copy := BackBufferCopy.new()
	copy.name = called + "Copy"
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(copy)
	var rectangle := ColorRect.new()
	rectangle.name = called
	rectangle.set_anchors_preset(Control.PRESET_FULL_RECT)
	rectangle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rectangle.material = ShaderMaterial.new()
	rectangle.visible = false
	layer.add_child(rectangle)
	return rectangle
