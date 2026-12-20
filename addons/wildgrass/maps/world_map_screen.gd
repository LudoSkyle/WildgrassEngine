## The world map (feature 38), in Godot's theme: the player's world map
## and its cells, the cursor naming the zone under it. Mode `habitat`
## (from a Pokédex entry, argument `species`, with the `form` and
## `female` shown) shows the world map the
## species lives on best and its cells; "Unknown Zone" with none there.
## Mode `fly` (Fly, feature 42) shows the cells of the zones visited
## with a fly point; confirm on one closes with that zone as `flown_to`,
## elsewhere nothing. Mode `view` (the town map) marks every roaming Pokémon spotted and shows
## each one's zone, its icon on one of the zone's cells drawn at random, and
## a script's markers; on the player's world map, or on argument
## `world_map` when there is one by that id.
##
## The directions move the cursor a cell, within the map; `zoom_action`
## halves the map, `next_map_action` goes to the next world map visited.
## Cancel closes; in `view`, none of these makes a sound, nor confirm, as
## the reference. The pointer (feature 44) over a cell of the map puts the
## cursor there, the map staying where it is; a click there is confirm on
## it; the right button is cancel, the wheel nothing. A game's scene
## extends it (`_draw_map()` and the others) and points
## `wildgrass/screens/world_map` to it.
class_name WgWorldMapScreen
extends WgScreen

const HABITAT := &"habitat"
const VIEW := &"view"
const FLY := &"fly"
## The player's cell when the world map shown is not the player's.
const NO_CELL := Vector2i(-1, -1)

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## A cell's side, in pixels of the map's picture.
@export var cell_size := 8
## The input action of the zoom, and of the next world map visited; empty:
## the key does nothing.
@export var zoom_action := "ui_focus_next"
@export var next_map_action := "ui_focus_prev"
## The map's scale zoomed out.
@export var zoomed_out := 0.5
## The colour of the cells shown: the species' or the roamers'.
@export var cells_color := Color(1, 0, 0, 0.6)
## The colour of the cells Fly may go to.
@export var fly_color := Color(1, 0, 1, 0.6)
## The folder of a script's markers' pictures (`<icon>.png`), in the game's
## pictures.
@export var markers_folder := "interface/worldmap/icons/"

@export_group("Nodes")
## A `Control` clipping what it holds: the layers, moved together.
@export var area: NodePath = ^"Area"
@export var layers: NodePath = ^"Area/Layers"
## A `TextureRect`: the map's picture.
@export var picture: NodePath = ^"Area/Layers/Map"
## `Control`s the cells and the markers are put in.
@export var cells_layer: NodePath = ^"Area/Layers/Cells"
@export var markers_layer: NodePath = ^"Area/Layers/Markers"
@export var cursor_node: NodePath = ^"Area/Layers/Cursor"
@export var player_node: NodePath = ^"Area/Layers/Player"
## `Label`s: the zone under the cursor, the region, "Unknown Zone", the keys.
@export var place_label: NodePath = ^"Place"
@export var region_label: NodePath = ^"Region"
@export var unknown_label: NodePath = ^"Unknown"
@export var keys_label: NodePath = ^"Keys"

@export_group("Texts")
## Under the cursor, a cell of no zone.
@export var no_place_text := "..."
@export var unknown_text := "wg.world_map.unknown_zone"
@export var next_map_text := "wg.world_map.next_map"
@export var zoom_text := "wg.world_map.zoom"

## `habitat` or `view`.
var mode: StringName = VIEW
## The species shown, in `habitat`.
var species: StringName = &""
## The species' form and whether female, in `habitat`: its icon's.
var form := 0
var female := false
## The world map shown; null if there is none.
var world_map: WgWorldMap
## The cell under the cursor.
var cursor := Vector2i.ZERO
## The player's cell; `NO_CELL` on another world map.
var player_cell := NO_CELL
var zoomed := false
## The cells shown: where the species lives, or where the roamers stand.
var cells: Array[Vector2i] = []
## Each roamer on the world map shown and its icon's cell: `{roamer, cell}`.
var roamers: Array[Dictionary] = []
## Draws the roamers' cells: seeded by a test.
var rng := RandomNumberGenerator.new()
var zones: WgZonesService
## In `fly`, the zone chosen to fly to; null if none.
var flown_to: WgZone = null


func _on_open(args: Dictionary) -> void:
	zones = services.zones
	mode = StringName(str(args.get("mode", VIEW)))
	species = StringName(str(args.get("species", "")))
	form = int(args.get("form", 0))
	female = bool(args.get("female", false))
	if (
		zones == null
		or services.dialogue == null
		or services.texts == null
		or mode not in [HABITAT, VIEW, FLY]
		or mode == HABITAT and species.is_empty()
	):
		push_error("world map screen: no zones, dialogue or texts, or a wrong mode or species")
		close()
		return
	var id: StringName = &""
	if mode == HABITAT:
		id = zones.best_world_map(species)
	else:
		if services.encounters != null and mode == VIEW:
			services.encounters.roaming.spot()
		var shown := zones.player_world_map()
		id = shown.id if shown != null else &""
		var asked := StringName(str(args.get("world_map", "")))
		if not asked.is_empty() and zones.world_map(asked) != null:
			id = asked
	show_map(id)
	_wire_pointer()


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	if dialogue.is_action(event, "cancel"):
		_quiet_in_view()
		close()
	elif dialogue.is_action(event, "confirm"):
		_quiet_in_view()
		if mode == FLY:
			fly_here()
	elif _pressed(event, zoom_action):
		take_quietly()
		toggle_zoom()
	elif _pressed(event, next_map_action):
		take_quietly()
		next_map()
	else:
		var step := _step(event)
		if step == Vector2i.ZERO:
			return false
		take_quietly()
		move(step)
	return true


