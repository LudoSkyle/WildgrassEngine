## A TileSet built in memory for tests, with one tile of each kind.
##
## Physics layers: 0 = level 0 solid (layer 1), 1 = level 0 edges (layer 4),
## 2 = level 1 solid (layer 2), 3 = level 1 edges (layer 5).
## Data layers: sand, water, covers, ramp, ice, counter, grass, no_bike,
## hole, hop, step_print, no_bike_particle (bool), floor, swamp, height (int),
## jump, current, slope, stairs, side_slope, cracks_to, rail, arrow (Vector2i), arrow_turns,
## slide_stop (bool), message (String),
## encounter (String), encounter_area (int), water_event, landing_particle,
## particles, system_tag (String), terrain_tag (int), step_particle,
## decides (PackedStringArray).
extends RefCounted

const GROUND := Vector2i(0, 0)
const WALL := Vector2i(1, 0)
const SAND := Vector2i(2, 0)
const WATER := Vector2i(3, 0)
const JETTY := Vector2i(4, 0)
const TOP_EDGE := Vector2i(5, 0)
const HALF := Vector2i(6, 0)
const FLOWER := Vector2i(7, 0)
const DECK := Vector2i(8, 0)
const RAMP := Vector2i(9, 0)
## A ramp with railings on its left and right sides.
const RAILED_RAMP := Vector2i(3, 1)
const ICE := Vector2i(4, 1)
## A solid ledge jumped downward.
const LEDGE := Vector2i(5, 1)
## A ledge jumped downward as Studio's: open, closed on its lower side only.
const OPEN_LEDGE := Vector2i(8, 2)
## A solid counter, talked across.
const COUNTER := Vector2i(6, 1)
## A solid bookshelf that says something.
const SHELF := Vector2i(7, 1)
## Tall grass, walked through, where wild Pokémon live.
const GRASS := Vector2i(8, 1)
## Grass of the map's second area.
const NORTH_GRASS := Vector2i(9, 1)
## A pond's water, walked on (surfing), where rods fish.
const POND := Vector2i(9, 2)
## The sea, as Studio names it.
const SEA := Vector2i(4, 2)
## A tuft of tall grass standing, then its two rustling states; their front
## strips are the same coordinates of source 1.
const TUFT := Vector2i(5, 2)
const TUFT_PARTING := Vector2i(6, 2)
const TUFT_PARTED := Vector2i(7, 2)
## Water a swimmer crosses: walked on only by one (feature 36).
const LAKE := Vector2i(3, 3)
## A waterfall in the lake: a swimmer walking into it runs its event.
const FALLS := Vector2i(4, 3)
## Rapids in the lake, their current pushing left, or down (feature 36).
const RAPIDS_LEFT := Vector2i(5, 3)
const RAPIDS_DOWN := Vector2i(6, 3)
## Mud no bike enters (feature 36).
const MUD := Vector2i(3, 2)
## A cracked floor, turning into the hole next to it once stepped on, and
## the hole.
const CRACKED := Vector2i(7, 3)
const HOLE := Vector2i(8, 3)
## A slope, its way down down.
const SLOPE := Vector2i(9, 3)
## An Acro Bike hop spot (`hop`), solid as the reference's: hopped onto.
const HOP := Vector2i(0, 4)
## A rail up and down, and one left and right: a deck above solid ground,
## ridden on a bike (feature 36).
const RAIL_UD := Vector2i(1, 4)
const RAIL_LR := Vector2i(2, 4)
## A puddle splashing (`step_particle`).
const PUDDLE := Vector2i(3, 4)
## Snow keeping prints, one by way (`step_particle`, `step_print`).
const SNOW := Vector2i(4, 4)
## A marsh's puddle: its particles are the set `mud`'s first.
const MIRE := Vector2i(5, 4)
## Water rippling under a swimmer, its landings splashing.
const WAVES := Vector2i(6, 4)
## A deck deciding its particles: none, over what lies below.
const PLANKS := Vector2i(7, 4)
## A swamp's border, then the deep swamp (tile data `swamp` 1 and 2).
const BOG := Vector2i(8, 4)
const DEEP_BOG := Vector2i(9, 4)
## A rocky wall to climb: Studio's system tag `rock_climb`.
const ROCK_WALL := Vector2i(0, 5)
## Studio's open sea and water under which one dives (tile data `water`,
## `system_tag` `sea` and `under_water`); a terrain tag 6 tile, its data only.
const OPEN_SEA := Vector2i(1, 5)
const UNDER_WATER := Vector2i(2, 5)
const TERRAIN_6 := Vector2i(3, 5)
## Side stairs going up left, and going up right, and stairs going up
## (tile data `stairs`).
const STAIRS_LEFT := Vector2i(4, 5)
const STAIRS_RIGHT := Vector2i(5, 5)
const STAIRS_UP := Vector2i(6, 5)
## A tree to shake with Headbutt: `system_tag` `headbutt`.
const HEADBUTT_TREE := Vector2i(7, 5)
## An arrow sending a walker down, one sending it right and turning it
## (`arrow`, `arrow_turns`), and the stop that ends a slide (`slide_stop`).
const ARROW_DOWN := Vector2i(8, 5)
const TURNING_ARROW_RIGHT := Vector2i(9, 5)
const SLIDE_STOP := Vector2i(0, 6)
## Side slopes rising right, and rising left (tile data `side_slope`).
const SIDE_SLOPE_RIGHT := Vector2i(1, 6)
const SIDE_SLOPE_LEFT := Vector2i(2, 6)
## A ramp to a deck that raises a walker coming onto it to 6 (`height`), and
## a ground that brings it back to its level's (`height` 1), as Studio's
## height tags.
const HIGH_RAMP := Vector2i(3, 6)
const LEVEL_GROUND := Vector2i(4, 6)
## 3×3, centred on its cell; blocks its two lower rows.
const TREE := Vector2i(0, 1)

