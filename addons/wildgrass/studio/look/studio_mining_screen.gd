## Studio's mining game: the engine's mining game drawn as the reference
## draws it, on 320 × 240, every number read from the reference's code. The
## wall's 16 × 13 cells show their layers left, the items and irons buried
## under them; the cracks along the top count the wall's give spent; the
## tools stand in buttons on the right, the one in hand lit, a flash around
## it when taken. A blow swings the tool over the cell and sparks on it; a
## black curtain falls and rises as the game opens, and falls for good with
## the wall. Its pictures come from the look's `interface_folder`
## (`WgStudioLookConfig`), in `mining_game/`.
class_name WgStudioMiningScreen
extends WgMiningScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The pictures' folder in the look's `interface_folder`.
const FOLDER := "mining_game/"
## The tool buttons: the first's corner and the step to the next, for two
## tools and for three.
const TWO_BUTTONS_AT := Vector2(273, 76)
const TWO_BUTTONS_STEP := 80.0
const THREE_BUTTONS_AT := Vector2(273, 52)
const THREE_BUTTONS_STEP := 64.0
## The flash around a tool taken, from its button's corner.
const FLASH_OFFSET := Vector2(-6, -8)
## The cracks: the first's corner; the others' from the next, each further
## left; their rows; the give spent the first fills with, then each other.
const FIRST_CRACK_AT := Vector2(206, 0)
const CRACK_AT := Vector2(182, 2)
const CRACK_STEP := 24.0
const CRACKS := 10
const FIRST_CRACK_ROWS := 9
const CRACK_ROWS := 7
const FIRST_CRACK_GIVE := 10
const CRACK_GIVE := 6
## The tiles' sheet: one cell per layer left, the first bare.
const TILE_CELLS := 7
## From a cell's corner: the cursor's, the tool's and the spark's.
const CURSOR_OFFSET := Vector2(-1, -1)
const TOOL_OFFSET := Vector2(14, -20)
const SPARK_OFFSET := Vector2(-17, -17)
## The curtain slides this long each way; it starts above the screen.
const CURTAIN_SECONDS := 0.5
const CURTAIN_TOP := -240.0
## The cursor drawn when the look has no `keyboard_cursor`: as the engine's
## frame, one pixel outside the cell.
const CURSOR_SIZE := 18.0

## A blow's steps, in seconds from it: `[time, x, y, frame]`, the tool's
## place from its first; the last one hides it.
const SWING: Array[Array] = [
	[0.01, 0, 0, 0],
	[0.04, -8, 8, 0],
	[0.17, 0, 0, 1],
	[0.24, 3, 0, 1],
	[0.35, 0, 0, 1],
	[0.45, 0, 0, -1],
]
const THROW: Array[Array] = [
	[0.01, 0, 0, 0],
	[0.10, -15, 15, 1],
	[0.17, -18, 15, 1],
	[0.28, -12, 15, 1],
	[0.39, -15, 15, 1],
	[0.49, -15, 15, -1],
]
## A spark's steps: `[time, frame]`, -1 hidden, -2 shown as it was; on an
## item, and on anything else (its frame then as it was for an iron under
## earth, the reference's).
const ITEM_SPARK: Array[Array] = [
	[0.01, 1], [0.04, 2], [0.10, 3], [0.12, 4], [0.16, -1], [0.19, -2], [0.22, -1]
]
const PLAIN_SPARK: Array[Array] = [
	[0.01, 0], [0.04, -1], [0.10, -2], [0.16, -1], [0.19, -2], [0.22, -1]
]
## The flash's steps: `[time, column]`, -1 hidden. The reference meant its
## columns 0, 1, 2 and shows 0, 1, 1.
const FLASH: Array[Array] = [[0.01, 0], [0.05, 1], [0.09, 1], [0.13, -1]]

## The pictures the screen draws, read as the game starts; the items' and
## irons' as each game lays them.
const PICTURES: Array[String] = [
	"background",
	"background2",
	"black_background",
	"tiles",
	"crack_begin",
	"cracks",
	"button_anim",
	"iron_hit",
	"keyboard_cursor",
	"pickaxe",
	"pickaxe_sprite",
	"pickaxe_anim",
	"mace",
	"mace_sprite",
	"mace_anim",
	"dynamite",
	"dynamite_sprite",
	"dynamite_anim",
]

var look: WgStudioLookConfig
## The frame each sheet shows as it was left, the reference's: the tool's
## and its spark's.
var tool_frame := 0
var spark_frame := 0

var _language := ""
var _built := false
var _playfield: Control
var _buttons: Array[TextureRect] = []
var _flash: TextureRect
var _buried: Control
var _tiles: Array[TextureRect] = []
var _tile_cells: Array[Texture2D] = []
var _cracks: Array[TextureRect] = []
var _spark: TextureRect
var _iron_spark: TextureRect
var _tool: TextureRect
var _cursor: Control
var _curtain: TextureRect
var _flashes := 0


