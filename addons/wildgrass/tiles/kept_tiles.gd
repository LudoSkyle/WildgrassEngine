## The tile changes kept (feature 42), `WgTilesService.kept`: by map id,
## each change by its layer's node name and the layer's own cell, shown on
## that layer each time the map is built; the `tiles` part of the save.
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")

var _log: _Log
## Map id -> "layer name:x,y" -> [source, atlas x, atlas y, alternative].
var _changes: Dictionary[StringName, Dictionary] = {}


## The layer named `layer_name` of `map`, or null.
static func layer_named(map: Node, layer_name: String) -> TileMapLayer:
	return map.find_child(layer_name, true, false) as TileMapLayer if map != null else null


func _init(logger: _Log) -> void:
	_log = logger


## Keeps `tile` on cell `at` of the layer `layer_name` of map `map_id`.
func add(map_id: StringName, layer_name: String, at: Vector2i, tile: Vector4i) -> void:
	var changes: Dictionary = _changes.get_or_add(map_id, {})
	changes["%s:%d,%d" % [layer_name, at.x, at.y]] = [tile.x, tile.y, tile.z, tile.w]


## The changes, by map id, as the save keeps them.
func all() -> Dictionary:
	return _changes.duplicate(true)


## Shows the changes kept for `map` on its layers; one whose layer is gone
## is logged and dropped.
func put_on(map: Node, map_id: StringName) -> void:
	var changes: Dictionary = _changes.get(map_id, {})
	for key: String in changes.keys():
		var layer_name := key.get_slice(":", 0)
		var at := key.get_slice(":", 1).split(",")
		var layer := layer_named(map, layer_name)
		var tile: Array = changes[key]
		if layer == null or at.size() != 2:
			_log.warn(
				&"tiles", "%s has no layer %s: its tile change dropped" % [map_id, layer_name]
			)
			changes.erase(key)
			continue
		layer.set_cell(
			Vector2i(int(at[0]), int(at[1])),
			int(tile[0]),
			Vector2i(int(tile[1]), int(tile[2])),
			int(tile[3])
		)


## The `tiles` part of a saved game, keyed by texts.
func state() -> Dictionary:
	var kept := {}
	for map_id: StringName in _changes:
		kept[str(map_id)] = _changes[map_id].duplicate(true)
	return {"kept": kept}


## Puts the changes saved back, before the maps are built; a change not of
## four numbers is left.
func restore(saved: Dictionary) -> void:
	reset()
	var listed: Variant = saved.get("kept", {})
	for map_id: Variant in listed as Dictionary if listed is Dictionary else {}:
		var changes: Variant = listed[map_id]
		var kept := {}
		for key: Variant in changes as Dictionary if changes is Dictionary else {}:
			var tile: Variant = changes[key]
			if tile is Array and (tile as Array).size() == 4:
				kept[str(key)] = (tile as Array).map(func(part: Variant) -> int: return int(part))
		_changes[StringName(str(map_id))] = kept


## A new game: none kept.
func reset() -> void:
	_changes.clear()