const FULL := [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]


## A TileSet of `size`-pixel tiles (16 by default).
static func tile_set(size := 16) -> TileSet:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(size, size)
	for bit: int in [1, 4, 2, 5]:
		tiles.add_physics_layer()
		tiles.set_physics_layer_collision_layer(
			tiles.get_physics_layers_count() - 1, 1 << (bit - 1)
		)
	for data: Array in [
		["sand", TYPE_BOOL],
		["water", TYPE_BOOL],
		["covers", TYPE_BOOL],
		["ramp", TYPE_BOOL],
		["floor", TYPE_INT],
		["height", TYPE_INT],
		["ice", TYPE_BOOL],
		["jump", TYPE_VECTOR2I],
		["counter", TYPE_BOOL],
		["message", TYPE_STRING],
		["grass", TYPE_BOOL],
		["encounter", TYPE_STRING],
		["battle_place", TYPE_STRING],
		["encounter_area", TYPE_INT],
		["reflects", TYPE_BOOL],
		["water_event", TYPE_STRING],
		["current", TYPE_VECTOR2I],
		["no_bike", TYPE_BOOL],
		["slope", TYPE_VECTOR2I],
		["stairs", TYPE_VECTOR2I],
		["side_slope", TYPE_VECTOR2I],
		["arrow", TYPE_VECTOR2I],
		["arrow_turns", TYPE_BOOL],
		["slide_stop", TYPE_BOOL],
		["cracks_to", TYPE_VECTOR2I],
		["hole", TYPE_BOOL],
		["hop", TYPE_BOOL],
		["rail", TYPE_VECTOR2I],
		["step_particle", TYPE_PACKED_STRING_ARRAY],
		["step_print", TYPE_BOOL],
		["no_bike_particle", TYPE_BOOL],
		["landing_particle", TYPE_STRING],
		["particles", TYPE_STRING],
		["decides", TYPE_PACKED_STRING_ARRAY],
		["swamp", TYPE_INT],
		["system_tag", TYPE_STRING],
		["terrain_tag", TYPE_INT]
	]:
		tiles.add_custom_data_layer()
		tiles.set_custom_data_layer_name(tiles.get_custom_data_layers_count() - 1, data[0])
		tiles.set_custom_data_layer_type(tiles.get_custom_data_layers_count() - 1, data[1])
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(
		Image.create(size * 10, size * 7, false, Image.FORMAT_RGBA8)
	)
	source.texture_region_size = Vector2i(size, size)
	for coords: Vector2i in [
		GROUND,
		WALL,
		SAND,
		WATER,
		JETTY,
		TOP_EDGE,
		HALF,
		FLOWER,
		DECK,
		RAMP,
		RAILED_RAMP,
		ICE,
		LEDGE,
		OPEN_LEDGE,
		COUNTER,
		SHELF,
		GRASS,
		NORTH_GRASS,
		POND,
		SEA,
		TUFT,
		TUFT_PARTING,
		TUFT_PARTED,
		LAKE,
		FALLS,
		RAPIDS_LEFT,
		RAPIDS_DOWN,
		MUD,
		CRACKED,
		HOLE,
		SLOPE,
		HOP,
		RAIL_UD,
		RAIL_LR,
		PUDDLE,
		SNOW,
		MIRE,
		WAVES,
		PLANKS,
		BOG,
		DEEP_BOG,
		ROCK_WALL,
		OPEN_SEA,
		UNDER_WATER,
		TERRAIN_6,
		STAIRS_LEFT,
		STAIRS_RIGHT,
		STAIRS_UP,
		ARROW_DOWN,
		TURNING_ARROW_RIGHT,
		SLIDE_STOP,
		SIDE_SLOPE_RIGHT,
		SIDE_SLOPE_LEFT,
		HIGH_RAMP,
		LEVEL_GROUND,
		HEADBUTT_TREE
	]:
		source.create_tile(coords)
	source.create_tile(TREE, Vector2i(3, 3))
	tiles.add_source(source, 0)
	var fronts := TileSetAtlasSource.new()
	# A picture of its own: a strip read from the tufts' source shows.
	fronts.texture = ImageTexture.create_from_image(source.texture.get_image())
	fronts.texture_region_size = Vector2i(size, size)
	for coords: Vector2i in [TUFT, TUFT_PARTING, TUFT_PARTED]:
		fronts.create_tile(coords)
	tiles.add_source(fronts, 1)
	var k := size / 16.0
	_polygon(source, WALL, 0, FULL, k)
	_polygon(source, WATER, 0, FULL, k)
	_polygon(source, LEDGE, 0, FULL, k)
	_polygon(source, HOP, 0, FULL, k)
	_polygon(source, RAIL_UD, 0, FULL, k)
	_polygon(source, RAIL_LR, 0, FULL, k)
	_polygon(source, COUNTER, 0, FULL, k)
	_polygon(source, SHELF, 0, FULL, k)
	_polygon(
		source, OPEN_LEDGE, 1, [Vector2(-8, 5), Vector2(8, 5), Vector2(8, 8), Vector2(-8, 8)], k
	)
	_polygon(
		source, TOP_EDGE, 1, [Vector2(-8, -8), Vector2(8, -8), Vector2(8, -5), Vector2(-8, -5)], k
	)
	_polygon(source, HALF, 0, [Vector2(-8, -8), Vector2(0, -8), Vector2(0, 4), Vector2(-8, 4)], k)
	_polygon(
		source, TREE, 0, [Vector2(-24, -8), Vector2(24, -8), Vector2(24, 24), Vector2(-24, 24)], k
	)
	_polygon(source, DECK, 3, [Vector2(-8, -8), Vector2(-6, -8), Vector2(-6, 8), Vector2(-8, 8)], k)
	_polygon(source, DECK, 3, [Vector2(6, -8), Vector2(8, -8), Vector2(8, 8), Vector2(6, 8)], k)
	_polygon(
		source,
		RAILED_RAMP,
		3,
		[Vector2(-8, -8), Vector2(-6, -8), Vector2(-6, 8), Vector2(-8, 8)],
		k
	)
	_polygon(
		source, RAILED_RAMP, 3, [Vector2(6, -8), Vector2(8, -8), Vector2(8, 8), Vector2(6, 8)], k
	)
	_data(source, SAND, "sand", true)
	var feet := PackedStringArray()
	for way: String in ["down", "left", "right", "up"]:
		feet.append_array(["footprint_%s_0" % way, "footprint_%s_1" % way])
	_data(source, SAND, "step_particle", feet)
	_data(source, SAND, "step_print", true)
	_data(source, SAND, "no_bike_particle", true)
	_data(source, WATER, "water", true)
	_data(source, WATER, "reflects", true)
	_data(source, JETTY, "covers", true)
	_data(source, JETTY, "floor", 1)
	_data(source, DECK, "floor", 1)
	_data(source, RAMP, "floor", 1)
	_data(source, RAMP, "ramp", true)
	_data(source, RAILED_RAMP, "floor", 1)
	_data(source, RAILED_RAMP, "ramp", true)
	_data(source, HIGH_RAMP, "floor", 1)
	_data(source, HIGH_RAMP, "ramp", true)
	_data(source, HIGH_RAMP, "height", 6)
	_data(source, LEVEL_GROUND, "height", 1)
	_data(source, ICE, "ice", true)
	_data(source, LEDGE, "jump", Vector2i.DOWN)
	_data(source, OPEN_LEDGE, "jump", Vector2i.DOWN)
	_data(source, COUNTER, "counter", true)
	_data(source, SHELF, "message", "Full of books.")
	_data(source, GRASS, "grass", true)
	_data(source, GRASS, "encounter", "grass")
	_data(source, NORTH_GRASS, "encounter", "grass")
	_data(source, NORTH_GRASS, "encounter_area", 1)
	_data(source, POND, "encounter", "pond")
	_data(source, GRASS, "battle_place", "grass")
	_data(source, POND, "battle_place", "shallow_water")
	_data(source, SEA, "encounter", "ocean")
	_data(source, LAKE, "water", true)
	_data(source, LAKE, "encounter", "pond")
	_data(source, FALLS, "water", true)
	_data(source, FALLS, "water_event", "waterfall")
	for rapids: Array in [[RAPIDS_LEFT, Vector2i.LEFT], [RAPIDS_DOWN, Vector2i.DOWN]]:
		_data(source, rapids[0], "water", true)
		_data(source, rapids[0], "current", rapids[1])
	_data(source, MUD, "no_bike", true)
	_data(source, BOG, "swamp", 1)
	_data(source, DEEP_BOG, "swamp", 2)
	_data(source, ROCK_WALL, "system_tag", "rock_climb")
	_data(source, HEADBUTT_TREE, "system_tag", "headbutt")
	for sea: Vector2i in [OPEN_SEA, UNDER_WATER]:
		_data(source, sea, "water", true)
	_data(source, OPEN_SEA, "system_tag", "sea")
	_data(source, UNDER_WATER, "system_tag", "under_water")
	_data(source, TERRAIN_6, "terrain_tag", 6)
	_data(source, STAIRS_LEFT, "stairs", Vector2i.LEFT)
	_data(source, STAIRS_RIGHT, "stairs", Vector2i.RIGHT)
	_data(source, STAIRS_UP, "stairs", Vector2i.UP)
	_data(source, ARROW_DOWN, "arrow", Vector2i.DOWN)
	_data(source, TURNING_ARROW_RIGHT, "arrow", Vector2i.RIGHT)
	_data(source, TURNING_ARROW_RIGHT, "arrow_turns", true)
	_data(source, SLIDE_STOP, "slide_stop", true)
	_data(source, SIDE_SLOPE_RIGHT, "side_slope", Vector2i.RIGHT)
	_data(source, SIDE_SLOPE_LEFT, "side_slope", Vector2i.LEFT)
	_data(source, CRACKED, "cracks_to", HOLE - CRACKED)
	_data(source, HOLE, "hole", true)
	_data(source, HOP, "hop", true)
	_data(source, RAIL_UD, "floor", 1)
	_data(source, RAIL_UD, "rail", Vector2i(0, 1))
	_data(source, RAIL_LR, "floor", 1)
	_data(source, RAIL_LR, "rail", Vector2i(1, 0))
	_data(source, SLOPE, "slope", Vector2i.DOWN)
	_data(source, PUDDLE, "step_particle", PackedStringArray(["puddle"]))
	_data(
		source,
		SNOW,
		"step_particle",
		PackedStringArray(["snow_down", "snow_left", "snow_right", "snow_up"])
	)
	_data(source, SNOW, "step_print", true)
	_data(source, MIRE, "step_particle", PackedStringArray(["puddle"]))
	_data(source, MIRE, "particles", "mud")
	_data(source, WAVES, "water", true)
	_data(source, WAVES, "step_particle", PackedStringArray(["ripple"]))
	_data(source, WAVES, "landing_particle", "water_dust")
	_data(source, PLANKS, "decides", PackedStringArray(["step_particle", "landing_particle"]))
	for tuft: Vector2i in [TUFT, TUFT_PARTING, TUFT_PARTED]:
		_data(source, tuft, "step_particle", PackedStringArray(["tall_grass"]))
	return tiles


## A tile layer of `tiles` in `parent`, with `cells` (cell → atlas coords, or
## [atlas coords, alternative]).
static func layer(parent: Node, tiles: TileSet, cells: Dictionary, z := 0) -> TileMapLayer:
	var node := TileMapLayer.new()
	node.tile_set = tiles
	node.z_index = z
	for cell: Vector2i in cells:
		var spec: Variant = cells[cell]
		if spec is Array:
			node.set_cell(cell, 0, spec[0], spec[1])
		else:
			node.set_cell(cell, 0, spec)
	parent.add_child(node)
	return node


static func _polygon(
	source: TileSetAtlasSource, coords: Vector2i, physics: int, points: Array, scale: float
) -> void:
	var tile := source.get_tile_data(coords, 0)
	var scaled := PackedVector2Array()
	for point: Vector2 in points:
		scaled.append(point * scale)
	tile.add_collision_polygon(physics)
	tile.set_collision_polygon_points(
		physics, tile.get_collision_polygons_count(physics) - 1, scaled
	)


static func _data(
	source: TileSetAtlasSource, coords: Vector2i, data_name: String, value: Variant
) -> void:
	source.get_tile_data(coords, 0).set_custom_data(data_name, value)