func _takes_pointer_keys() -> bool:
	return true


func _pointer_key(key: String) -> String:
	return key if key == "cancel" else ""


## The pointer over `cell` of the map: the cursor there, the map not moved.
func point_at(cell: Vector2i) -> void:
	if cell == NO_CELL or cell == cursor:
		return
	cursor = cell
	_show_pointed()


## A click on `cell` of the map: the cursor there, then confirm's key.
func click_on(cell: Vector2i) -> void:
	if cell == NO_CELL:
		return
	point_at(cell)
	_Pointer.press(self, "confirm")


## The map's cell at `at` in the area; `NO_CELL` off the map.
func cell_at(at: Vector2) -> Vector2i:
	var moved := get_node_or_null(layers) as Control
	if world_map == null or moved == null:
		return NO_CELL
	return on_map(Vector2i(((at - moved.position) / moved.scale / cell_size).floor()))


## `cell` if on the map (`cursor_limit()`), else `NO_CELL`.
func on_map(cell: Vector2i) -> Vector2i:
	var limit := cursor_limit()
	var inside := cell.x >= 0 and cell.y >= 0 and cell.x < limit.x and cell.y < limit.y
	return cell if inside else NO_CELL


## Shows world map `id`: the player's cell on it, the cursor there (else
## at (0, 0)), the cells of the mode.
func show_map(id: StringName) -> void:
	world_map = zones.world_map(id) if not id.is_empty() else null
	player_cell = zones.player_cell(id) if world_map != null else NO_CELL
	cursor = player_cell if player_cell != NO_CELL else Vector2i.ZERO
	cells.clear()
	roamers.clear()
	if world_map != null and mode == HABITAT:
		cells = zones.habitat(species, id)
	elif world_map != null and mode == FLY:
		cells = zones.fly_cells(id)
	elif world_map != null and services.encounters != null:
		for roamer in services.encounters.roaming.all():
			var found := zones.roamer_cells(roamer, id)
			if found.is_empty():
				continue
			for cell in found:
				if cell not in cells:
					cells.append(cell)
			roamers.append({"roamer": roamer, "cell": found[rng.randi_range(0, found.size() - 1)]})
	_draw_map()
	_draw_cursor()


## In `fly`: a zone Fly may go to under the cursor is `flown_to`, and the
## screen closes; elsewhere, nothing.
func fly_here() -> void:
	var zone_id := world_map.zone_at(cursor) if world_map != null else &""
	if not zones.can_fly_to(zone_id):
		return
	flown_to = zones.find(zone_id)
	close()


## Moves the cursor by `step`, within `cursor_limit()`.
func move(step: Vector2i) -> void:
	var limit := cursor_limit()
	cursor = Vector2i(
		clampi(cursor.x + step.x, 0, maxi(limit.x - 1, 0)),
		clampi(cursor.y + step.y, 0, maxi(limit.y - 1, 0))
	)
	_draw_cursor()


## Zooms out, or back in.
func toggle_zoom() -> void:
	zoomed = not zoomed
	_draw_cursor()


## To the next world map visited, in the world maps' order, round; none:
## nothing.
func next_map() -> void:
	if world_map == null:
		return
	var ids := zones.world_map_ids()
	var at := ids.find(world_map.id)
	for _tried in ids.size():
		at = (at + 1) % ids.size()
		if ids[at] == world_map.id:
			return
		if zones.is_world_map_visited(ids[at]):
			show_map(ids[at])
			return


## How many cells the cursor goes over, across and down: the world map's.
func cursor_limit() -> Vector2i:
	return Vector2i(world_map.width, world_map.height()) if world_map != null else Vector2i.ONE


## The zone's name under the cursor, `no_place_text` on none.
func place_name() -> String:
	var zone_id := world_map.zone_at(cursor) if world_map != null else &""
	var zone := zones.find(zone_id) if not zone_id.is_empty() else null
	return services.texts.label(zone.name) if zone != null else no_place_text


