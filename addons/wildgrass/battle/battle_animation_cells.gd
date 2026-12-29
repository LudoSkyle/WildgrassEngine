## The cells of a `WgBattleAnimation` drawn on sprites (features 47 and
## 48): a cell's region of the sheet, place, zoom, angle, mirror, opacity
## and blending, the sheet's hue turned; the materials made once. Shared by
## the battle's player and the map's.
extends RefCounted

const _Animation := preload("res://addons/wildgrass/battle/battle_animation.gd")
## The hue turned by the reference's shader, in YIQ.
const HUE_SHADER := """shader_type canvas_item;
render_mode %s;
uniform float hue = 0.0;
void fragment() {
	vec4 colour = COLOR; // The texture's already, times the node's.
	float y = dot(colour.rgb, vec3(0.299, 0.587, 0.114));
	float i = dot(colour.rgb, vec3(0.596, -0.275, -0.321));
	float q = dot(colour.rgb, vec3(0.212, -0.523, 0.311));
	float angle = atan(q, i) + hue;
	float chroma = sqrt(i * i + q * q);
	i = chroma * cos(angle);
	q = chroma * sin(angle);
	colour.rgb = vec3(
		dot(vec3(y, i, q), vec3(1.0, 0.956, 0.621)),
		dot(vec3(y, i, q), vec3(1.0, -0.272, -0.647)),
		dot(vec3(y, i, q), vec3(1.0, -1.107, 1.704)));
	COLOR = colour;
}
"""
const _MODES: Array[String] = ["blend_mix", "blend_add", "blend_sub"]

## The blending materials, and the hue ones by sheet, hue and blending.
var _blends: Array[Material] = [null, null, null]
var _hues: Dictionary[String, ShaderMaterial] = {}
var _hue_shaders: Array[Shader] = [null, null, null]


## Cell `numbers` of `animation` on `sprite` at `point`, turned `angle`
## degrees, `mirrored` or not; hidden for a pattern the sheet lacks. A
## `FOOT` animation's cell on a picture stands on its bottom.
func draw(
	animation: WgBattleAnimation,
	numbers: PackedFloat32Array,
	sprite: Sprite2D,
	point: Vector2,
	angle: float,
	mirrored: bool
) -> void:
	var region := animation.region_of(int(numbers[_Animation.PATTERN]))
	if not region.has_area():
		sprite.visible = false
		return
	sprite.texture = animation.sheet
	sprite.region_rect = region
	sprite.position = point
	sprite.scale = Vector2(numbers[_Animation.ZOOM_X], numbers[_Animation.ZOOM_Y])
	if (
		animation.anchor == WgBattleAnimation.Anchor.FOOT
		and int(numbers[_Animation.FOCUS]) <= WgBattleAnimation.Focus.TARGET
	):
		# Its bottom on the picture's.
		sprite.position.y -= region.size.y * absf(sprite.scale.y) / 2.0
	sprite.rotation_degrees = -angle
	sprite.flip_h = mirrored
	sprite.modulate = Color(1, 1, 1, clampf(numbers[_Animation.OPACITY], 0.0, 1.0))
	sprite.material = material(animation, int(numbers[_Animation.BLEND]))
	sprite.visible = true


## The material of `blend` with the animation's hue, made once.
func material(animation: WgBattleAnimation, blend: int) -> Material:
	blend = blend if blend >= 0 and blend < 3 else WgBattleAnimation.Blend.NORMAL
	if animation.hue % 360 == 0:
		if blend == WgBattleAnimation.Blend.NORMAL:
			return null
		if _blends[blend] == null:
			var blending := CanvasItemMaterial.new()
			blending.blend_mode = (
				CanvasItemMaterial.BLEND_MODE_ADD
				if blend == WgBattleAnimation.Blend.ADD
				else CanvasItemMaterial.BLEND_MODE_SUB
			)
			_blends[blend] = blending
		return _blends[blend]
	var key := "%s|%d|%d" % [animation.sheet.get_rid().get_id(), animation.hue, blend]
	if not _hues.has(key):
		if _hue_shaders[blend] == null:
			var shader := Shader.new()
			shader.code = HUE_SHADER % _MODES[blend]
			_hue_shaders[blend] = shader
		var hued := ShaderMaterial.new()
		hued.shader = _hue_shaders[blend]
		hued.set_shader_parameter(&"hue", deg_to_rad(360 - animation.hue))
		_hues[key] = hued
	return _hues[key]
