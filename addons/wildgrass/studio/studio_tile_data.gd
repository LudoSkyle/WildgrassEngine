## Studio's tags as the engine's tile data (feature 10 ter, feature 36):
## what each system tag and terrain tag of `systemtags.tsx` and
## `terrain_tag.tsx` gives its tile, and the data layers the TileSet carries.
extends RefCounted

const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## Variable 9 names the terrain whose particles are read where the ground
## names none, before terrain 0's.
const PARTICLES := {"set_value": "variable_9", "set_format": "terrain_%d"}
## The reference's reflections: under the tiles, seen through the water's
## clear pixels; switch 51 turns them off on the maps entered while it is on.
const REFLECTIONS := {"style": "under_tiles", "off_condition": "switch_51"}
## The reference's swamps: its border (421) and the deep swamp (422), their
## depths; its speeds 2 and 1 in them as paces, half the time held in the
## deep swamp for 4 to 7 turns. On stairs, a speed lower from speed 2 up:
## half the pace, unless at speed 1's.
const SWAMPS: Dictionary[int, int] = {421: 1, 422: 2}
const GROUND_MOVEMENT := {
	"swamp_paces": [1.875, 0.9375],
	"swamp_stuck_chance": 0.5,
	"swamp_stuck_turns": {"x": 4, "y": 7},
	"stairs_factor": 0.5,
	"stairs_slowest": 0.9375,
}
## A system tag is this plus its tile in `systemtags.tsx`.
const TAG_BASE := 384
## System tags by number: their name, given as data `system_tag`.
const TAG_NAMES: Dictionary[int, String] = {
	384: "empty",
	385: "ice",
	386: "wet_sand",
	387: "waterfall",
	388: "headbutt",
	389: "grass",
	390: "tall_grass",
	391: "cave",
	392: "jump_right",
	393: "rapids_left",
	394: "rapids_down",
	395: "rapids_up",
	396: "rapids_right",
	397: "mountain",
	398: "sand",
	399: "pond",
	400: "jump_left",
	401: "stop_slide",
	402: "bridge_up_down",
	403: "puddle",
	404: "bridge_left_right",
	405: "sea",
	406: "under_water",
	407: "snow",
	408: "jump_down",
	409: "cracked_soil",
	410: "hole",
	411: "acro_bike_up_down",
	412: "acro_bike_left_right",
	413: "mach_bike",
	414: "acro_bike",
	415: "slopes_left",
	416: "jump_up",
	417: "stairs_left",
	418: "stairs_down",
	419: "stairs_up",
	420: "stairs_right",
	421: "swamp_border",
	422: "deep_swamp",
	423: "slopes_right",
	424: "height_0",
	425: "height_1",
	426: "height_2",
	427: "height_3",
	428: "height_4",
	429: "height_5",
	430: "height_6",
	431: "road",
	432: "rocket_left",
	433: "rocket_down",
	434: "rocket_up",
	435: "rocket_right",
	436: "rocket_rotating_left",
	437: "rocket_rotating_down",
	438: "rocket_rotating_up",
	439: "rocket_rotating_right",
	445: "whirlpool",
	446: "rock_climb",
}
## The tags an encounter group names, as the Studio layer names them; every
## other tag is regular ground (`WgEncounterTable.GROUND`), as the
## reference's.
const ENCOUNTERS: Dictionary[int, String] = {
	385: "ice",
	388: "headbutt",
	389: "grass",
	390: "tall_grass",
	391: "cave",
	397: "mountain",
	398: "sand",
	399: "pond",
	403: "puddle",
	405: "ocean",
	406: "under_water",
	407: "snow",
}
## The tags a battle's place names (design 41, batch 12), given as data
## `battle_place`, as the reference's locations; every other tag names none,
## the tile below deciding, else regular ground.
const PLACES: Dictionary[int, String] = {
	385: "icy_cave",
	386: "shallow_water",
	387: "water",
	388: "grass",
	389: "grass",
	390: "grass",
	391: "cave",
	393: "water",
	394: "water",
	395: "water",
	396: "water",
	397: "cave",
	398: "desert",
	399: "shallow_water",
	405: "water",
	407: "snow",
	421: "shallow_water",
	422: "shallow_water",
	445: "water",
}
const JUMPS: Dictionary[int, Vector2i] = {
	392: Vector2i.RIGHT, 400: Vector2i.LEFT, 408: Vector2i.DOWN, 416: Vector2i.UP
}
## Water (feature 36): the pond, the sea, under water, the rapids, the
## waterfall and the whirlpool; a swimmer's, a wall to a walker.
const WATER: Array[int] = [399, 405, 406, 393, 394, 395, 396, 387, 445]
## The water whose cell runs its own common event when a swimmer walks into
## it (the `ride` config's `water_events`).
const WATER_EVENTS: Dictionary[int, String] = {387: "waterfall", 445: "whirlpool"}
## The rapids: the way their current pushes a walker.
const CURRENTS: Dictionary[int, Vector2i] = {
	393: Vector2i.LEFT, 394: Vector2i.DOWN, 395: Vector2i.UP, 396: Vector2i.RIGHT
}
## The bikes (feature 36): the taller grass and both swamps no bike enters;
## the Mach Bike's slope, its way down down; the cracked floor, turning
## into the hole once stepped on, and the hole.
const NO_BIKE: Array[int] = [390, 421, 422]
const SLOPES: Dictionary[int, Vector2i] = {413: Vector2i.DOWN}
## The stairs, by their way: the side stairs going up left (417) and right
## (420), the others down (418) and up (419).
const STAIRS: Dictionary[int, Vector2i] = {
	417: Vector2i.LEFT, 418: Vector2i.DOWN, 419: Vector2i.UP, 420: Vector2i.RIGHT
}
## The side slopes, by the way they rise: left (415) and right (423); a
## step off a band's high end goes a row up, onto it from its top a row down.
const SIDE_SLOPES: Dictionary[int, Vector2i] = {415: Vector2i.LEFT, 423: Vector2i.RIGHT}
## The arrows of the reference's Rocket hideout, by their way: a walker
## stepping on one slides that way until something stops it or it stands on
## the stop (401); the four last turn it a quarter left at each cell.
const ARROWS: Dictionary[int, Vector2i] = {
	432: Vector2i.LEFT,
	433: Vector2i.DOWN,
	434: Vector2i.UP,
	435: Vector2i.RIGHT,
	436: Vector2i.LEFT,
	437: Vector2i.DOWN,
	438: Vector2i.UP,
	439: Vector2i.RIGHT,
}
const TURNING_ARROWS: Array[int] = [436, 437, 438, 439]
const SLIDE_STOP := 401
const CRACKS: Dictionary[int, int] = {409: 410}
const HOLE := 410
## A bridge's deck: crossed up and down, or left and right.
const BRIDGES: Array[int] = [402, 404]
## The Acro Bike's rails, by their axis: decks above the ground ridden on a
## bike; and its hop spot.
const RAILS: Dictionary[int, Vector2i] = {411: Vector2i(0, 1), 412: Vector2i(1, 0)}
const HOP := 414
## The ground's particles (feature 22, step 6), as the reference pushes
## them on a step: the particle each tag shows (`step_particle`), one, or
## four by the way the walker faces (down, left, right, up). Pond, waterfall
## and whirlpool are water: only a swimmer shows them, as the reference's
## pond shows only under a surfer.
const STEP_PARTICLES: Dictionary[int, Array] = {
	389: ["grass"],
	390: ["tall_grass"],
	398: ["sand_d", "sand_l", "sand_r", "sand_u"],
	407: ["snow_d", "snow_l", "snow_r", "snow_u"],
	386: ["wetsand"],
	387: ["waterfall"],
	399: ["pond"],
	403: ["puddle"],
	445: ["whirlpool_d", "whirlpool_l", "whirlpool_r", "whirlpool_u"],
}
## The tags whose particle is a print (`step_print`): left only by a walker
## leaving prints, as the reference's sand and snow.
const PRINTS: Array[int] = [398, 407]
## The tags whose particle shows on foot only (`no_bike_particle`), as the
## reference's sand; its snow's shows under a bike too.
const NO_BIKE_PARTICLES: Array[int] = [398]
## Studio's numbered particles, by the names its grass tags show them by.
const NUMBERED: Dictionary[int, String] = {1: "grass", 2: "tall_grass"}
## The tags a jump lands in water on: the reference's `water_dust` there,
## its `dust` elsewhere (the movement config's).
const WATER_LANDINGS: Array[int] = [399, 405, 393, 394, 395, 396]
## The set of particles of a terrain tag's ground (`particles`): Studio's
## particles of that terrain, written there by the particles' import.
const TERRAIN_SET := "terrain_%d"
## The height tags; from height 2 up, a walker on them stands above the
## ground, as at a bridge's end.
const HEIGHT_0 := 424
const HEIGHT_6 := 430
## The ground's particles a tag decides even unset (`decides`).
const GROUND_DATA: Array[String] = [
	"step_particle", "step_print", "no_bike_particle", "landing_particle"
]
## The engine's level of a bridge's deck.
const DECK := 1
## The data layers the TileSet carries, and their type.
const DATA: Dictionary[String, int] = {
	"covers": TYPE_BOOL,
	"decides": TYPE_PACKED_STRING_ARRAY,
	"ice": TYPE_BOOL,
	"jump": TYPE_VECTOR2I,
	"encounter": TYPE_STRING,
	"battle_place": TYPE_STRING,
	"system_tag": TYPE_STRING,
	"terrain_tag": TYPE_INT,
	"bush": TYPE_BOOL,
	"counter": TYPE_BOOL,
	"floor": TYPE_INT,
	"ramp": TYPE_BOOL,
	"height": TYPE_INT,
	"encounter_area": TYPE_INT,
	"water": TYPE_BOOL,
	"water_event": TYPE_STRING,
	"current": TYPE_VECTOR2I,
	"no_bike": TYPE_BOOL,
	"swamp": TYPE_INT,
	"slope": TYPE_VECTOR2I,
	"stairs": TYPE_VECTOR2I,
	"side_slope": TYPE_VECTOR2I,
	"arrow": TYPE_VECTOR2I,
	"arrow_turns": TYPE_BOOL,
	"slide_stop": TYPE_BOOL,
	"cracks_to": TYPE_VECTOR2I,
	"hole": TYPE_BOOL,
	"hop": TYPE_BOOL,
	"rail": TYPE_VECTOR2I,
	"step_particle": TYPE_PACKED_STRING_ARRAY,
	"step_print": TYPE_BOOL,
	"no_bike_particle": TYPE_BOOL,
	"landing_particle": TYPE_STRING,
	"particles": TYPE_STRING,
}


