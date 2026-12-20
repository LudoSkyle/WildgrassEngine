## Studio's world map (feature 38): the engine's world map drawn as the
## reference draws it, on 320 × 240, every number read from the reference's
## code. The background drifts half a pixel a frame; the map, its zones,
## its markers and the cursor move together in an area 257 × 168 at
## (49, 37), under `worldmap/frame`. The cursor crosses a cell in five
## frames, on the directions held, diagonals too, taking none meanwhile; it
## blinks every half second. The zones pulse red, Fly's purple. Zoomed out, the area's
## contents shrink by half toward its middle, as a capture of the reference shows.
## The pointer puts the cursor on the cell under it at once, the map not
## moved.
## The info box names the zone under the cursor and the region, with the
## species' icon or the town map's, and the keys of the next map and the
## zoom. Its pictures come from the look's `interface_folder`
## (`WgStudioLookConfig`).
class_name WgStudioWorldMapScreen
extends WgWorldMapScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")
const _BattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const _Tint := preload("res://addons/wildgrass/battle/tint_blend.gdshader")

## The area the map shows in: its corner and size; the room a map smaller
## than it is centred in (`UI_MAP_WIDTH`, `UI_MAP_HEIGHT`).
const AREA_AT := Vector2(49, 37)
const AREA_SIZE := Vector2i(257, 168)
const ROOM := Vector2i(256, 168)
## A cell's side in the map's picture.
const TILE := 8
## The cursor crosses a cell in this many steps after its first frame; it
## shows each of its two drawings half of this many frames.
const MOVE_STEPS := 4
const BLINK_FRAMES := 60
## The zones' tint: red, its strength `(300 + c) / 500`, `c` going from 0
## up to this and down to -1, again and again.
const PULSE_TOP := 100
## The background drifts this far each frame, round every this many pixels.
const DRIFT := 0.5
const DRIFT_ROUND := 16.0
## Zoomed out, where the area's contents land: toward the area's middle,
## half size, each at the pixel measured on the reference's.
const ZOOMED_AT := Vector2(64.5, 42.5)
## The info box: the species' icon's middle, the town map's icon's corner;
## the zone's box and the region's; the keys and their words.
const ICON_MIDDLE := Vector2(28, 123)
const MAP_ICON_AT := Vector2(13, 106)
const PLACE_BOX := Rect2(10, 18, 132, 16)
const REGION_BOX := Rect2(150, 0, 150, 24)
const WORDS_COLOR := 10
const NEXT_KEY_AT := Vector2(40, 221)
const NEXT_WORDS_AT := Vector2(60, 221)
const ZOOM_KEY_AT := Vector2(190, 221)
const ZOOM_WORDS_AT := Vector2(210, 221)
const KEY_WORDS_WIDTH := 140
## Studio's keys Y and X: their cells in `pokedex/key_short.png`.
const KEY_Y := 1
const KEY_X := 21
## "Unknown Zone": its window in the `message` skin, its words' box in it.
const UNKNOWN_RECT := Rect2(76, 77, 200, 30)
const UNKNOWN_BOX := Rect2(0, 0, 170, 13)
## The item whose icon the town map shows.
const TOWN_MAP_ITEM := &"town_map"
## A Pokémon's icon shows each drawing this long, its HP full.
const ICON_STEP := 10.0 / 60.0

const FRAME_SECONDS := 1.0 / 60.0
const TIME_SLACK := 0.000001

## The pictures the screen draws, read as the game starts.
const PICTURES: Array[String] = [
	"worldmap/background_animated",
	"worldmap/background_map",
	"worldmap/cursor",
	"worldmap/frame",
	"worldmap/zones",
	"worldmap/player_icons/default",
	"pokedex/key_short",
]

var look: WgStudioLookConfig
## The cursor's place in the map's picture, as it moves.
var cursor_at := Vector2i.ZERO
## The map's corner shown at the area's corner: the reference's display
## origin and its offset, a map smaller than the room centred.
var origin := Vector2i.ZERO
var origin_offset := Vector2i.ZERO
## The steps of the cursor's move under way; -1: it stands.
var move_step := -1
## The frames counted toward the cursor's next drawing.
var blink_count := 0
## The zones' pulse and whether it goes down.
var pulse := 0
var pulse_down := false
## The background's drift, as the reference's origin.
var drift := 0.0