## Draws the world map shown: its picture, region, cells, markers, keys,
## "Unknown Zone" in `habitat` with no cell.
func _draw_map() -> void:
	var texts := services.texts
	var shown := get_node_or_null(picture) as TextureRect
	if shown != null:
		var path := world_map.image_path if world_map != null else ""
		shown.texture = _picture(path)
		shown.size = Vector2(cursor_limit() * cell_size)
	_write(region_label, texts.label(world_map.name) if world_map != null else "")
	_write(keys_label, "%s   %s" % [texts.label(next_map_text), texts.label(zoom_text)])
	var unknown := get_node_or_null(unknown_label) as Label
	if unknown != null:
		unknown.text = texts.label(unknown_text)
		unknown.visible = mode == HABITAT and cells.is_empty()
	var cells_node := _emptied(cells_layer)
	for cell in cells if cells_node != null else []:
		var square := ColorRect.new()
		square.color = fly_color if mode == FLY else cells_color
		square.position = Vector2(cell * cell_size)
		square.size = Vector2.ONE * cell_size
		square.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cells_node.add_child(square)
	var markers_node := _emptied(markers_layer)
	if markers_node != null:
		_draw_markers(markers_node)
	var player := get_node_or_null(player_node) as Control
	if player != null:
		player.visible = player_cell != NO_CELL
		player.position = Vector2(player_cell * cell_size)


## Puts the roamers' icons and, in `view`, a script's markers in `layer`.
func _draw_markers(layer: Control) -> void:
	for shown: Dictionary in roamers:
		var roamer: WgRoamer = shown["roamer"]
		var icon := roamer.pokemon.picture(&"icon") if roamer.pokemon != null else null
		_put_marker(layer, icon, shown["cell"], &"center", &"center")
	if mode != VIEW or world_map == null:
		return
	for marker in zones.world_map_markers(world_map.id):
		var path := markers_folder + "%s.png" % marker["icon"]
		if services.paths != null:
			path = services.paths.resolve(&"graphics", path)
		_put_marker(layer, _picture(path), marker["cell"], marker["origin_x"], marker["origin_y"])


## Puts `icon` at `cell`: centred on it, or with `base` its edge on the
## cell's.
func _put_marker(
	layer: Control, icon: Texture2D, cell: Vector2i, origin_x: StringName, origin_y: StringName
) -> void:
	if icon == null:
		return
	var marker := TextureRect.new()
	marker.texture = icon
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var half := (Vector2.ONE * cell_size - icon.get_size()) / 2.0
	marker.position = Vector2(
		cell.x * cell_size + (half.x if origin_x == &"center" else 0.0),
		cell.y * cell_size + (half.y if origin_y == &"center" else 0.0)
	)
	layer.add_child(marker)


## Puts the cursor at its cell, the layers scaled and moved so it shows,
## and names the zone under it.
func _draw_cursor() -> void:
	_show_pointed()
	var moved := get_node_or_null(layers) as Control
	var frame := get_node_or_null(area) as Control
	if moved != null and frame != null:
		var scale_now := zoomed_out if zoomed else 1.0
		moved.scale = Vector2.ONE * scale_now
		var full := Vector2(cursor_limit() * cell_size) * scale_now
		var at := (Vector2(cursor * cell_size) + Vector2.ONE * cell_size / 2.0) * scale_now
		moved.position = Vector2(
			_offset(full.x, frame.size.x, at.x), _offset(full.y, frame.size.y, at.y)
		)


## Puts the cursor at its cell, the layers left where they are, and names
## the zone under it.
func _show_pointed() -> void:
	var shown := get_node_or_null(cursor_node) as Control
	if shown != null:
		shown.position = Vector2(cursor * cell_size)
	_write(place_label, place_name())


## The pointer's part (`Pointer`), over the area: its place in the area is
## the cell's (`cell_at()`).
func _wire_pointer() -> void:
	var frame := get_node_or_null(area) as Control
	if frame == null:
		return
	var part := Control.new()
	part.name = "Pointer"
	frame.add_child(part)
	part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_Pointer.listen_at(part, _point_at_place, _click_at_place)


func _point_at_place(at: Vector2) -> void:
	point_at(cell_at(at))


func _click_at_place(at: Vector2) -> void:
	click_on(cell_at(at))


## Where a map `full` wide goes in an area `room` wide: centred if smaller,
## else so that `at` is in the middle, within the map's edges.
func _offset(full: float, room: float, at: float) -> float:
	if full <= room:
		return floorf((room - full) / 2.0)
	return clampf(room / 2.0 - at, room - full, 0.0)


## The picture at `path`, imported or a plain file; null if none.
func _picture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if services.paths != null:
		return services.paths.texture(path)
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _quiet_in_view() -> void:
	if mode != HABITAT:
		take_quietly()


func _pressed(event: InputEvent, action: String) -> bool:
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


func _step(event: InputEvent) -> Vector2i:
	var dialogue := services.dialogue
	if dialogue.is_action(event, "up"):
		return Vector2i.UP
	if dialogue.is_action(event, "down"):
		return Vector2i.DOWN
	if dialogue.is_action(event, "left"):
		return Vector2i.LEFT
	if dialogue.is_action(event, "right"):
		return Vector2i.RIGHT
	return Vector2i.ZERO


## The node at `path` emptied of its children; null if none.
func _emptied(path: NodePath) -> Control:
	var layer := get_node_or_null(path) as Control
	for child in layer.get_children() if layer != null else []:
		layer.remove_child(child)
		child.queue_free()
	return layer


func _write(path: NodePath, text: String) -> void:
	var label := get_node_or_null(path) as Label
	if label != null:
		label.text = text
