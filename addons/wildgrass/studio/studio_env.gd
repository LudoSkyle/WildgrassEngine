## The world map's words of Studio's scripts (`$env`, feature 38): the
## player's place on it, put elsewhere until the next warp, and a script's
## markers. A world map is named by its number in Studio (`studio_number`).
extends RefCounted

const _StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")

var _zones: WgZonesService


func _init(zones: WgZonesService) -> void:
	_zones = zones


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
