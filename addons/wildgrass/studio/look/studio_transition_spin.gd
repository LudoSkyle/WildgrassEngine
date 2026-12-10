## The fourth games' trainer transitions over the map (feature 33, step
## 9), as the reference's: the first cell of a picture sheet (3 × 4
## cells) in the screen's middle, growing from a fifth to the screen's
## width in `GROW`, then turning from 90° to −360° in `TURN`; then its
## cells in order in `CELLS`, then those of its second sheet as long.
extends Control

## The screen; a sheet's cells.
const SCREEN := Vector2(320, 240)
const SHEET_CELLS := Vector2i(3, 4)
## How long it grows, from how big; how long it turns, from and to which
## angle (counterclockwise, as the reference's); how long each sheet's
## cells play; how long all of it plays.
const GROW := 0.4
const GROW_FROM := 0.2
const TURN := 0.4
const TURN_FROM := 90.0
const TURN_TO := -360.0
const CELLS := 0.2
# GROW + TURN + 2 × CELLS, without its sum's drift.
const SECONDS := 1.2

var _sheets: Array[Texture2D] = []
var _picture: TextureRect
var _atlas := AtlasTexture.new()
var _cell := Vector2()


## Its two `sheets` (the first none: nothing drawn).
func setup(sheets: Array[Texture2D]) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SCREEN
	_sheets = sheets
	_picture = TextureRect.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_picture)
	if sheets[0] == null:
		return
	_cell = Vector2(sheets[0].get_size()) / Vector2(SHEET_CELLS)
	_atlas.atlas = sheets[0]
	_picture.texture = _atlas
	_picture.size = _cell
	_picture.pivot_offset = _cell / 2.0
	_picture.position = (SCREEN - _cell) / 2.0


## It `seconds` in, 0 to `SECONDS`.
func show_at(seconds: float) -> void:
	if _picture.texture == null:
		return
	var shown := spin_at(seconds)
	_picture.scale = Vector2.ONE * lerpf(GROW_FROM, SCREEN.x / _cell.x, shown[0])
	_picture.rotation_degrees = -shown[1]
	if _sheets[shown[2]] != null:
		_atlas.atlas = _sheets[shown[2]]
	var cell := int(shown[3])
	_atlas.region = Rect2(Vector2(cell % SHEET_CELLS.x, cell / SHEET_CELLS.x) * _cell, _cell)


## How far it has grown, 0 to 1; its angle; its sheet; its cell, `seconds`
## in: each sheet's 12 cells as the reference's, the nearest to the time
## passed.
static func spin_at(seconds: float) -> Array:
	var turning := clampf((seconds - GROW) / TURN, 0.0, 1.0)
	# Its sheets played, 0 to 2.
	var played := clampf((seconds - GROW - TURN) / CELLS, 0.0, 2.0)
	var sheet := mini(int(played), 1)
	var cells := SHEET_CELLS.x * SHEET_CELLS.y
	return [
		clampf(seconds / GROW, 0.0, 1.0),
		lerpf(TURN_FROM, TURN_TO, turning) if seconds >= GROW else 0.0,
		sheet,
		roundi((played - sheet) * (cells - 1)),
	]
