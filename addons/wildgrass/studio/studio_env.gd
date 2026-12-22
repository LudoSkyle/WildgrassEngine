# gdlint: disable=max-public-methods
# Studio's `$env` API: each public method is a word Studio's scripts call.
## The environment's words of Studio's scripts (`$env`): the world map's
## (feature 38), the player's place on it, put elsewhere until the next
## warp, and a script's markers; the ground under the player by Studio's
## system tags, the moment of the day by its switches, the zones visited,
## the weather shown by the reference's numbers.
## A world map or a zone is named by its number in Studio (`studio_number`).
extends RefCounted

const _StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")
const _StudioDaytime := preload("res://addons/wildgrass/studio/studio_daytime.gd")
const _Tags := preload("res://addons/wildgrass/studio/studio_system_tags.gd")

## The reference's switch saying the map is outside (`Env_CanFly`).
const OUTSIDE_FLAG := &"switch_20"
## `get_zone_type`'s numbers of the ground, by Studio's system tag; 0 for
## any other (a building).
const ZONE_TYPES: Dictionary[int, int] = {
	_Tags.SystemTags.TGrass: 1,
	_Tags.SystemTags.TTallGrass: 2,
	_Tags.SystemTags.TCave: 3,
	_Tags.SystemTags.TMount: 4,
	_Tags.SystemTags.TSand: 5,
	_Tags.SystemTags.TPond: 6,
	_Tags.SystemTags.TSea: 7,
	_Tags.SystemTags.TUnderWater: 8,
	_Tags.SystemTags.TSnow: 9,
	_Tags.SystemTags.TIce: 10,
}

## The reference's weathers by number (`apply_weather`,
## `current_weather`).
const WEATHER_NAMES: Array[StringName] = [
	&"none",
	&"rain",
	&"sunny",
	&"sandstorm",
	&"hail",
	&"fog",
	&"hardsun",
	&"hardrain",
	&"strong_winds",
	&"snow",
]
## The weather the engine shows for the reference's that it has not: its
## hail drawn as snow, its harsh sun and heavy rain as sun and rain.
const SHOWN_AS: Dictionary[StringName, StringName] = {
	&"hail": &"snow",
	&"hardsun": &"sunny",
	&"hardrain": &"rain",
	&"strong_winds": &"none",
}
## The reference's weather of the one the engine shows: a snow (a zone's or
## an event's) is its hail, a storm its rain; one of the `snow` category,
## its snow.
const READ_AS: Dictionary[StringName, StringName] = {&"snow": &"hail", &"storm": &"rain"}

var _zones: WgZonesService
var _events: WeakRef


func _init(zones: WgZonesService, events: WgEventsService = null) -> void:
	_zones = zones
	_events = weakref(events)


## The id of the world map numbered `number`; empty, logged, if none.
func id_of(number: int) -> StringName:
	for id in _zones.world_map_ids():
		if _StudioZones.number_of(_zones.world_map(id)) == number:
			return id
	_zones.log.error(&"zones", "no world map numbered %d" % number)
	return &""


## Puts the player at (`new_x`, `new_y`) of world map `new_worldmap_id`
## (null: its zone's) until the next warp; nothing on a number no world map
## has (logged).
func set_worldmap_position(new_x: int, new_y: int, new_worldmap_id: Variant = null) -> void:
	var id: StringName = &""
	if new_worldmap_id != null:
		id = id_of(int(new_worldmap_id))
		if id.is_empty():
			return
	_zones.set_world_map_position(Vector2i(new_x, new_y), id)


## Gives the player its zone's place on the world map back.
func reset_worldmap_position() -> void:
	_zones.reset_world_map_position()


## Puts marker `filename` (a picture of `interface/worldmap/icons/`) at
## (`x`, `y`) of world map `worldmap_id`: `ox_mode`, `oy_mode` `center` on
## the cell's centre, `base` on its edge.
func add_worldmap_custom_icon(
	filename: String,
	worldmap_id: int,
	x: int,
	y: int,
	ox_mode: StringName = &"center",
	oy_mode: StringName = &"center"
) -> void:
	var id := id_of(worldmap_id)
	if not id.is_empty():
		_zones.add_world_map_marker(StringName(filename), id, Vector2i(x, y), ox_mode, oy_mode)