## Builds Studio's look as the game starts (foundation: Screens): its
## pictures; a game's opening then reads none of them but its items'.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, FOLDER + picture, language)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	_language = TranslationServer.get_locale().get_slice("_", 0)
	super._on_open(args)


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## The picture `name` of `mining_game/`, as the reference finds it.
func picture(picture_name: String) -> Texture2D:
	return _Frame.find_picture(look, FOLDER + picture_name, _language)


## Each cell's layers left, the cracks for the give spent; the first time,
## the screen built, the items and irons laid under the cells.
func _show_wall() -> void:
	if not _built:
		_build()
	for index in _tiles.size():
		var layers := grid.layers_at(Vector2i(index % grid.width, index / grid.width))
		_tiles[index].texture = _tile_cells[clampi(layers, 0, TILE_CELLS - 1)]
	for index in CRACKS:
		_show_crack(index)


func _show_cursor() -> void:
	if _cursor != null:
		_cursor.position = _cell_at(cursor) + CURSOR_OFFSET


func _show_tool(changed: bool) -> void:
	var held := tools.find(tool)
	for index in _buttons.size():
		var sheet := picture(String(tools[index]))
		_buttons[index].texture = _Frame.cell(sheet, 1 if index == held else 0, 2, 1)
	if changed and held >= 0 and held < _buttons.size():
		_show_flash(held)


## Tool `index`'s button, for the pointer: its picture's place and size.
func _tool_rect(index: int) -> Rect2:
	var button := _buttons[index]
	return Rect2(
		button.position, button.texture.get_size() if button.texture != null else Vector2.ZERO
	)


## The tool swung over the cell, its spark on it meanwhile; the keys wait
## for the swing.
func _show_hit(blow: WgMiningGrid.Blow) -> void:
	var start := _clock
	var corner := _cell_at(blow.cell)
	var sheet := picture(String(blow.tool) + "_sprite")
	_tool.texture = _Frame.cell(sheet, tool_frame, 2, 1)
	_tool.size = _tool.texture.get_size() if _tool.texture != null else Vector2.ZERO
	_tool.position = corner + TOOL_OFFSET
	_tool.visible = true
	_spark.position = corner + SPARK_OFFSET
	_spark.visible = false
	_iron_spark.position = _spark.position
	_iron_spark.visible = false
	_show_spark(blow, start)
	for step: Array in THROW if blow.tool == &"dynamite" else SWING:
		await _wait(start + float(step[0]) - _clock)
		if int(step[3]) < 0:
			_tool.visible = false
			continue
		tool_frame = int(step[3])
		_tool.texture = _Frame.cell(sheet, tool_frame, 2, 1)
		_tool.position = corner + TOOL_OFFSET + Vector2(int(step[1]), int(step[2]))


## The curtain falls over what was shown, then rises off the wall.
func _opening() -> void:
	var start := _clock
	_playfield.visible = false
	_curtain.visible = true
	await _slide(CURTAIN_TOP, 0.0, start)
	_playfield.visible = true
	await _slide(0.0, CURTAIN_TOP, start + CURTAIN_SECONDS)
	_curtain.visible = false


## The curtain falls over the wall, and stays.
func _show_fall() -> void:
	_curtain.visible = true
	await _slide(CURTAIN_TOP, 0.0, _clock)


## Studio's look draws in its parts.
func _draw() -> void:
	pass


## The screen's parts, in the reference's order, last on top.
func _build() -> void:
	_built = true
	_playfield = _add_part(self, "Playfield")
	var background := "background2" if mining.dynamite_unlocked else "background"
	_add_sprite(_playfield, background, Vector2.ZERO).name = "Background"
	var buttons := _add_part(_playfield, "Buttons")
	var three := tools.size() > 2
	var at := THREE_BUTTONS_AT if three else TWO_BUTTONS_AT
	for index in tools.size():
		var button := _add_sprite(buttons, "", at)
		button.size = Vector2.ZERO
		_buttons.append(button)
		at.y += THREE_BUTTONS_STEP if three else TWO_BUTTONS_STEP
	_flash = _add_sprite(_playfield, "", Vector2.ZERO)
	_flash.name = "Flash"
	_flash.visible = false
	_buried = _add_part(_playfield, "Buried")
	for piece: WgMiningPiece in grid.items + grid.irons:
		_bury(piece)
	var tiles := _add_part(_playfield, "Tiles")
	var sheet := picture("tiles")
	for index in TILE_CELLS:
		_tile_cells.append(_Frame.cell(sheet, index, TILE_CELLS, 1))
	for row in grid.height:
		for column in grid.width:
			var tile := _add_sprite(tiles, "", _cell_at(Vector2i(column, row)))
			tile.size = Vector2.ONE * cell_size
			_tiles.append(tile)
	var cracks := _add_part(_playfield, "Cracks")
	for index in CRACKS:
		var crack := _add_sprite(cracks, "", _crack_at(index))
		crack.visible = false
		_cracks.append(crack)
	_spark = _add_sprite(_playfield, "", Vector2.ZERO)
	_spark.name = "Spark"
	_spark.visible = false
	_iron_spark = _add_sprite(_playfield, "iron_hit", Vector2.ZERO)
	_iron_spark.name = "IronSpark"
	_iron_spark.visible = false
	_tool = _add_sprite(_playfield, "", Vector2.ZERO)
	_tool.name = "Tool"
	_tool.visible = false
	_cursor = _add_sprite(_playfield, "keyboard_cursor", Vector2.ZERO)
	_cursor.name = "Cursor"
	if (_cursor as TextureRect).texture == null:
		_cursor.size = Vector2.ONE * CURSOR_SIZE
		_cursor.draw.connect(_draw_cursor_frame)
	_curtain = _add_sprite(self, "black_background", Vector2(0, CURTAIN_TOP))
	_curtain.name = "Curtain"
	_curtain.visible = false