var _frame: _Frame
var _clock := 0.0
var _last := Vector2i.ZERO
var _tap := Vector2i.ZERO
var _background: TextureRect
var _area: Control
var _map: TextureRect
var _zones: Control
var _markers: Control
var _cursor: TextureRect
var _player: TextureRect
var _unknown: Panel
var _place: Label
var _region: Control
var _icon: TextureRect
var _map_icon: TextureRect
var _tint: ShaderMaterial
var _icon_sheet: Texture2D
var _icon_clock := 0.0
## What the area holds and where, in the map's picture: `[node, at]`.
var _placed: Array[Array] = []


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts and pictures; the map's first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	_Parts.bold_font(look_config)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")
	_Look.window(look_config, "message")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	if services.texts != null:
		_frame = _Frame.new(look, services.texts)
		_build()
	super._on_open(args)
	if is_closed():
		return
	# In the Pokédex, the reference shows its map at once, no crossfade.
	if mode == HABITAT:
		crossfade = 0.0
	_show_icon()


func _process(delta: float) -> void:
	advance(delta)


## Runs the screen `delta` seconds on, a frame of the reference at a time.
func advance(delta: float) -> void:
	if _area == null:
		return
	_clock += delta
	while _clock >= FRAME_SECONDS - TIME_SLACK:
		_clock -= FRAME_SECONDS
		_tick()
	_animate_icon(delta)


func _on_input(event: InputEvent) -> bool:
	var step := _step(event)
	if step != Vector2i.ZERO:
		# Read on the next frame, with the directions held, as the reference;
		# none while the cursor moves.
		take_quietly()
		if move_step < 0:
			_tap = step
		return true
	return super._on_input(event)


## No direction goes again by itself: the next frame reads them held.
func _repeats(_key: String) -> bool:
	return false


## Moves the cursor by `step`, within `cursor_limit()`, as the reference:
## across the cell in the next five frames, the zone named at once.
func move(step: Vector2i) -> void:
	_last = cursor
	var limit := cursor_limit()
	cursor = Vector2i(
		clampi(cursor.x + step.x, 0, maxi(limit.x - 1, 0)),
		clampi(cursor.y + step.y, 0, maxi(limit.y - 1, 0))
	)
	if cursor != _last:
		move_step = 0
		_write_place()


## As the reference: as many cells as the map's picture holds; the world
## map's own without a picture.
func cursor_limit() -> Vector2i:
	var texture := _map.texture if _map != null else null
	if texture != null:
		return Vector2i(texture.get_size()) / TILE
	return super.cursor_limit()


## The map's cell at `at` in the area, where `shown_at()` shows it;
## `NO_CELL` off the map.
func cell_at(at: Vector2) -> Vector2i:
	if world_map == null:
		return NO_CELL
	var moved := at if not zoomed else (at - ZOOMED_AT) / zoomed_out
	return on_map(Vector2i(((moved + Vector2(origin + origin_offset)) / TILE).floor()))


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## Where a thing at `at` in the map's picture shows in the area: moved by
## the origin; zoomed out, toward the area's middle at half size.
func shown_at(at: Vector2) -> Vector2:
	var moved := at - Vector2(origin + origin_offset)
	if not zoomed:
		return moved
	return (ZOOMED_AT + moved * zoomed_out).floor()


## One frame of the reference: the directions, then the background, the
## cursor's blink, the zones' pulse, the cursor's move and the area.
func _tick() -> void:
	if move_step < 0:
		var step := _held()
		_tap = Vector2i.ZERO
		if step != Vector2i.ZERO:
			move(step)
	drift = fposmod(drift - DRIFT, DRIFT_ROUND)
	_background.position = -Vector2.ONE * drift
	blink_count += 1
	if blink_count == BLINK_FRAMES / 2:
		_show_blink(1)
	elif blink_count == BLINK_FRAMES:
		blink_count = 0
		_show_blink(0)
	if not cells.is_empty():
		_pulse()
	if move_step >= 0:
		cursor_at = _last * TILE + (cursor - _last) * move_step * TILE / MOVE_STEPS
		_follow_cursor()
		move_step += 1
		if move_step > MOVE_STEPS:
			move_step = -1
	_place_all()


