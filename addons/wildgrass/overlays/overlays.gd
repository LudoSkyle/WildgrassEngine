## Map overlays (feature 48), as the reference's: one full-screen effect at
## a time over the map, started from a preset of the `overlays` config and
## kept across maps; and the map's fog and panorama, RPG Maker's, each
## map's own until an event changes them. Purely visual. The state only:
## its view (`overlays_view.gd`) draws the overlays, the map its panorama.
## Kept by the save.
class_name WgOverlaysService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _MapPanorama := preload("res://addons/wildgrass/maps/map_panorama.gd")
const _CharacterAnimation := preload("res://addons/wildgrass/overlays/character_animation.gd")
const _Cells := preload("res://addons/wildgrass/battle/battle_animation_cells.gd")

## One of RPG Maker's frames: the map's fog fades and tones a tick at a time.
const TICK := 1.0 / 60.0
## The overlay's clock, as the reference's: half a unit a second, from 0 to
## `CLOCK_END`, then from 0 again.
const CLOCK_SPEED := 0.5
const CLOCK_END := 100.0
## The settings the save keeps, as `WgOverlay`'s.
const KEPT: Array[String] = [
	"shader",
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
const _IMAGE_SHADER := "res://addons/wildgrass/overlays/overlay_image.gdshader"

@warning_ignore("shadowed_global_identifier") var log: _Log
## True while the map stands still (a battle played, a screen of its own
## open, given by the engine): the clocks and the fog's changes wait.
var paused: Callable = func() -> bool: return false
## Where the animations played on characters sound and flash the screen;
## given by the engine, null for none.
var audio: WgAudioService
var screen: WgScreenService
## The overlay showing, null for none: `start()` and `stop()` change it.
var current: WgOverlay:
	get:
		return _current
## The overlay's clock (`CLOCK_SPEED`), and how far its picture drifted, in
## game pixels; both from 0 at each start and after a load.
var time := 0.0
var offset := Vector2.ZERO
## The map's fog showing, null for none: the map's own (`WgMap.fog`) as
## it arrives, else what an event set since (`set_map_fog()`).
var map_fog: WgOverlay:
	get:
		return _map_fog
## How far the map's fog drifted, in game pixels.
var fog_offset := Vector2.ZERO
## The map's panorama showing, null for none: the map's own
## (`WgMap.panorama`), else what an event set since (`set_panorama()`).
var panorama: Texture2D:
	get:
		if _panorama_set:
			return _panorama
		return _maps.current.panorama if _maps.current != null else null

var _paths: _Paths
var _config: _ConfigRegistry
var _maps: WgMapsService
var _current: WgOverlay
var _map_fog: WgOverlay
## The fog `keep_map_fog()` put aside, null for none.
var _kept: WgOverlay
## The panorama an event set on the map shown, and that map.
var _panorama: Texture2D
var _panorama_set := false
var _panorama_map: WeakRef
## The animations playing on characters, and their cells' materials.
var _animations: Array[_CharacterAnimation] = []
var _cells := _Cells.new()
var _shaders: Dictionary[String, Shader] = {}
var _pictures: Dictionary[String, Texture2D] = {}
var _fade_target := 0.0
var _fade_ticks := 0
var _tone_target := Vector4.ZERO
var _tone_ticks := 0
var _ticks_time := 0.0


func _init(
	logger: _Log, paths: _Paths, config_registry: _ConfigRegistry, maps: WgMapsService
) -> void:
	log = logger
	_paths = paths
	_config = config_registry
	_maps = maps
	_maps.map_changed.connect(_on_map_changed)


func config() -> WgOverlaysConfig:
	return _config.get_config(&"overlays") as WgOverlaysConfig


## The game's screen, in game pixels: the `display` config's resolution.
func screen_size() -> Vector2:
	var display := _config.get_config(&"display") as WgDisplayConfig
	return Vector2(display.resolution) if display != null else Vector2(320, 240)


## A blank map's fog: `picture` over the map, moving with it, no clear
## middle; the settings an event's fog starts from.
static func new_map_fog(picture: Texture2D = null) -> WgOverlay:
	var fog := WgOverlay.new()
	fog.shader = load(_IMAGE_SHADER) as Shader
	fog.picture = picture
	fog.on_map = true
	return fog


## Shows a copy of the preset `preset` in place of the overlay before, its
## clock from 0, and gives it: its settings may be changed. Null, reported,
## for a preset the config does not have.
func start(preset: StringName) -> WgOverlay:
	var made := make(preset)
	if made == null:
		return null
	_current = made
	time = 0.0
	offset = Vector2.ZERO
	return made


## Takes the overlay off.
func stop() -> void:
	_current = null


## A copy of the preset `preset`, not shown; null, reported, for a preset
## the config does not have.
func make(preset: StringName) -> WgOverlay:
	var found: Variant = config().presets.get(str(preset))
	if not found is Dictionary:
		log.error(&"overlays", "no overlay preset '%s'" % preset)
		return null
	var data := found as Dictionary
	var made := WgOverlay.new()
	made.preset = preset
	made.shader = _shader(WgOverlaysConfig.shader_path(str(data.get("shader", ""))))
	for key: Variant in data:
		if key != "shader":
			_set_from_config(made, str(key), data[key], preset)
	return made


## The picture at `path` under the graphics folder, read once; null, and
## reported, if there is none.
func picture(path: String) -> Texture2D:
	return _texture(_paths.resolve(&"graphics", path)) if not path.is_empty() else null


## Shows `fog` as the map's fog (null: none), until the player leaves the
## map; its changes under way stop.
func set_map_fog(fog: WgOverlay) -> void:
	_map_fog = fog
	fog_offset = Vector2.ZERO
	_fade_ticks = 0
	_tone_ticks = 0


## Shows `picture` as the map's panorama (null: none), until the player
## leaves the map.
func set_panorama(picture: Texture2D) -> void:
	_panorama = picture
	_panorama_set = true
	_panorama_map = weakref(_maps.current)
	if _maps.current != null:
		_MapPanorama.show(_maps.current, picture, _maps.tile_size())


## Plays `animation` once on `walker`, in place of the one it played, over
## the map: RPG Maker's Show Animation. The event goes on at once.
func animate(walker: WgWalker, animation: WgBattleAnimation) -> void:
	if walker == null or animation == null or animation.frames.is_empty():
		return
	var before := walker.get_node_or_null(^"Animation") as _CharacterAnimation
	if before != null:
		_animations.erase(before)
		before.stop()
		walker.remove_child(before)
	var played := _CharacterAnimation.new(animation, walker, _cells, audio)
	played.screen = screen
	played.screen_size = screen_size()
	walker.add_child(played)
	_animations.append(played)
	played.step(0.0)


## The animations playing on characters.
func animations() -> Array[Node2D]:
	var playing: Array[Node2D] = []
	playing.assign(_animations)
	return playing


## Takes the map's fog's opacity to `target` (0 to 1) over `seconds`, in
## RPG Maker's steps; at once for 0.
func fade_map_fog(target: float, seconds := 0.0) -> void:
	_fade_target = clampf(target, 0.0, 1.0)
	_fade_ticks = roundi(seconds / TICK)
	if _fade_ticks <= 0 and _map_fog != null:
		_map_fog.opacity = _fade_target


## Takes the map's fog's tone to `target` over `seconds`, in RPG Maker's
## steps; at once for 0.
func tone_map_fog(target: Vector4, seconds := 0.0) -> void:
	_tone_target = target
	_tone_ticks = roundi(seconds / TICK)
	if _tone_ticks <= 0 and _map_fog != null:
		_map_fog.tone = _tone_target


## Puts the map's fog aside, as it is now: a map outside with no fog of its
## own shows it as the player arrives, until `forget_map_fog()`.
func keep_map_fog() -> void:
	_kept = _map_fog.duplicate() as WgOverlay if _map_fog != null else null


func forget_map_fog() -> void:
	_kept = null


## The fog put aside by `keep_map_fog()`, null for none.
func kept_map_fog() -> WgOverlay:
	return _kept


## Moves the clocks, the drifts and the fog's changes on by `delta`
## seconds, unless the map stands still.
func advance(delta: float) -> void:
	if paused.call():
		return
	if _current != null and not _current.paused:
		time = fmod(time + delta * CLOCK_SPEED, CLOCK_END)
		offset += _current.drift * delta
	if _map_fog != null and not _map_fog.paused:
		fog_offset += _map_fog.drift * delta
	for played: _CharacterAnimation in _animations.duplicate():
		if not is_instance_valid(played) or not played.step(delta):
			_animations.erase(played)
	_ticks_time += delta
	while _ticks_time >= TICK:
		_ticks_time -= TICK
		_tick()


## The `overlays` part of a saved game: the overlay (its preset and the
## settings changed since), the map's fog with its map, the fog put aside.
func state() -> Dictionary:
	var saved := {}
	if _current != null:
		var base := make(_current.preset)
		saved["overlay"] = {
			"preset": str(_current.preset),
			"settings": _settings(_current, base if base != null else WgOverlay.new()),
		}
	if _map_fog != null:
		saved["fog"] = {
			"map": str(_maps.current_id),
			"settings": _settings(_map_fog, new_map_fog()),
		}
	if _kept != null:
		saved["kept"] = _settings(_kept, new_map_fog())
	if _panorama_set:
		saved["panorama"] = {
			"map": str(_maps.current_id),
			"picture": _panorama.resource_path if _panorama != null else "",
		}
	return saved


## Puts a saved game's overlays back, after its map: the overlay from its
## preset (one the config lost is reported and left out), its clock from
## 0; the map's fog if it was this map's.
func restore(saved: Dictionary) -> void:
	reset()
	var overlay: Dictionary = saved.get("overlay") if saved.get("overlay") is Dictionary else {}
	if not overlay.is_empty():
		var made := start(StringName(str(overlay.get("preset", ""))))
		if made != null:
			_take(made, overlay.get("settings"))
	var fog: Dictionary = saved.get("fog") if saved.get("fog") is Dictionary else {}
	if not fog.is_empty() and StringName(str(fog.get("map", ""))) == _maps.current_id:
		var shown := new_map_fog()
		_take(shown, fog.get("settings"))
		set_map_fog(shown)
	if saved.get("kept") is Dictionary:
		_kept = new_map_fog()
		_take(_kept, saved["kept"])
	var shown: Dictionary = saved.get("panorama") if saved.get("panorama") is Dictionary else {}
	if not shown.is_empty() and StringName(str(shown.get("map", ""))) == _maps.current_id:
		set_panorama(_texture(str(shown.get("picture", ""))))


## A new game, or an old save without the part: no overlay, nothing put
## aside, the map's own fog and panorama.
func reset() -> void:
	stop()
	for played: _CharacterAnimation in _animations:
		if is_instance_valid(played):
			played.stop()
	_animations.clear()
	_kept = null
	time = 0.0
	offset = Vector2.ZERO
	_arrive(_maps.current)


## The map's fog as the player arrives on `map`: its own, else the one put
## aside if it is outside, else none. The panorama an event set goes back
## to its map's own.
func _arrive(map: WgMap) -> void:
	var left := _panorama_map.get_ref() as WgMap if _panorama_map != null else null
	if _panorama_set and is_instance_valid(left):
		_MapPanorama.show(left, left.panorama, _maps.tile_size())
	_panorama = null
	_panorama_set = false
	_panorama_map = null
	var fog: WgOverlay = null
	if map != null and map.fog != null:
		fog = map.fog.duplicate() as WgOverlay
	elif map != null and map.outside and _kept != null:
		fog = _kept.duplicate() as WgOverlay
	set_map_fog(fog)


func _on_map_changed(map: WgMap) -> void:
	_arrive(map)


## One of RPG Maker's frames: the fog's opacity and tone a step closer.
func _tick() -> void:
	if _map_fog == null:
		_fade_ticks = 0
		_tone_ticks = 0
		return
	if _fade_ticks > 0:
		_map_fog.opacity = (_map_fog.opacity * (_fade_ticks - 1) + _fade_target) / _fade_ticks
		_fade_ticks -= 1
	if _tone_ticks > 0:
		_map_fog.tone = (_map_fog.tone * (_tone_ticks - 1) + _tone_target) / _tone_ticks
		_tone_ticks -= 1


## The settings of `overlay` that differ from `base`'s, as text JSON
## holds: a picture or a shader by its path.
func _settings(overlay: WgOverlay, base: WgOverlay) -> Dictionary:
	var kept := {}
	for key in KEPT:
		var value: Variant = overlay.get(key)
		if value == base.get(key):
			continue
		if value is Resource or value == null:
			kept[key] = (value as Resource).resource_path if value != null else ""
		else:
			kept[key] = var_to_str(value)
	return kept


## Takes the saved `settings` into `overlay`; a value of the wrong kind is
## left out.
func _take(overlay: WgOverlay, settings: Variant) -> void:
	if not settings is Dictionary:
		return
	for key: Variant in settings:
		var name := str(key)
		if not name in KEPT:
			continue
		var text := str(settings[key])
		var current: Variant = overlay.get(name)
		if name == "shader":
			overlay.shader = _shader(text) if not text.is_empty() else null
		elif name in ["picture", "gradient"]:
			overlay.set(name, _texture(text))
		else:
			var value: Variant = str_to_var(text)
			if typeof(value) == typeof(current):
				overlay.set(name, value)


## The picture at the full `path`, read once; null, and reported, if there
## is none; null for no path. One read from its file is named by it, so
## the save finds it.
func _texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _pictures.has(path):
		var found := _paths.texture(path)
		if found == null:
			_paths.report_missing(path, "overlays")
		elif found.resource_path.is_empty():
			found.resource_path = path
		_pictures[path] = found
	return _pictures[path]


func _shader(path: String) -> Shader:
	if path.is_empty():
		return null
	if not _shaders.has(path):
		_shaders[path] = load(path) as Shader if ResourceLoader.exists(path) else null
		if _shaders[path] == null:
			log.error(&"overlays", "no shader %s" % path)
	return _shaders[path]


## Sets `key` of `overlay` from the config's `value`; a wrong one reported.
func _set_from_config(overlay: WgOverlay, key: String, value: Variant, preset: StringName) -> void:
	var made: Variant = _converted(key, value)
	if key in ["picture", "gradient"]:
		overlay.set(key, made)
		return
	if made == null or typeof(made) != typeof(overlay.get(key)):
		log.error(&"overlays", "preset '%s': %s %s is not one" % [preset, key, value])
		return
	overlay.set(key, made)


# gdlint: disable=max-returns
## The config's `value` for `key` as `WgOverlay` holds it; null if wrong.
func _converted(key: String, value: Variant) -> Variant:
	match key:
		"picture", "gradient":
			return picture(str(value))
		"blend":
			var found := WgOverlaysConfig.BLENDS.find(str(value))
			return found if found >= 0 else null
		"color":
			var numbers := _numbers(value, 3, 4)
			if numbers.is_empty():
				return null
			var alpha: float = numbers[3] if numbers.size() > 3 else 255.0
			return Color(numbers[0] / 255.0, numbers[1] / 255.0, numbers[2] / 255.0, alpha / 255.0)
		"drift":
			var numbers := _numbers(value, 2, 2)
			return Vector2(numbers[0], numbers[1]) if not numbers.is_empty() else null
		"point":
			var numbers := _numbers(value, 2, 2)
			return Vector2i(int(numbers[0]), int(numbers[1])) if not numbers.is_empty() else null
		"tone":
			var numbers := _numbers(value, 4, 4)
			if numbers.is_empty():
				return null
			return Vector4(numbers[0], numbers[1], numbers[2], numbers[3])
		"paused", "on_map", "at_player":
			return value if value is bool else null
	return float(value) if value is int or value is float else null


# gdlint: enable=max-returns


## `value`'s numbers if it is a list of `least` to `most` of them; else
## empty.
static func _numbers(value: Variant, least: int, most: int) -> Array[float]:
	var numbers: Array[float] = []
	if not value is Array or (value as Array).size() < least or (value as Array).size() > most:
		return numbers
	for number: Variant in value:
		if not (number is int or number is float):
			return []
		numbers.append(float(number))
	return numbers