## The system tag on world cell `cell`, its number (`SystemTags.TSea`), as
## the reference's `system_tag`: the tile data `system_tag` read back; 0 for
## none. Every Studio word reading a tag reads it here.
static func system_tag_at(tiles: WgTilesService, cell: Vector2i) -> int:
	var named: Variant = tiles.data(cell, &"system_tag") if tiles != null else null
	var tag: Variant = TAG_NAMES.find_key(str(named)) if named != null else null
	return int(tag) if tag != null else 0


## The terrain tag on world cell `cell`, as the reference's `terrain_tag`:
## the tile data `terrain_tag`; 0 for none.
static func terrain_tag_at(tiles: WgTilesService, cell: Vector2i) -> int:
	var tag: Variant = tiles.data(cell, &"terrain_tag") if tiles != null else null
	return int(tag) if tag != null else 0


## Gives `registry` the reference's particles and reflections configs.
static func add_configs(registry: _ConfigRegistry) -> void:
	registry.add_source(&"particles", func() -> Dictionary: return PARTICLES.duplicate())
	registry.add_source(&"reflections", func() -> Dictionary: return REFLECTIONS.duplicate())
	registry.add_source(&"movement", func() -> Dictionary: return GROUND_MOVEMENT.duplicate(true))


## Gives each tile of `systemtags.tsx`'s source its tag's data; setting it
## again changes nothing.
static func write_tags(source: TileSetAtlasSource) -> void:
	for index: int in [0] + _tiles_in(source):
		var tag := TAG_BASE + index
		var data := _tile(source, index)
		if tag == TAG_BASE:
			data.set_custom_data("covers", true)
		else:
			# The topmost tag shows the particles, as the reference's: a
			# bridge's none over the pond's, its water still below.
			data.set_custom_data("decides", PackedStringArray(GROUND_DATA))
		if TAG_NAMES.has(tag):
			data.set_custom_data("system_tag", TAG_NAMES[tag])
		# Every tag names its terrain: the topmost decides, as the reference's.
		data.set_custom_data("encounter", ENCOUNTERS.get(tag, String(WgEncounterTable.GROUND)))
		if PLACES.has(tag):
			data.set_custom_data("battle_place", PLACES[tag])
		if tag == 385:
			data.set_custom_data("ice", true)
		if JUMPS.has(tag):
			data.set_custom_data("jump", JUMPS[tag])
		if tag in WATER:
			data.set_custom_data("water", true)
		if WATER_EVENTS.has(tag):
			data.set_custom_data("water_event", WATER_EVENTS[tag])
		if CURRENTS.has(tag):
			data.set_custom_data("current", CURRENTS[tag])
		if tag in NO_BIKE:
			data.set_custom_data("no_bike", true)
		if SWAMPS.has(tag):
			data.set_custom_data("swamp", SWAMPS[tag])
		if SLOPES.has(tag):
			data.set_custom_data("slope", SLOPES[tag])
		if STAIRS.has(tag):
			data.set_custom_data("stairs", STAIRS[tag])
		if SIDE_SLOPES.has(tag):
			data.set_custom_data("side_slope", SIDE_SLOPES[tag])
		if ARROWS.has(tag):
			data.set_custom_data("arrow", ARROWS[tag])
		if tag in TURNING_ARROWS:
			data.set_custom_data("arrow_turns", true)
		if tag == SLIDE_STOP:
			data.set_custom_data("slide_stop", true)
		if CRACKS.has(tag):
			data.set_custom_data(
				"cracks_to", _coords(source, CRACKS[tag] - TAG_BASE) - _coords(source, index)
			)
		if tag == HOLE:
			data.set_custom_data("hole", true)
		_write_heights(data, tag)
		data.set_custom_data("step_particle", PackedStringArray(STEP_PARTICLES.get(tag, [])))
		data.set_custom_data("landing_particle", "water_dust" if tag in WATER_LANDINGS else "")
		data.set_custom_data("step_print", tag in PRINTS)
		data.set_custom_data("no_bike_particle", tag in NO_BIKE_PARTICLES)


