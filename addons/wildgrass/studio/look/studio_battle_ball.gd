## The ball on Studio's battle screen (feature 33, step 9), drawn as the
## reference's: a cell of its item's sheet (`graphics/ball/`, one column
## of 32), each step of a throw on its own cells; no rocking, no sparkle,
## no dimming. A ball without its sheet shows nothing.
extends WgBattleBall

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
## The sheet's cells, one under the other.
const CELLS := 32
## The cell of a ball closed.
const CLOSED := 3
## The throw's cells from the first, the opening's, the closing's (closed
## at its end), the breaking's and the catch's (at its end, as after a
## shake).
const THROWN := 0
const THROWN_CELLS := 4
const OPENED := 4
const OPENED_CELLS := 2
const CLOSING := 6
const CLOSING_CELLS := 9
const BROKEN := 20
const BROKEN_CELLS := 7
const CAUGHT_FIRST := 27
const CAUGHT_CELLS := 5
const STILL := 17
## A shake's cells, the reference's.
const SHAKE_CELLS: Array[int] = [17, 16, 15, 16, 17, 18, 19, 18, 17]

## The sheets read, by their file.
static var _sheets: Dictionary[String, Texture2D] = {}

var _cell: TextureRect
var _atlas := AtlasTexture.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	_cell = TextureRect.new()
	_cell.name = "Cell"
	_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cell)


## It becomes `item`'s ball, its sheet the item's `ball_sheet`, closed.
func hold(item: WgItem) -> void:
	var sheet := _sheet(str(item.data.get("ball_sheet", "")) if item != null else "")
	_atlas.atlas = sheet
	if sheet != null:
		size = Vector2(sheet.get_width(), sheet.get_height() / float(CELLS))
	_cell.size = size
	_cell.texture = _atlas if sheet != null else null
	super.hold(item)
	show_cell(CLOSED)


## Shows its sheet's `cell`.
func show_cell(cell: int) -> void:
	_atlas.region = Rect2(Vector2(0.0, size.y * cell), size)


## The cell it shows.
func cell() -> int:
	return roundi(_atlas.region.position.y / size.y) if size.y > 0.0 else 0


func throwing(t: float) -> void:
	show_cell(THROWN + mini(_step(t, THROWN_CELLS), THROWN_CELLS - 1))


func opening(t: float) -> void:
	show_cell(OPENED + mini(_step(t, OPENED_CELLS), OPENED_CELLS - 1))


func closing(t: float) -> void:
	var at := _step(t, CLOSING_CELLS)
	show_cell(CLOSED if at >= CLOSING_CELLS else CLOSING + at)


func shaking(t: float) -> void:
	show_cell(SHAKE_CELLS[_step(t, SHAKE_CELLS.size() - 1)])


func catching(t: float) -> void:
	var at := _step(t, CAUGHT_CELLS)
	show_cell(STILL if at >= CAUGHT_CELLS else CAUGHT_FIRST + at)


func breaking(t: float) -> void:
	show_cell(BROKEN + mini(_step(t, BROKEN_CELLS), BROKEN_CELLS - 1))


## Which of `count` steps `t` is in, the last's end its own.
static func _step(t: float, count: int) -> int:
	return int(t * count + WgBattleScreen.EPSILON)


## The sheet in `path`, read once; none for none.
static func _sheet(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _sheets.has(path):
		_sheets[path] = _Look.read_picture(path)
	return _sheets[path]