## Takes every marker `filename` off (`x`, `y`) of world map `worldmap_id`.
func remove_worldmap_custom_icon(filename: String, worldmap_id: int, x: int, y: int) -> void:
	var id := id_of(worldmap_id)
	if not id.is_empty():
		_zones.remove_world_map_marker(StringName(filename), id, Vector2i(x, y))


## True inside: the map not outside (switch 20 off) and no system tag under
## the player (`building?`).
func building() -> bool:
	return not _story_has(OUTSIDE_FLAG) and _tag() == 0


## True outside with no system tag under the player (`grass?`), as the
## reference's.
func grass() -> bool:
	return _story_has(OUTSIDE_FLAG) and _tag() == 0


## The system tag under the player is grass, tall grass, a cave, a mountain,
## sand (wet too), a pond, the sea, under water, ice, snow or ice
## (`tall_grass?`, `very_tall_grass?`, `cave?`, `mount?`, `sand?`, `pond?`,
## `sea?`, `under_water?`, `ice?`, `snow?`).
func tall_grass() -> bool:
	return _tag() == _Tags.SystemTags.TGrass


func very_tall_grass() -> bool:
	return _tag() == _Tags.SystemTags.TTallGrass


func cave() -> bool:
	return _tag() == _Tags.SystemTags.TCave


func mount() -> bool:
	return _tag() == _Tags.SystemTags.TMount


func sand() -> bool:
	return _tag() in [_Tags.SystemTags.TSand, _Tags.SystemTags.TWetSand]


func pond() -> bool:
	return _tag() == _Tags.SystemTags.TPond


func sea() -> bool:
	return _tag() == _Tags.SystemTags.TSea


func under_water() -> bool:
	return _tag() == _Tags.SystemTags.TUnderWater


func ice() -> bool:
	return _tag() == _Tags.SystemTags.TIce


func snow() -> bool:
	return _tag() in [_Tags.SystemTags.TSnow, _Tags.SystemTags.TIce]


## The ground under the player as a number (`get_zone_type`): 1 tall grass,
## 2 taller grass, 3 cave, 4 mountain, 5 sand, 6 pond, 7 sea, 8 under
## water, 9 snow (ice too, unless `ice_prio`: 10), 10 ice, 0 any other.
func get_zone_type(ice_prio := false) -> int:
	var tag := _tag()
	if tag == _Tags.SystemTags.TWetSand:
		return 5
	if tag == _Tags.SystemTags.TIce and not ice_prio:
		return 9
	return convert_zone_type(tag)


## Studio's system tag `system_tag` as `get_zone_type`'s number
## (`convert_zone_type`); wet sand is 0, as the reference's.
func convert_zone_type(system_tag: int) -> int:
	return ZONE_TYPES.get(system_tag, 0)


## True if the cell the player faces is a pond or the sea (`can_fish?`).
func can_fish() -> bool:
	var player := _player()
	return (
		player != null
		and (
			_StudioTileData.system_tag_at(_tiles(), player.cell + player.facing)
			in [_Tags.SystemTags.TPond, _Tags.SystemTags.TSea]
		)
	)


## The moment of the day by Studio's switches 11 to 14 (`day?`, `night?`,
## `morning?`, `sunset?`).
func day() -> bool:
	return _moment(&"day")


func night() -> bool:
	return _moment(&"night")


func morning() -> bool:
	return _moment(&"dawn")


func sunset() -> bool:
	return _moment(&"dusk")


## Studio's number of the player's zone (`current_zone`,
## `get_current_zone`); -1 if none.
func current_zone() -> int:
	return _StudioZones.number_of(_zones.current())


func get_current_zone() -> int:
	return current_zone()


## True if the player entered the zone Studio numbers `zone`
## (`visited_zone?`).
func visited_zone(zone: Variant) -> bool:
	var id := (
		(zone as WgZone).id if zone is WgZone else _StudioZones.zone_numbered(_zones, int(zone))
	)
	return _zones.is_visited(id)