## The direction held, as the reference's `Input.dir8`: down before up,
## left before right with them, right before left alone; else a key just
## pressed.
func _held() -> Vector2i:
	var actions: Dictionary = services.dialogue.config().actions
	var y := 1 if _is_held(actions, "down") else (-1 if _is_held(actions, "up") else 0)
	var x := 0
	if y != 0:
		x = -1 if _is_held(actions, "left") else (1 if _is_held(actions, "right") else 0)
	else:
		x = 1 if _is_held(actions, "right") else (-1 if _is_held(actions, "left") else 0)
	var found := Vector2i(x, y)
	return found if found != Vector2i.ZERO else _tap


func _is_held(actions: Dictionary, key: String) -> bool:
	var action := str(actions.get(key, ""))
	return InputMap.has_action(action) and Input.is_action_pressed(action)


## As the reference, from 0 up to 100, down to -1 and up again.
func _pulse() -> void:
	if pulse_down:
		pulse -= 1
		pulse_down = pulse >= 0
	else:
		pulse += 1
		pulse_down = pulse >= PULSE_TOP
	_tint.set_shader_parameter(&"tint", pulse_color())


## The zones' tint now, as the reference's: red, `(300 + c) / 500`; in
## `fly`, purple, `(300 + 2c) / 600`.
func pulse_color() -> Color:
	if mode == FLY:
		return Color(1, 0, 1, (300.0 + pulse * 2) / 600.0)
	return Color(1, 0, 0, (300.0 + pulse) / 500.0)


## As the reference: the cursor's origin follows it. On a map larger than
## the area, the cursor stays 120 right and 76 down of its corner, within
## the map; on a smaller one, nothing moves but where the cursor would
## leave the area.
func _follow_cursor() -> void:
	var limit := (AREA_SIZE / TILE) * TILE - Vector2i.ONE * TILE
	var size := Vector2i(_map.size)
	var before := cursor_at.x < origin.x and cursor_at.y < origin.y
	if size.x > AREA_SIZE.x or size.y > AREA_SIZE.y:
		if before:
			origin = AREA_SIZE / 2
		elif cursor_at.x >= origin.x and cursor_at.y >= origin.y:
			origin = AREA_SIZE / 2 + cursor_at - limit
		origin = Vector2i(
			mini(maxi(origin.x, 0), size.x - AREA_SIZE.x),
			mini(maxi(origin.y, 0), size.y - AREA_SIZE.y)
		)
	elif before:
		origin = cursor_at
	elif cursor_at.x - origin.x >= limit.x and cursor_at.y - origin.y >= limit.y:
		origin = cursor_at - limit


## Draws the world map shown as the reference's `set_worldmap`: its
## picture centred if smaller than the room, the region, the cursor and the
## player on their cell, the zones and markers, "Unknown Zone" in the
## Pokédex with no zone, the zone's name.
func _draw_map() -> void:
	if _area == null:
		return
	var texture := _picture(world_map.image_path) if world_map != null else null
	_map.texture = texture
	_map.size = texture.get_size() if texture != null else Vector2.ZERO
	var size := Vector2i(_map.size)
	origin = Vector2i.ZERO
	origin_offset = Vector2i(
		floori(-(ROOM.x - size.x) / 2.0) if size.x < ROOM.x else 0,
		floori(-(ROOM.y - size.y) / 2.0) if size.y < ROOM.y else 0
	)
	var region := services.texts.label(world_map.name) if world_map != null else ""
	_Parts.set_bold(_region, region.to_upper(), look)
	# As the reference, a move under way goes on toward the new cell.
	cursor_at = cursor * TILE
	_player.visible = player_cell != NO_CELL
	_placed = [[_map, Vector2.ZERO], [_player, _origin_of(_player, player_cell * TILE)]]
	_follow_cursor()
	_draw_zones()
	_draw_markers(_markers)
	_placed.append([_cursor, Vector2.ZERO])
	_unknown.visible = mode == HABITAT and cells.is_empty()


