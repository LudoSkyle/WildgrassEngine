## Studio's words for the map overlays and the map's fog (feature 48), as
## its scripts say them: `start_overlay(:fog)`, `stop_overlay`,
## `current_overlay_preset` (`map_overlay`) and its settings by the
## reference's names, `update_overlay_position`, `save_this_fog`,
## `clear_saved_fog`. The script context's chain holds it between the
## message words and the party's. The Studio layer's; nothing of the engine
## depends on it.
extends "res://addons/wildgrass/studio/studio_message_words.gd"

## Where the reference's pictures of overlays are, under the graphics folder.
const FOGS := "fogs/"


## An overlay as Studio's scripts hold it: the reference's setting names,
## each changing the engine's `WgOverlay` underneath.
class Preset:
	extends RefCounted

	## The engine's overlay.
	var overlay: WgOverlay
	## 0 to 1.
	var opacity: float:
		get:
			return overlay.opacity
		set(value):
			overlay.opacity = clampf(value, 0.0, 1.0)
	## `normal`, `add`, `subtract`, `multiply`, `overlay` or `screen`; another
	## is reported and left as it was.
	var blend_mode: StringName:
		get:
			return StringName(WgOverlaysConfig.BLENDS[overlay.blend])
		set(value):
			var found := WgOverlaysConfig.BLENDS.find(str(value))
			if found >= 0:
				overlay.blend = found as WgOverlay.Blend
			else:
				_overlays.log.error(&"overlays", "no blend mode '%s'" % value)
	var sample_color: Color:
		get:
			return overlay.color
		set(value):
			overlay.color = value
	var distance_factor: float:
		get:
			return overlay.clear_middle
		set(value):
			overlay.clear_middle = value
	## The picture's and the noise's name, under `graphics/fogs/`.
	var extra_texture_name: String:
		get:
			return _name_of(overlay.picture)
		set(value):
			overlay.picture = _overlays.picture(FOGS + value + ".png")
	var noise_texture_name: String:
		get:
			return extra_texture_name
		set(value):
			extra_texture_name = value
	var color_gradient_texture_name: String:
		get:
			return _name_of(overlay.gradient)
		set(value):
			overlay.gradient = _overlays.picture(FOGS + value + ".png")
	## The reference's drift: screens a clock unit, the picture's point
	## moving that way; the engine's, game pixels a second the other way.
	var direction1: Vector2:
		get:
			return -overlay.drift / (_overlays.screen_size() * WgOverlaysService.CLOCK_SPEED)
		set(value):
			overlay.drift = -value * _overlays.screen_size() * WgOverlaysService.CLOCK_SPEED
	var map_affix: bool:
		get:
			return overlay.on_map
		set(value):
			overlay.on_map = value
	var zoom: float:
		get:
			return overlay.zoom
		set(value):
			overlay.zoom = value
	var paused: bool:
		get:
			return overlay.paused
		set(value):
			overlay.paused = value
	## `game_player`, or a cell `[x, y]`; another is reported and left out.
	var position: Variant:
		get:
			return &"game_player" if overlay.at_player else [overlay.point.x, overlay.point.y]
		set(value):
			_place(value)
	## The screen, in game pixels.
	var resolution: Vector2:
		get:
			return _overlays.screen_size()

	var _overlays: WgOverlaysService

	func _init(shown: WgOverlay, overlays: WgOverlaysService) -> void:
		overlay = shown
		_overlays = overlays

	func _place(value: Variant) -> void:
		if value is StringName or value is String:
			if str(value) == "game_player":
				overlay.at_player = true
				return
		elif value is Vector2i or value is Vector2:
			overlay.point = Vector2i(value)
			overlay.at_player = false
			return
		elif value is Array and (value as Array).size() == 2:
			overlay.point = Vector2i(int(value[0]), int(value[1]))
			overlay.at_player = false
			return
		_overlays.log.error(&"overlays", "a position is game_player or [x, y], not %s" % [value])

	static func _name_of(picture: Texture2D) -> String:
		return picture.resource_path.get_file().get_basename() if picture != null else ""


## Starts the preset `preset` (`start_overlay(:fog)`) and gives it; null,
## reported, for one the config lacks.
func start_overlay(preset: Variant) -> Preset:
	var overlays := _overlays()
	if overlays == null:
		return null
	var started := overlays.start(StringName(str(preset)))
	return Preset.new(started, overlays) if started != null else null


## Takes the overlay off (`stop_overlay`).
func stop_overlay() -> void:
	var overlays := _overlays()
	if overlays != null:
		overlays.stop()


## The overlay showing (`current_overlay_preset`); null for none.
func current_overlay_preset() -> Preset:
	var overlays := _overlays()
	if overlays == null or overlays.current == null:
		return null
	return Preset.new(overlays.current, overlays)


## The overlay showing (`map_overlay`), as `current_overlay_preset`.
func map_overlay() -> Preset:
	return current_overlay_preset()


## Moves the overlay's point (`update_overlay_position`): `game_player` or
## a cell `[x, y]`; nothing without an overlay.
func update_overlay_position(position: Variant) -> void:
	var shown := current_overlay_preset()
	if shown != null:
		shown.position = position


## Puts the map's fog aside (`save_this_fog`): a map outside with no fog of
## its own shows it.
func save_this_fog() -> void:
	var overlays := _overlays()
	if overlays != null:
		overlays.keep_map_fog()


## Forgets the fog put aside (`clear_saved_fog`).
func clear_saved_fog() -> void:
	var overlays := _overlays()
	if overlays != null:
		overlays.forget_map_fog()


func _overlays() -> WgOverlaysService:
	var events := _events()
	return events.overlays if events != null else null
