## A world map (`Wildgrass.zones.world_map`): a picture of a region cut
## into cells of 8 × 8 pixels, each cell a zone or none.
class_name WgWorldMap
extends Resource

@export var id: StringName = &""
## A label: the region's name.
@export var name := ""
## The picture's path.
@export var image_path := ""
## How many cells a row has.
@export var width := 0
## The zone of each cell, row by row; &"" for none.
@export var grid: Array[StringName] = []


## How many rows of cells it has.
func height() -> int:
	return ceili(float(grid.size()) / width) if width > 0 else 0


## The zone of `cell`; &"" for none or outside the map.
func zone_at(cell: Vector2i) -> StringName:
	if cell.x < 0 or cell.y < 0 or cell.x >= width:
		return &""
	var index := cell.y * width + cell.x
	return grid[index] if index < grid.size() else &""


## The cells of `zone`, row by row.
func cells_of(zone: StringName) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if zone.is_empty() or width <= 0:
		return found
	for index in grid.size():
		if grid[index] == zone:
			found.append(Vector2i(index % width, index / width))
	return found
