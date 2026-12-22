## The `map` config: tile size, default fade, the physics layers of each
## level, and the map each number names.
class_name WgMapConfig
extends WgConfig

## Size of a tile, in game pixels.
@export var tile_size := 16
## Length of the fade transition, in seconds.
@export var fade_seconds := 0.25
## The map each number names, for a transfer by variables (an event's).
@export var numbers: Dictionary[int, StringName] = {}
## How many maps stay read once left (their scenes kept in memory): a warp
## back to one, or to a map linked to it, reads no file. 0 keeps none.
@export var kept_maps := 12
## Physics layer number (1 to 32) whose polygons make a cell solid, per level:
## by default the ground and a bridge's deck.
@export var solid_layers: Array[int] = [1, 2]
## Physics layer number (1 to 32) whose polygons are edges, per level.
@export var edge_layers: Array[int] = [4, 5]
## Story flags the maps set as the player arrives (feature 36): on while the
## map shown is outside and one may warp out of it (flying), and while it is
## inside and one may (digging, an Escape Rope). Empty: none.
@export var fly_flag := ""
@export var dig_flag := ""
## A story flag: while it is on as the player arrives on a map or crosses
## into one, that map shows none of the maps it links to, and the camera
## stays within it. Empty: links always shown.
@export var links_off_flag := ""
## How many cells two linked maps share along their side, drawn by both: 0,
## side by side; Studio's old map links setting, 3. With some shared, the
## traveller crosses two cells from a north or west edge, one from a south
## or east edge.
@export var link_overlap := 0
## Three story values (the map's number, x, y): a warp from a map
## `fly_flag` holds on onto one `dig_flag` holds on keeps where the player
## stood, counted from the map's origin, the way an Escape Rope takes back.
## Empty: kept nowhere.
@export var way_back_values: Array[String] = []
## How Fly goes to the zone chosen on the world map (feature 42): a common
## event run once its three story values (`fly_values`: the map's number, x,
## y) hold the zone's fly point, as the reference's 15 and variables 26 to
## 28; 0: the engine's own, the field move bar then a warp facing down.
@export var fly_event := 0
@export var fly_values: Array[String] = []
## The transfers' own transitions (an event's, MAP-068): while story value
## `transition_value` is above 0, the next transfer goes through the
## transition its number names in `transitions`, and sets it back to 0.
## Empty: none.
@export var transition_value := ""
@export var transitions: Dictionary[int, StringName] = {}
## While story flag `zoom_flag` is on, a transfer with no transition onto a
## map one may not warp out of (`WgMap.warp_out` off) goes through `zoom`
## (MAP-069). Empty: never.
@export var zoom_flag := ""


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if tile_size < 1:
		problems.append("tile_size must be at least 1, got %d; using 16" % tile_size)
		tile_size = 16
	if fade_seconds < 0.0:
		problems.append("fade_seconds cannot be negative, got %s; using 0" % fade_seconds)
		fade_seconds = 0.0
	if kept_maps < 0:
		problems.append("kept_maps cannot be negative, got %d; using 0" % kept_maps)
		kept_maps = 0
	if link_overlap < 0:
		problems.append("link_overlap cannot be negative, got %d; using 0" % link_overlap)
		link_overlap = 0
	if not _valid_layers():
		problems.append(
			(
				(
					"solid_layers and edge_layers need one layer from 1 to 32 "
					+ "per level, as many of each, got %s and %s; using [1, 2] and "
					+ "[4, 5]"
				)
				% [solid_layers, edge_layers]
			)
		)
		solid_layers = [1, 2]
		edge_layers = [4, 5]
	if not way_back_values.is_empty() and way_back_values.size() != 3:
		problems.append(
			"way_back_values needs three story values, got %s; kept nowhere" % [way_back_values]
		)
		way_back_values = []
	return problems


func _valid_layers() -> bool:
	if solid_layers.is_empty() or solid_layers.size() != edge_layers.size():
		return false
	for layer: int in solid_layers + edge_layers:
		if layer < 1 or layer > 32:
			return false
	return true