## True if the player entered a zone of the world map Studio numbers
## `worldmap` (`visited_worldmap?`).
func visited_worldmap(worldmap: int) -> bool:
	for id in _zones.world_map_ids():
		if _StudioZones.number_of(_zones.world_map(id)) == worldmap:
			return _zones.is_world_map_visited(id)
	return false


## Puts the reference's weather `id` (its number or name) on, at the
## weather's power (`apply_weather`), its snow the game's first weather of
## the `snow` category, else its hail's; a battle's `duration` is the battle's
## own, left out. An unknown one is none.
func apply_weather(id: Variant, _duration: Variant = null) -> void:
	var weather := _weather()
	if weather == null:
		return
	var named: StringName = (
		StringName(str(id)) if id is String or id is StringName else _weather_named(int(id))
	)
	if not named in WEATHER_NAMES:
		named = &"none"
	weather.current = _snow_of(weather) if named == &"snow" else SHOWN_AS.get(named, named)


## The reference's number of the weather shown (`current_weather`), its
## name (`current_weather_db_symbol`); a weather it has not is 0, `none`.
func current_weather() -> int:
	return WEATHER_NAMES.find(current_weather_db_symbol())


func current_weather_db_symbol() -> StringName:
	var weather := _weather()
	var shown: StringName = weather.shown() if weather != null else &"none"
	if shown != &"none" and weather.weather().category == &"snow":
		return &"snow"
	var named: StringName = READ_AS.get(shown, shown)
	return named if named in WEATHER_NAMES else &"none"


## The weather shown by the reference's names: `rain?`, `hardrain?`,
## `global_rain?` (either), `sunny?`, `hardsun?`, `global_sunny?`,
## `strong_winds?`, `sandstorm?`, `hail?`, `snowing?`,
## `global_snowing?` (snow or hail), `fog?`, `normal?` (none).
## `snowing?` holds for a weather of the `snow` category alone.
func rain() -> bool:
	return current_weather_db_symbol() == &"rain"


func hardrain() -> bool:
	return current_weather_db_symbol() == &"hardrain"


func global_rain() -> bool:
	return rain() or hardrain()


func sunny() -> bool:
	return current_weather_db_symbol() == &"sunny"


func hardsun() -> bool:
	return current_weather_db_symbol() == &"hardsun"


func global_sunny() -> bool:
	return sunny() or hardsun()


func strong_winds() -> bool:
	return current_weather_db_symbol() == &"strong_winds"


func sandstorm() -> bool:
	return current_weather_db_symbol() == &"sandstorm"


func hail() -> bool:
	return current_weather_db_symbol() == &"hail"


func snowing() -> bool:
	return current_weather_db_symbol() == &"snow"


func global_snowing() -> bool:
	return snowing() or hail()


func fog() -> bool:
	return current_weather_db_symbol() == &"fog"


func normal() -> bool:
	return current_weather_db_symbol() == &"none"


func _moment(moment: StringName) -> bool:
	for flag: String in _StudioDaytime.MOMENT_FLAGS.get(String(moment), []):
		if _story_has(StringName(flag)):
			return true
	return false


func _tag() -> int:
	var player := _player()
	return _StudioTileData.system_tag_at(_tiles(), player.cell) if player != null else 0


func _player() -> WgWalker:
	var events: WgEventsService = _events.get_ref()
	return events.maps.traveller if events != null and events.maps != null else null


func _tiles() -> WgTilesService:
	var events: WgEventsService = _events.get_ref()
	return events.tiles if events != null else null


func _weather() -> WgWeatherService:
	var events: WgEventsService = _events.get_ref()
	return events.weather if events != null else null


## The first weather of the `snow` category; `snow` (its hail's) if none.
static func _snow_of(weather: WgWeatherService) -> StringName:
	for id in weather.ids():
		var known := weather.find(id)
		if known != null and known.category == &"snow":
			return id
	return &"snow"


static func _weather_named(number: int) -> StringName:
	return WEATHER_NAMES[number] if number >= 0 and number < WEATHER_NAMES.size() else &"none"


func _story_has(flag: StringName) -> bool:
	var events: WgEventsService = _events.get_ref()
	return events != null and events.story != null and events.story.has(flag)