## Gives each tile of `terrain_tag.tsx`'s source its terrain tag: the area
## of its wild groups (feature 31), the set of its particles.
static func write_terrains(source: TileSetAtlasSource) -> void:
	for index in _tiles_in(source):
		var data := _tile(source, index)
		data.set_custom_data("terrain_tag", index)
		# A wild group's terrain tag is its table's area (feature 31).
		data.set_custom_data("encounter_area", index)
		data.set_custom_data("particles", TERRAIN_SET % index)


## A bridge's deck is a floor above the ground; a height from 2 up is the
## ramp to it: a walker steps onto the deck from there, and off it back
## there, as in Studio. The Acro Bike's rails are decks; its hop spot. A
## height tag gives a walker coming onto it its height (`height`, 1 for
## heights 0 and 1: its level's), as Studio's.
static func _write_heights(data: TileData, tag: int) -> void:
	if tag >= HEIGHT_0 and tag <= HEIGHT_6:
		data.set_custom_data("height", maxi(tag - HEIGHT_0, 1))
	if tag in BRIDGES:
		data.set_custom_data("floor", DECK)
	if RAILS.has(tag):
		data.set_custom_data("floor", DECK)
		data.set_custom_data("rail", RAILS[tag])
	if tag == HOP:
		data.set_custom_data("hop", true)
	if tag >= HEIGHT_0 + 2 and tag <= HEIGHT_6:
		data.set_custom_data("floor", DECK)
		data.set_custom_data("ramp", true)


## Every tile index of `source` but the first (none).
static func _tiles_in(source: TileSetAtlasSource) -> Array[int]:
	var count := source.get_atlas_grid_size().x * source.get_atlas_grid_size().y
	var indices: Array[int] = []
	for index in range(1, count):
		indices.append(index)
	return indices


## The data of tile `index` of `source`, the tile made if missing.
static func _tile(source: TileSetAtlasSource, index: int) -> TileData:
	var coords := _coords(source, index)
	if not source.has_tile(coords):
		source.create_tile(coords)
	return source.get_tile_data(coords, 0)


## The atlas coordinates of tile `index` of `source`, row by row.
static func _coords(source: TileSetAtlasSource, index: int) -> Vector2i:
	var columns := source.get_atlas_grid_size().x
	return Vector2i(index % columns, index / columns)
