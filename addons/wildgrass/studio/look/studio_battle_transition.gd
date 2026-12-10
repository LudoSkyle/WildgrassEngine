## Studio's transition into a battle (feature 33, step 9), drawn over the
## map as the reference's, chosen by the battle's id (Studio's variable 31)
## among a wild battle's and a trainer's; until the reference's others come
## (step 9), each kind has its default. A wild battle's default is the reference's first
## games': six flashes, white then black, then its picture sheet
## (`transitions/rby_wild`, 10 × 3 cells) over the whole screen, then black.
## A trainer's is its sixth generation's: the screen going black in tiles
## of `transitions/black_out00` to `05`, a column at a time from the right.
## It stays black: the battle screen opens over it.
class_name WgStudioBattleTransition
extends WgBattleTransition

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## A wild battle's default, and a trainer's.
const WILD := &"first_wild"
const TRAINER := &"sixth_trainer"
## The first games' wild one: its flashes, their count and their strongest
## alpha; its sheet, its cells and how long they play; black after it.
const FLASH_SECONDS := 1.5
const FLASH_HALVES := 6
const FLASH_ALPHA := 180
const SHEET := "transitions/rby_wild"
const SHEET_CELLS := Vector2i(10, 3)
const SHEET_SECONDS := 0.5
const BLACK_SECONDS := 0.25
## The sixth generation's trainer one: its tiles, how long they take, and
## the pictures each tile goes through, the last black.
const TILES := Vector2i(10, 8)
const TILE_SECONDS := 1.2
const TILE_STEPS := 6
const TILE_PICTURE := "transitions/black_out%02d"
## The screen.
const SCREEN := Vector2(320, 240)
## Time sums drift: its end this close to it.
const EPSILON := 0.0001

var look: WgStudioLookConfig
var _sheet: TextureRect
var _atlas := AtlasTexture.new()
var _cell := Vector2()
var _tiles: Control
var _tile_pictures: Array[Texture2D] = []


## Reads its pictures as the game starts (foundation: Screens).
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.picture(look_config, look_config.interface_folder, SHEET)
	for step in TILE_STEPS:
		_Look.picture(look_config, look_config.interface_folder, TILE_PICTURE % step)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	_sheet = TextureRect.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.visible = false
	var sheet := _Look.picture(look, look.interface_folder, SHEET)
	if sheet != null:
		_atlas.atlas = sheet
		_cell = Vector2(sheet.get_size()) / Vector2(SHEET_CELLS)
		_sheet.texture = _atlas
		_sheet.size = _cell * SCREEN.x / _cell.x
	add_child(_sheet)
	move_child(_sheet, 0)
	for step in TILE_STEPS:
		_tile_pictures.append(_Look.picture(look, look.interface_folder, TILE_PICTURE % step))
	_tiles = Control.new()
	_tiles.name = "Tiles"
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile := SCREEN / Vector2(TILES)
	for column in TILES.x:
		for row in TILES.y:
			var made := TextureRect.new()
			made.name = "%d_%d" % [column, row]
			made.mouse_filter = Control.MOUSE_FILTER_IGNORE
			made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			made.position = Vector2(column, row) * tile
			made.size = tile
			_tiles.add_child(made)
	add_child(_tiles)
	super._on_open(args)


## The one it plays: its kind's default, whatever its id, until the
## reference's others come.
func style() -> StringName:
	return TRAINER if trainer() else WILD


func length() -> float:
	if style() == &"sixth_trainer":
		return TILE_SECONDS
	return FLASH_SECONDS + SHEET_SECONDS + BLACK_SECONDS


func draw_at(seconds: float) -> void:
	var shown := get_node_or_null(veil) as ColorRect
	if shown == null:
		return
	if style() == &"sixth_trainer":
		# Black at its end, as its last tiles.
		shown.color = Color(0, 0, 0, 1.0 if seconds >= TILE_SECONDS - EPSILON else 0.0)
		for column in TILES.x:
			var step := tile_step(seconds / TILE_SECONDS, column)
			for row in TILES.y:
				var tile := _tiles.get_child(column * TILES.y + row) as TextureRect
				tile.texture = _tile_pictures[step] if step >= 0 else null
		return
	_sheet.visible = seconds >= FLASH_SECONDS
	if seconds < FLASH_SECONDS:
		var wave := sin(seconds / FLASH_SECONDS * FLASH_HALVES / 2.0 * TAU)
		var lit := 1.0 if wave > 0.0 else 0.0
		shown.color = Color(lit, lit, lit, int(snappedf(wave * wave, 0.01) * FLASH_ALPHA) / 255.0)
		return
	var cells := SHEET_CELLS.x * SHEET_CELLS.y
	var at := mini(int((seconds - FLASH_SECONDS) / SHEET_SECONDS * cells), cells - 1)
	_atlas.region = Rect2(Vector2(at % SHEET_CELLS.x, at / SHEET_CELLS.x) * _cell, _cell)
	shown.color = Color(0, 0, 0, 1.0 if seconds >= FLASH_SECONDS + SHEET_SECONDS else 0.0)


## The picture of the tile in `column` (from the left) `at` of the way, 0
## to 1: none yet, then each of `black_out05` to `00`, the right first.
static func tile_step(at: float, column: int) -> int:
	var passed := at * (TILES.x + TILE_STEPS) - (TILES.x - column)
	if passed < 0.0:
		return -1
	return maxi(TILE_STEPS - 1 - int(passed), 0)