## Puts the cursor at its place, everything in the area where it shows, and
## names the zone under the cursor.
func _draw_cursor() -> void:
	if _area == null:
		return
	_write_place()
	_place_all()


## As the reference: the roamers' icons (`worldmap/pokemons_icons/` by
## their sheet's name) and, in `view`, a script's markers
## (`worldmap/icons/`), each put on its cell by its origin.
func _draw_markers(layer: Control) -> void:
	for child in layer.get_children():
		if child != _player:
			layer.remove_child(child)
			child.queue_free()
	for shown: Dictionary in roamers:
		var roamer: WgRoamer = shown["roamer"]
		var named := _sheet_name(roamer.pokemon) if roamer.pokemon != null else ""
		_put_icon(layer, "worldmap/pokemons_icons/" + named, shown["cell"], &"center", &"center")
	if mode != VIEW or world_map == null:
		return
	for marker in zones.world_map_markers(world_map.id):
		_put_icon(
			layer,
			"worldmap/icons/%s" % marker["icon"],
			marker["cell"],
			marker["origin_x"],
			marker["origin_y"]
		)


## The zones' cells, each the cut of `worldmap/zones` its neighbours ask,
## tinted.
func _draw_zones() -> void:
	for child in _zones.get_children():
		_zones.remove_child(child)
		child.queue_free()
	pulse = 0
	pulse_down = false
	_tint.set_shader_parameter(&"tint", Color(0, 0, 0, 0))
	var sheet := _frame.picture("worldmap/zones")
	for cell in cells:
		var tile := TextureRect.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.texture = _zone_cut(sheet, cell)
		tile.size = Vector2.ONE * TILE
		tile.material = _tint
		_zones.add_child(tile)
		_placed.append([tile, Vector2(cell * TILE)])


## The cut of the zones' sheet (5 × 5 cells) for `cell`, by which of its
## neighbours below, left, right and above are zones too, as the reference.
func _zone_cut(sheet: Texture2D, cell: Vector2i) -> Texture2D:
	var code := 0
	var sides: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
	for index in sides.size():
		if cell + sides[index] in cells:
			code |= 1 << index
	var cuts := {
		0b0000: Vector2i(0, 0),
		0b1000: Vector2i(0, 3),
		0b0100: Vector2i(0, 4),
		0b0010: Vector2i(2, 4),
		0b0001: Vector2i(0, 1),
		0b0110: Vector2i(1, 4),
		0b1001: Vector2i(0, 2),
		0b1100: Vector2i(1, 3),
		0b1010: Vector2i(2, 3),
		0b0101: Vector2i(1, 2),
		0b0011: Vector2i(2, 2),
		0b1110: Vector2i(2, 0),
		0b1101: Vector2i(1, 1),
		0b1011: Vector2i(2, 1),
		0b0111: Vector2i(1, 0),
	}
	var at: Vector2i = cuts.get(code, Vector2i(4, 0))
	return _Frame.cell(sheet, at.y * 5 + at.x, 5, 5)


## Picture `picture_name` put on `cell` in `layer`: centred on it, or its
## left, right, top or bottom on the cell's, as the reference's origins.
func _put_icon(
	layer: Control, picture_name: String, cell: Vector2i, origin_x: StringName, origin_y: StringName
) -> void:
	var texture := _frame.picture(picture_name)
	if texture == null:
		return
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = texture
	icon.size = texture.get_size()
	layer.add_child(icon)
	var size := Vector2i(icon.size)
	var shift := Vector2i(
		(
			size.x / 2 - TILE / 2
			if origin_x == &"center"
			else (size.x - TILE if origin_x == &"right" else 0)
		),
		(
			size.y / 2 - TILE / 2
			if origin_y == &"center"
			else (size.y - TILE if origin_y == &"down" else 0)
		)
	)
	_placed.append([icon, Vector2(cell * TILE - shift)])


