## Studio's switches and variables the engine keeps (feature 36), read from
## it and written to it as the reference's scripts set them: 23 on the bike,
## 17 on the Acro Bike, 76 held on it; 20 the player may fly out of the map
## (it is outside), 21 dig out of it (inside, warps allowed). And, as the
## reference's, a warp from outside onto a map one digs out of keeps where
## the player was in variables 23, 24 and 25: the Escape Rope's way back.
## The Studio layer's; nothing of the engine depends on it.
extends RefCounted

const BIKE := &"switch_23"
const ACRO_BIKE := &"switch_17"
const HELD := &"switch_76"
const CAN_FLY := &"switch_20"
const CAN_DIG := &"switch_21"
## The map number, x and y the player left outside.
const DIG_VALUES: Array[StringName] = [&"variable_23", &"variable_24", &"variable_25"]
const _StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

## The story holding them, while held.
var _story: WeakRef
var _maps: WeakRef
var _tiles: WgTilesService
var _config: WgConfigService
var _log: WgLogService
## At a warp's start, the player outside: [its map's number, x, y].
var _left := []


## Makes the switches views of the services' ride and maps.
func hold(services: WgServices) -> void:
	var story := services.story
	var ride := services.ride
	var maps := services.maps
	if story == null or ride == null or maps == null:
		return
	for pair: Array in [[BIKE, &"bike"], [ACRO_BIKE, &"acro_bike"]]:
		var flag: StringName = pair[0]
		var bike: StringName = pair[1]
		story.hold_flag(
			flag,
			func() -> bool: return ride.mode == bike,
			func(on: bool) -> void: _ride_bike(ride, bike, on)
		)
	story.hold_flag(HELD, func() -> bool: return ride.held, func(on: bool) -> void: ride.held = on)
	story.hold_flag(CAN_FLY, _can_fly, _keep)
	story.hold_flag(CAN_DIG, _can_dig, _keep)
	_story = weakref(story)
	_maps = weakref(maps)
	_tiles = services.tiles
	_config = services.config
	_log = services.log
	maps.covered.connect(_on_covered)
	maps.traveller_arrived.connect(_on_traveller_arrived)


## Gives the switches back to the story.
func release() -> void:
	var story: WgStoryService = _story.get_ref() if _story != null else null
	if story != null:
		for flag: StringName in [BIKE, ACRO_BIKE, HELD, CAN_FLY, CAN_DIG]:
			story.release_flag(flag)
	var maps: WgMapsService = _maps.get_ref() if _maps != null else null
	if maps != null:
		maps.covered.disconnect(_on_covered)
		maps.traveller_arrived.disconnect(_on_traveller_arrived)
	_story = null
	_maps = null
	_left = []


## Switch 20: the map shown is outside.
func _can_fly() -> bool:
	var map := _map()
	return map != null and map.outside


## Switch 21: the map shown is inside, and one warps out of it.
func _can_dig() -> bool:
	var map := _map()
	return map != null and not map.outside and not map.has_meta(_StudioMaps.NO_WARP)


## Switches 20 and 21 are the map's: a script setting them changes nothing.
func _keep(_on: bool) -> void:
	pass


func _map() -> WgMap:
	var maps: WgMapsService = _maps.get_ref() if _maps != null else null
	return maps.current if maps != null else null


## A warp starts, the map left still shown: where the player stands, if
## outside; else nothing, whatever an earlier warp kept.
func _on_covered() -> void:
	_left = _way_back()


func _way_back() -> Array:
	var maps: WgMapsService = _maps.get_ref()
	var player := maps.traveller as WgWalker
	if player == null or not _can_fly():
		return []
	var numbers := (_config.get_config(&"map") as WgMapConfig).numbers
	var number: Variant = numbers.find_key(maps.current_id)
	if number == null:
		_log.warn(
			&"studio",
			"the Escape Rope's way back: map '%s' has no number in the map config" % maps.current_id
		)
		return []
	var cell := player.cell - _tiles.cell_of(maps.current.global_position)
	return [number, cell.x, cell.y]


## The warp ends: from outside onto a map one digs out of, the way back is
## kept.
func _on_traveller_arrived(_direction: Vector2i, _point: Node2D) -> void:
	var story: WgStoryService = _story.get_ref()
	if _left.is_empty() or story == null or not _can_dig():
		return
	for index in DIG_VALUES.size():
		story.set_value(DIG_VALUES[index], _left[index])


## On: on `bike`; off: off it. The story writes only a change: off, the
## player was on it.
static func _ride_bike(ride: WgRideService, bike: StringName, on: bool) -> void:
	if on:
		ride.ride(bike)
	else:
		ride.get_off()
