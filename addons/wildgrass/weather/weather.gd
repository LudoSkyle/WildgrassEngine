## The weather of the maps outside (of every map, as the `weather` config
## says): the one on, a map's own, and the weathers known (registered, then
## `res://weather/<id>.tres`, then what sources give; `none`, the engine's).
class_name WgWeatherService
extends RefCounted

## The weather on changed.
signal changed(old: StringName, new: StringName)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## What draws the weather, under the maps' host.
var layer: WgWeatherLayer
## The day and night the sun's tone fades with.
var daytime: WgDaytimeService
## The zones whose weather is put on as the player enters them.
var zones: WgZonesService
## The story whose flags say the weather shown (the config's
## `weather_flags`), given by the engine.
var story: WgStoryService
## The weather on, unless the current map has its own; saved.
var current: StringName = &"none":
	set(value):
		current = value
		_cleared = false
		_tell()
## How strong the weather on is, 0 to 9 (an event's): how many of its
## particles fall and how opaque its layer (`WgWeatherLayer.power`); saved.
var power := 9:
	set(value):
		power = clampi(value, 0, 9)
		_refresh()

var _catalog: _Catalog
var _none: WgWeather
var _maps: WgMapsService
var _shown: StringName = &"none"
## Blown away until the map changes (Defog, feature 42).
var _cleared := false
var _config: _ConfigRegistry
## How long the change under way takes to come (`change()`).
var _fade_seconds := 0.0


func _init(paths: _Paths, logger: _Log, config_registry: _ConfigRegistry) -> void:
	log = logger
	_config = config_registry
	_catalog = _Catalog.new(paths, logger, &"weather", WgWeather, &"weather", "weather")
	_none = WgWeather.new()
	_none.id = &"none"
	_none.name = "wg.weather.clear"


## The `weather` config.
func config() -> WgWeatherConfig:
	return _config.get_config(&"weather") as WgWeatherConfig


## Makes `weather` known by its id; it wins over a resource or a source's.
func register(weather: WgWeather) -> void:
	_catalog.register(weather, weather.id)


## Adds an origin of weathers: `read` is given an id the engine does not have
## and returns its `WgWeather`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The weather of that id: `none` is the engine's unless the game has its
## own; null, logged once, if unknown.
func find(id: StringName) -> WgWeather:
	var found := _catalog.find(id, id != &"none") as WgWeather
	return found if found != null or id != &"none" else _none


## Every weather's id, `none` first.
func ids() -> Array[StringName]:
	var known: Array[StringName] = [&"none"]
	for id in _catalog.ids():
		if id != &"none":
			known.append(id)
	return known


## Follows the current map: its own weather wins.
func follow(maps: WgMapsService) -> void:
	_maps = maps
	_shown = shown()
	maps.map_changed.connect(_on_map_changed)
	maps.zone_changed.connect(_on_zone_changed)


## The `weather` part of a saved game: the weather on and its power.
func state() -> Dictionary:
	return {"current": str(current), "power": power}


func restore(saved: Dictionary) -> void:
	power = int(saved.get("power", 9))
	current = StringName(str(saved.get("current", "none")))


## A new game: no weather, at full power.
func reset() -> void:
	power = 9
	current = &"none"


## Puts weather `id` on at `new_power` (0 to 9), coming over `seconds`
## (TIM-070): its share of particles eases in from what shows; for `none`,
## the weather shown falls on, thinning, until it is gone. `current` and
## `power` are the new ones at once.
func change(id: StringName, new_power: int, seconds := 0.0) -> void:
	_fade_seconds = maxf(seconds, 0.0)
	power = new_power
	current = id
	_fade_seconds = 0.0


## Entering a zone with a weather of its own puts it on, at full power, over
## the config's `zone_fade_seconds`; `none` over them only on a map one flies
## out of (outside, `warp_out`), else at once (TIM-069).
func _on_zone_changed(_old: StringName, new_zone: StringName) -> void:
	var zone: WgZone = zones.find(new_zone) if zones != null and zones.has(new_zone) else null
	if zone == null or zone.weather.is_empty():
		return
	var map: WgMap = _maps.current if _maps != null else null
	var flown_out := map != null and map.outside and map.warp_out
	var seconds := config().zone_fade_seconds if zone.weather != &"none" or flown_out else 0.0
	change(zone.weather, 9, seconds)


func _on_map_changed(_map: WgMap) -> void:
	_cleared = false
	_tell()
	_refresh()


## The id of the weather shown now: `none` once cleared on the map, else
## the current map's own, else `current`.
func shown() -> StringName:
	if _cleared:
		return &"none"
	var map: WgMap = _maps.current if _maps != null else null
	if map != null and not map.weather.is_empty():
		return map.weather
	return current


## The weather shown now; `none` if it is unknown.
func weather() -> WgWeather:
	var found := find(shown())
	return found if found != null else _none


## Clears the weather shown until the player leaves the map (Defog,
## feature 42): it shows `none`, `current` kept for the next map.
func clear_on_map() -> void:
	_cleared = true
	_tell()


## The next weather known, then `none`: the debug tools.
func cycle() -> void:
	var known := ids()
	current = known[(known.find(current) + 1) % known.size()]


func _tell() -> void:
	var now := shown()
	if now != _shown:
		var old := _shown
		_shown = now
		_flag(now)
		changed.emit(old, now)
		_refresh()


## Sets the story flags of weather `now` (`weather_flags`), those of the
## other weathers cleared first.
func _flag(now: StringName) -> void:
	if story == null:
		return
	var flags: Dictionary = config().weather_flags
	for other: Variant in flags:
		for flag: Variant in flags[other]:
			story.clear_flag(StringName(str(flag)))
	for flag: Variant in flags.get(String(now), []):
		story.set_flag(StringName(str(flag)))


## The layer draws the weather shown on a map outside, nothing inside; on
## every map if the config says so.
func _refresh() -> void:
	if _maps == null or not is_instance_valid(_maps.host):
		return
	if not is_instance_valid(layer):
		layer = WgWeatherLayer.new()
		_maps.host.add_child(layer)
	elif layer.get_parent() != _maps.host:
		# A game gave its own host (a SubViewport's): the weather goes with it.
		layer.reparent(_maps.host, false)
	layer.daytime = daytime
	layer.power = power
	layer.fade_seconds = _fade_seconds
	var map: WgMap = _maps.current
	var drawn := map != null and (map.outside or not config().outside_only)
	layer.show_weather(weather() if drawn else null)