## Where `node`, centred on the cell at `at` as the reference's player
## marker, is put.
func _origin_of(node: Control, at: Vector2i) -> Vector2:
	var size := Vector2i(node.size)
	return Vector2(at - Vector2i(size.x / 2 - TILE / 2, size.y / 2 - TILE / 2))


func _place_all() -> void:
	for pair: Array in _placed:
		var node := pair[0] as Control
		if not is_instance_valid(node):
			continue
		var at: Vector2 = pair[1] if node != _cursor else Vector2(cursor_at)
		node.position = shown_at(at)
		node.scale = Vector2.ONE * (zoomed_out if zoomed else 1.0)


## The cursor on its cell at once, a move under way stopped, the origin
## as it is.
func _show_pointed() -> void:
	if _area == null:
		return
	cursor_at = cursor * TILE
	move_step = -1
	_tap = Vector2i.ZERO
	_write_place()
	_place_all()


func _write_place() -> void:
	if _place != null:
		_place.text = place_name()
		_Frame.follow_shadow_of(_place)


func _show_blink(drawing: int) -> void:
	var cut := _cursor.texture as AtlasTexture
	if cut != null:
		cut.region.position.y = drawing * cut.region.size.y


## The info box's icon: the species' of the form and gender shown (its
## drawings in turn) in the Pokédex, else the town map's.
func _show_icon() -> void:
	_icon_sheet = null
	_icon.texture = null
	_map_icon.texture = null
	if mode == HABITAT:
		var shown := services.species.form(species, form) if services.species != null else null
		_icon_sheet = shown.picture(&"icon", false, female) if shown != null else null
		_icon_clock = 0.0
		_animate_icon(0.0)
	elif services.items != null:
		var item := services.items.find(TOWN_MAP_ITEM, false)
		_map_icon.texture = item.icon if item != null else null
	_map_icon.size = _map_icon.texture.get_size() if _map_icon.texture != null else Vector2.ZERO


func _animate_icon(delta: float) -> void:
	if _icon_sheet == null:
		return
	_icon_clock += delta
	var height := _icon_sheet.get_height()
	var drawings := maxi(_icon_sheet.get_width() / maxi(height, 1), 1)
	var width := _icon_sheet.get_width() / drawings
	var cut := _icon.texture as AtlasTexture
	if cut == null:
		cut = AtlasTexture.new()
		cut.atlas = _icon_sheet
		_icon.texture = cut
		_icon.size = Vector2(width, height)
		_icon.position = ICON_MIDDLE - Vector2(width / 2, height / 2)
	var drawing := int(_icon_clock / ICON_STEP + TIME_SLACK) % drawings
	cut.region = Rect2(drawing * width, 0, width, height)


## The name of `pokemon`'s sheet on the map, as the reference's
## `character_name`: its form's shiny female, female, shiny, plain; `000`.
func _sheet_name(pokemon: WgPokemon) -> String:
	var form := pokemon.form_data()
	var female := pokemon.gender == WgPokemon.Gender.FEMALE
	var keys: Array[StringName] = []
	if female and pokemon.is_shiny():
		keys.append(&"character_shiny_female")
	if female:
		keys.append(&"character_female")
	if pokemon.is_shiny():
		keys.append(&"character_shiny")
	keys.append(&"character")
	for key in keys:
		var held: Variant = form.pictures.get(key) if form != null else null
		if held is Resource:
			return (held as Resource).resource_path.get_file().get_basename()
		if held != null and not str(held).is_empty():
			return str(held).get_file().get_basename()
	return "000"


## The player's marker: `worldmap/player_icons/<look>_<m or f>`, else
## `default`.
func _player_icon() -> Texture2D:
	var base := ""
	if services.story != null and services.story.has_value(_BattlePlayer.APPEARANCE_SET):
		base = str(services.story.value(_BattlePlayer.APPEARANCE_SET))
	var girl := services.trainer != null and services.trainer.girl
	var found := _frame.picture("worldmap/player_icons/%s_%s" % [base, "f" if girl else "m"])
	return found if found != null else _frame.picture("worldmap/player_icons/default")


