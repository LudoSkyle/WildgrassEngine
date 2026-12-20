## The `lights` config (feature 40): the kinds of dynamic light and their
## animations, each by its number, as the reference's lists.
class_name WgLightsConfig
extends WgConfig

## The modes of a kind: centred on its character, or before it, turned the
## way it faces.
const MODES: Array[String] = ["normal", "direction"]
## The reference's kinds: a large light, a flash light, a small light.
const DEFAULT_KINDS: Array[Dictionary] = [
	{"mode": "normal", "mask": "particles/dynamic_light/circle_320.png", "color": ""},
	{
		"mode": "direction",
		"mask": "particles/dynamic_light/flash_light_mask.png",
		"color": "particles/dynamic_light/flash_light_color.png",
	},
	{"mode": "normal", "mask": "particles/dynamic_light/circle_96.png", "color": ""},
]
## The reference's animations loop over this many ticks.
const LOOP_TICKS := 120

## Each kind by its number: its `mode` (one of `MODES`), its `mask`, the
## picture that lights the dark, and its `color`, a picture drawn in the
## map over the light (empty: none). Pictures are under the graphics folder.
@export var kinds: Array[Dictionary] = DEFAULT_KINDS.duplicate(true)
## Each animation by its number: its `zoom` list and its `opacity` list
## (0 to 255), a value a tick, each looping on its own.
@export var animations: Array[Dictionary] = default_animations()
## The story flag Flash sets (feature 42); empty: none. While it holds, the
## player's lights grow `flash_scale` times, in `flash_ticks` ticks; it is
## cleared as a warp takes the player onto another map, the lights back at
## once. A crossing into a neighbour, a transfer onto the same map and a load
## keep it.
@export var flash_flag := ""
@export var flash_scale := 2.0
@export var flash_ticks := 30


## The reference's animations: steady; a flame, its zoom and opacity
## waving; a light breathing, its zoom waving. Its waves turn by 6.28, not
## 2π, and its opacities drop their fraction.
static func default_animations() -> Array[Dictionary]:
	var flame_zoom: Array = []
	var flame_opacity: Array = []
	var breath_zoom: Array = []
	for tick in LOOP_TICKS:
		var wave := cos(6.28 * tick / LOOP_TICKS)
		flame_zoom.append(0.70 + 0.05 * wave)
		flame_opacity.append(240 + int(15 * wave))
		breath_zoom.append(0.95 + 0.05 * wave)
	return [
		{"zoom": [1.0], "opacity": [255]},
		{"zoom": flame_zoom, "opacity": flame_opacity},
		{"zoom": breath_zoom, "opacity": [255]},
	]


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for kind in kinds:
		if not str(kind.get("mode", "")) in MODES or str(kind.get("mask", "")).is_empty():
			problems.append("each kind needs a mode (%s) and a mask; using the defaults" % [MODES])
			kinds = DEFAULT_KINDS.duplicate(true)
			break
	for animation in animations:
		if not _numbers(animation.get("zoom")) or not _numbers(animation.get("opacity")):
			problems.append("each animation needs zoom and opacity lists; using the defaults")
			animations = default_animations()
			break
	if flash_scale <= 0.0 or flash_ticks < 0:
		problems.append("flash_scale must be above 0 and flash_ticks 0 or more; using 2 and 30")
		flash_scale = 2.0
		flash_ticks = 30
	return problems


## True for a list of numbers, not empty.
static func _numbers(value: Variant) -> bool:
	if not value is Array or (value as Array).is_empty():
		return false
	return (value as Array).all(
		func(number: Variant) -> bool: return number is int or number is float
	)