## The piece's picture under its cells, turned as it lies: its corner on
## its top left cell's.
func _bury(piece: WgMiningPiece) -> void:
	var shown := Sprite2D.new()
	shown.texture = picture(("items/" if piece.is_item else "irons/") + String(piece.id))
	shown.centered = false
	shown.position = _cell_at(Vector2i(piece.x, piece.y))
	shown.rotation = piece.rotation * PI / 2.0
	if shown.texture != null:
		var size := shown.texture.get_size()
		var turn := posmod(piece.rotation, 4)
		var origin := [Vector2.ZERO, Vector2(0, size.y), size, Vector2(size.x, 0)][turn] as Vector2
		shown.offset = -origin
	_buried.add_child(shown)


## Crack `index` for the give spent: hidden before its start, then a row
## more each point, as the reference's.
func _show_crack(index: int) -> void:
	var crack := _cracks[index]
	var first := index == 0
	var start := 1 if first else FIRST_CRACK_GIVE + CRACK_GIVE * (index - 1)
	var rows := FIRST_CRACK_ROWS if first else CRACK_ROWS
	crack.visible = grid.points >= start
	if not crack.visible:
		return
	var sheet := picture("crack_begin" if first else "cracks")
	crack.texture = _Frame.cell(sheet, mini(grid.points - start, rows - 1), 1, rows)
	crack.size = crack.texture.get_size() if crack.texture != null else Vector2.ZERO


func _crack_at(index: int) -> Vector2:
	if index == 0:
		return FIRST_CRACK_AT
	return CRACK_AT - Vector2(CRACK_STEP * (index - 1), 0)


## The tool's spark, beside the swing: an iron's on a bare iron, the tool's
## otherwise.
func _show_spark(blow: WgMiningGrid.Blow, start: float) -> void:
	var iron := blow.under != null and not blow.under.is_item
	var shown := _iron_spark if iron and blow.bare else _spark
	var sheet := picture(String(blow.tool) + "_anim")
	var item := blow.under != null and blow.under.is_item
	for step: Array in ITEM_SPARK if item else PLAIN_SPARK:
		await _wait(start + float(step[0]) - _clock)
		var frame := int(step[1])
		if iron and frame == 0:
			frame = -2
		shown.visible = frame != -1
		if frame >= 0 and shown == _spark:
			spark_frame = frame
		if shown == _spark and shown.visible:
			_spark.texture = _Frame.cell(sheet, spark_frame, 5, 1)
			_spark.size = _spark.texture.get_size() if _spark.texture != null else Vector2.ZERO


## The flash around button `index`; a flash taken over by the next.
func _show_flash(index: int) -> void:
	_flashes += 1
	var run := _flashes
	var start := _clock
	var sheet := picture("button_anim")
	_flash.position = _buttons[index].position + FLASH_OFFSET
	for step: Array in FLASH:
		await _wait(start + float(step[0]) - _clock)
		if run != _flashes:
			return
		var column := int(step[1])
		_flash.visible = column >= 0
		if column >= 0:
			_flash.texture = _Frame.cell(sheet, index * 3 + column, 3, 3)
			_flash.size = _flash.texture.get_size() if _flash.texture != null else Vector2.ZERO


## The curtain from `from` to `to` in `CURTAIN_SECONDS` from `start`,
## evenly, at the pixel.
func _slide(from: float, to: float, start: float) -> void:
	while true:
		var done := clampf((_clock - start) / CURTAIN_SECONDS, 0.0, 1.0)
		_curtain.position.y = roundf(lerpf(from, to, done))
		if done >= 1.0 - TIME_SLACK:
			_curtain.position.y = to
			return
		await _ticked


func _draw_cursor_frame() -> void:
	var frame := Rect2(Vector2.ZERO, Vector2.ONE * CURSOR_SIZE)
	_cursor.draw_rect(frame.grow(1), Color.BLACK, false)
	_cursor.draw_rect(frame, Color.WHITE, false)


func _cell_at(cell: Vector2i) -> Vector2:
	return wall_at + Vector2(cell) * cell_size


func _add_part(parent: Node, part_name: String) -> Control:
	var made := Control.new()
	made.name = part_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


func _add_sprite(parent: Node, picture_name: String, at: Vector2) -> TextureRect:
	var made := TextureRect.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.stretch_mode = TextureRect.STRETCH_KEEP
	if not picture_name.is_empty():
		made.texture = picture(picture_name)
		if made.texture != null:
			made.size = made.texture.get_size()
	made.position = at
	parent.add_child(made)
	return made