func _build() -> void:
	_background = _frame.sprite(self, "worldmap/background_animated", Vector2.ZERO)
	_background.name = "Background"
	_frame.sprite(self, "worldmap/background_map", Vector2.ZERO).name = "Panel"
	_area = Control.new()
	_area.name = "Area"
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.position = AREA_AT
	_area.size = Vector2(AREA_SIZE)
	add_child(_area)
	_map = _frame.sprite(_area, "", Vector2.ZERO)
	_map.name = "Map"
	_tint = ShaderMaterial.new()
	_tint.shader = _Tint
	_zones = Control.new()
	_zones.name = "Zones"
	_markers = Control.new()
	_markers.name = "Markers"
	for layer: Control in [_zones, _markers]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_area.add_child(layer)
	_player = _frame.sprite(_markers, "", Vector2.ZERO)
	_player.name = "Player"
	_player.texture = _player_icon()
	_player.size = _player.texture.get_size() if _player.texture != null else Vector2.ZERO
	_cursor = _frame.sprite(_area, "", Vector2.ZERO)
	_cursor.name = "Cursor"
	var cursor_sheet := _frame.picture("worldmap/cursor")
	if cursor_sheet != null:
		_cursor.texture = _Frame.cell(cursor_sheet, 0, 1, 2)
		_cursor.size = _cursor.texture.get_size()
	_frame.sprite(self, "worldmap/frame", Vector2.ZERO).name = "Frame"
	_build_info()


## The info box, as the reference's `DexWinMap`, over the frame.
func _build_info() -> void:
	_icon = _frame.sprite(self, "", ICON_MIDDLE)
	_icon.name = "Icon"
	_map_icon = _frame.sprite(self, "", MAP_ICON_AT)
	_map_icon.name = "MapIcon"
	_place = _frame.label(
		self,
		PLACE_BOX.position,
		int(PLACE_BOX.size.x),
		HORIZONTAL_ALIGNMENT_CENTER,
		WORDS_COLOR,
		"0",
		false,
		int(PLACE_BOX.size.y)
	)
	_place.name = "Place"
	_region = _Parts.add_bold(
		_frame,
		self,
		REGION_BOX.position,
		int(REGION_BOX.size.x),
		int(REGION_BOX.size.y),
		false,
		true
	)
	_region.name = "Region"
	var keys := _frame.picture("pokedex/key_short")
	for spec: Array in [
		["NextKey", KEY_Y, NEXT_KEY_AT, "NextWords", NEXT_WORDS_AT, next_map_text],
		["ZoomKey", KEY_X, ZOOM_KEY_AT, "ZoomWords", ZOOM_WORDS_AT, zoom_text],
	]:
		var key := _frame.sprite(self, "", spec[2])
		key.name = spec[0]
		key.texture = _Frame.cell(keys, spec[1], 10, 5)
		key.size = key.texture.get_size() if key.texture != null else Vector2.ZERO
		var words := _frame.label(
			self, spec[4], KEY_WORDS_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, WORDS_COLOR, "0", false, 16
		)
		words.name = spec[3]
		words.text = services.texts.label(spec[5])
		_Frame.follow_shadow_of(words)
	_unknown = Panel.new()
	_unknown.name = "Unknown"
	_unknown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unknown.position = UNKNOWN_RECT.position
	_unknown.size = UNKNOWN_RECT.size
	var skin := _Look.window(look, "message")
	if skin != null:
		_unknown.add_theme_stylebox_override(&"panel", skin)
	add_child(_unknown)
	var inside := Vector2(
		skin.content_margin_left if skin != null else 0.0,
		skin.content_margin_top if skin != null else 0.0
	)
	var said := _frame.label(
		_unknown,
		inside + UNKNOWN_BOX.position,
		int(UNKNOWN_BOX.size.x),
		HORIZONTAL_ALIGNMENT_CENTER,
		0,
		"0",
		false,
		int(UNKNOWN_BOX.size.y)
	)
	said.name = "Text"
	said.text = services.texts.label(unknown_text)
	_Frame.follow_shadow_of(said)
	_unknown.visible = false
