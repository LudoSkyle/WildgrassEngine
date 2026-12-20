## Puts a tile on a cell of a layer of the event's map (feature 42), its
## cell counted from the map's origin, as `WgTilesService.set_tile()`;
## `kept`, as `keep_tile()`: the map built again, and the save, keep it. A
## layer the map has not is logged.
class_name WgEventSetTile
extends WgEventCommand

## The cell, from the map's origin.
@export var cell := Vector2i.ZERO
## The layer's node name in the map.
@export var layer := ""
## The tile: its source, atlas coords x and y, and alternative; a source
## below 0 empties the cell.
@export var tile := Vector4i(-1, -1, -1, -1)
## Kept by the map built again and by the save.
@export var kept := true


func run(running: _Run) -> bool:
	var tiles := running.events.tiles
	var walker: WgWalker = (
		running.event if running.event != null else running.events.maps.traveller as WgWalker
	)
	var at: Vector2i = running.events.map_origin_of(walker) + cell if walker != null else cell
	if kept:
		if not tiles.keep_tile(at, layer, tile):
			running.events.log.warn(&"events", "set tile: no layer %s on the map" % layer)
		return true
	var found := tiles.layers_at(at).filter(
		func(each: TileMapLayer) -> bool: return each.name == layer
	)
	if found.is_empty():
		running.events.log.warn(&"events", "set tile: no layer %s on the map" % layer)
		return true
	tiles.set_tile(at, found[0], tile)
	return true
