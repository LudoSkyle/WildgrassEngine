## The fifth generation's wild transition over the map (feature 33, step
## 9), as the reference's: the map pinched toward its middle, its radius
## 0 to 0.5, its strength 1 to 0.5 and its fall 0.5 to 1 in `PINCH`; then
## zoomed once to three times about the middle in `ZOOM`. Its trainer one
## zoomed once to `TRAINER_ZOOM_TO` in `TRAINER_ZOOM`, then pinched, its
## radius 0 to 0.5 in `TRAINER_PINCH`, its strength 1 and its fall 0.5.
## A shader reads the map drawn under it.
extends ColorRect

## The screen.
const SCREEN := Vector2(320, 240)
## How long it pinches, then zooms; the zoom at the end.
const PINCH := 0.6
const ZOOM := 0.4
const ZOOM_TO := 3.0
const TRAINER_ZOOM := 0.1
const TRAINER_ZOOM_TO := 1.1
const TRAINER_PINCH := 1.4
const PINCH_SHADER := """
shader_type canvas_item;
uniform sampler2D map : hint_screen_texture, filter_nearest;
uniform float radius = 0.0;
uniform float strength = 1.0;
uniform float fall = 0.5;
uniform float zoom = 1.0;
void fragment() {
	vec2 at = (SCREEN_UV - vec2(0.5)) / zoom;
	float pinched = length(at) / sqrt(2.0);
	if (pinched <= radius) {
		pinched = mix(1.0, exp(-(pinched - radius) / fall), strength);
	} else {
		pinched = 1.0;
	}
	COLOR = texture(map, at * pinched + vec2(0.5));
}
"""

var _trainer := false


## The trainer one if `trainer`.
func setup(trainer: bool) -> void:
	_trainer = trainer
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	var shader := Shader.new()
	shader.code = PINCH_SHADER
	var made := ShaderMaterial.new()
	made.shader = shader
	material = made


## How long it plays: its trainer one if `trainer`.
static func length_of(trainer: bool) -> float:
	return TRAINER_ZOOM + TRAINER_PINCH if trainer else PINCH + ZOOM


## It `seconds` in, 0 to `length_of()`.
func show_at(seconds: float) -> void:
	var shown := trainer_at(seconds) if _trainer else pinch_at(seconds)
	for index in shown.size():
		(material as ShaderMaterial).set_shader_parameter(
			[&"radius", &"strength", &"fall", &"zoom"][index], shown[index]
		)


## Its radius, strength, fall and zoom `seconds` in.
static func pinch_at(seconds: float) -> Array[float]:
	var pinching := clampf(seconds / PINCH, 0.0, 1.0)
	var zooming := clampf((seconds - PINCH) / ZOOM, 0.0, 1.0)
	return [
		lerpf(0.0, 0.5, pinching),
		lerpf(1.0, 0.5, pinching),
		lerpf(0.5, 1.0, pinching),
		lerpf(1.0, ZOOM_TO, zooming),
	]


## The trainer one's radius, strength, fall and zoom `seconds` in.
static func trainer_at(seconds: float) -> Array[float]:
	return [
		lerpf(0.0, 0.5, clampf((seconds - TRAINER_ZOOM) / TRAINER_PINCH, 0.0, 1.0)),
		1.0,
		0.5,
		lerpf(1.0, TRAINER_ZOOM_TO, clampf(seconds / TRAINER_ZOOM, 0.0, 1.0)),
	]
