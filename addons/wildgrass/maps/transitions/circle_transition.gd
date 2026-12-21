## Closes a circle on the middle of the screen, black outside, its edge in
## three rings a quarter darker each, ten pixels wide; then opens it again.
extends WgTransition

const _VEIL_SHADER := preload("res://addons/wildgrass/maps/transitions/circle.gdshader")
## How wide each ring of the edge is, in game pixels.
const RING := 10.0

## How long the circle takes to close, and to open, in seconds.
@export var length := 1.0
## How long the screen stays black once closed, in seconds.
@export var held := 0.25

var _veil: ColorRect
var _radius := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.material = ShaderMaterial.new()
	(_veil.material as ShaderMaterial).shader = _VEIL_SHADER
	add_child(_veil)


func cover() -> void:
	_set_radius(widest())
	await _close_to(0.0)
	if held > 0.0:
		await get_tree().create_timer(held).timeout


func uncover() -> void:
	await _close_to(widest())


## The circle's radius now, in game pixels.
func radius() -> float:
	return _radius


## The radius of the circle wide open: the screen's height, or enough to
## clear the corners of a wider screen.
func widest() -> float:
	return maxf(size.y, size.length() / 2.0 + RING * 3.0)


## How dark `point` of the screen is, 0 to 1: black outside the circle, then
## three quarters, half and a quarter in its rings, clear inside.
func darkness_at(point: Vector2) -> float:
	var away := point.distance_to(size / 2.0)
	for ring in 4:
		if away >= _radius - RING * ring:
			return 1.0 - ring * 0.25
	return 0.0


func _close_to(radius_to: float) -> void:
	if length <= 0.0:
		_set_radius(radius_to)
		return
	var tween := create_tween()
	tween.tween_method(_set_radius, _radius, radius_to, length)
	await tween.finished


func _set_radius(value: float) -> void:
	_radius = value
	var veil := _veil.material as ShaderMaterial
	veil.set_shader_parameter(&"rect_size", size)
	veil.set_shader_parameter(&"radius", value)
	veil.set_shader_parameter(&"ring", RING)
