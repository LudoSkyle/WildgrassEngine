## The `overlays` config (feature 48): the map overlays' presets, each by
## the name `Wildgrass.overlays.start()` takes, as the reference's seven.
class_name WgOverlaysConfig
extends WgConfig

## The engine's shaders, by the name a preset's `shader` gives; a preset
## may give a `res://` path to a game's own instead.
const SHADERS: Dictionary[String, String] = {
	"image": "res://addons/wildgrass/overlays/overlay_image.gdshader",
	"water": "res://addons/wildgrass/overlays/overlay_water.gdshader",
	"fog": "res://addons/wildgrass/overlays/overlay_fog.gdshader",
	"nausea": "res://addons/wildgrass/overlays/overlay_nausea.gdshader",
	"ripple": "res://addons/wildgrass/overlays/overlay_ripple.gdshader",
	"rays": "res://addons/wildgrass/overlays/overlay_rays.gdshader",
}
## `blend`'s names, in `WgOverlay.Blend`'s order.
const BLENDS: Array[String] = ["normal", "add", "subtract", "multiply", "overlay", "screen"]
## The reference's pictures, under the graphics folder.
const IMAGE := "fogs/fog_base.png"
const NOISE := "fogs/noise_texture.png"
const GRADIENT := "fogs/water_color_gradient.png"
## The reference's presets: its drift, a tenth of the screen a clock unit
## (two seconds), in game pixels on its 320 × 240 screen; its clear middle
## 1.5; its colours out of 255.
const DEFAULT_PRESETS: Dictionary[String, Dictionary] = {
	"static_image": {"shader": "image", "picture": IMAGE, "clear_middle": 1.5},
	"scroll": {"shader": "image", "picture": NOISE, "clear_middle": 1.5, "drift": [-16, -12]},
	"water":
	{
		"shader": "water",
		"picture": NOISE,
		"gradient": GRADIENT,
		"blend": "multiply",
		"clear_middle": 1.5,
		"drift": [16, 12],
	},
	"fog":
	{
		"shader": "fog",
		"picture": NOISE,
		"color": [204, 204, 204],
		"clear_middle": 1.5,
		"drift": [16, 12],
	},
	"nausea": {"shader": "nausea"},
	"ripple": {"shader": "ripple", "color": [0, 26, 26, 128], "at_player": true},
	"godrays": {"shader": "rays", "color": [153, 102, 26, 128], "blend": "screen"},
}
## A preset's keys besides `shader`.
const SETTINGS: Array[String] = [
	"picture",
	"gradient",
	"blend",
	"opacity",
	"paused",
	"color",
	"clear_middle",
	"drift",
	"on_map",
	"zoom",
	"map_speed",
	"point",
	"at_player",
	"tone",
]

## Each preset by its name: its `shader` (a name of `SHADERS`, or a
## `res://` path), then any of `SETTINGS`, as `WgOverlay`'s: pictures under
## the graphics folder, `blend` by its name, `color` (0 to 255, alpha
## optional), `drift`, `point` and `tone` as lists of numbers. A game adds
## its own presets here, or changes the engine's.
@export var presets: Dictionary = DEFAULT_PRESETS.duplicate(true)


## The shader `name` stands for: one of the engine's, or a game's path;
## empty for neither.
static func shader_path(name: String) -> String:
	if SHADERS.has(name):
		return SHADERS[name]
	return name if name.begins_with("res://") else ""


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for name: Variant in presets.keys():
		var preset: Dictionary = presets[name] if presets[name] is Dictionary else {}
		if shader_path(str(preset.get("shader", ""))).is_empty():
			problems.append(
				(
					"preset '%s' needs a shader (%s, or a res:// path); left out"
					% [name, SHADERS.keys()]
				)
			)
			presets.erase(name)
			continue
		for key: Variant in preset:
			if key != "shader" and not str(key) in SETTINGS:
				problems.append("preset '%s': unknown setting '%s'" % [name, key])
		if preset.has("blend") and not str(preset["blend"]) in BLENDS:
			problems.append("preset '%s': blend must be one of %s" % [name, BLENDS])
	return problems
