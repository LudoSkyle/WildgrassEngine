## Studio's transition into a battle (feature 33, step 9), drawn over the
## map as the reference's, chosen by the battle's id (Studio's variable 31)
## among a wild battle's and a trainer's; an id it does not know plays its
## kind's default. A wild battle's default is the reference's first games':
## six flashes, white then black, then its picture sheet
## (`transitions/rby_wild`, 10 × 3 cells) over the whole screen, then
## black; its second and fourth games' are the same with their own sheet.
## A trainer's is its sixth generation's: the screen going black in tiles
## of `transitions/black_out00` to `05`, a column at a time from the right.
## It stays black: the battle screen opens over it.
class_name WgStudioBattleTransition
extends WgBattleTransition

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## A wild battle's default, and a trainer's.
const WILD := &"first_wild"
const TRAINER := &"sixth_trainer"
## The reference's wild ones by their id.
const WILD_IDS: Dictionary[int, StringName] = {
	0: &"first_wild",
	1: &"gold_wild",
	2: &"crystal_wild",
	5: &"heartgold_wild",
	6: &"heartgold_cave_wild",
}
## The wild ones of a picture sheet, as the first games': their flashes,
## their count and their strongest alpha; each one's sheet and how long
## its cells play; its cells; black after it.
const FLASH_SECONDS := 1.5
const FLASH_HALVES := 6
const FLASH_ALPHA := 180
const SHEETS: Dictionary[StringName, Array] = {
	&"first_wild": ["transitions/rby_wild", 0.5],
	&"gold_wild": ["transitions/gold_wild", 1.0],
	&"crystal_wild": ["transitions/crystal_wild", 0.5],
	&"heartgold_wild": ["transitions/heartgold_soulsilver_wild", 1.5],
	&"heartgold_cave_wild": ["transitions/heartgold_soulsilver_cave_wild", 1.5],
}
const SHEET_CELLS := Vector2i(10, 3)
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
	for sheet: Array in SHEETS.values():
		_Look.picture(look_config, look_config.interface_folder, sheet[0])
	for step in TILE_STEPS:
		_Look.picture(look_config, look_config.interface_folder, TILE_PICTURE % step)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	battle = args.get("battle") as WgBattle
	_sheet = TextureRect.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.visible = false
	var sheet := (
		_Look.picture(look, look.interface_folder, SHEETS[style()][0])
		if SHEETS.has(style())
		else null
	)
	if sheet != null:
		_atlas.atlas = sheet
		_cell = Vector2(sheet.get_size()) / Vector2(SHEET_CELLS)
		_sheet.texture = _atlas
		# The screen's width, in its middle.
		_sheet.size = _cell * SCREEN.x / _cell.x
		_sheet.position.y = (SCREEN.y - _sheet.size.y) / 2.0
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


## The one it plays: a wild one's id's, else its kind's default (a
## trainer's the sixth generation's whatever its id until the others come).
func style() -> StringName:
	if trainer():
		return TRAINER
	return WILD_IDS.get(id(), WILD)


func length() -> float:
	if style() == &"sixth_trainer":
		return TILE_SECONDS
	return FLASH_SECONDS + _cells_seconds() + BLACK_SECONDS


## How long its sheet's cells play.
func _cells_seconds() -> float:
	return SHEETS[style()][1]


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
	var at := mini(int((seconds - FLASH_SECONDS) / _cells_seconds() * cells), cells - 1)
	_atlas.region = Rect2(Vector2(at % SHEET_CELLS.x, at / SHEET_CELLS.x) * _cell, _cell)
	shown.color = Color(0, 0, 0, 1.0 if seconds >= FLASH_SECONDS + _cells_seconds() else 0.0)


## The picture of the tile in `column` (from the left) `at` of the way, 0
## to 1: none yet, then each of `black_out05` to `00`, the right first.
static func tile_step(at: float, column: int) -> int:
	var passed := at * (TILES.x + TILE_STEPS) - (TILES.x - column)
	if passed < 0.0:
		return -1
	return maxi(TILE_STEPS - 1 - int(passed), 0)
