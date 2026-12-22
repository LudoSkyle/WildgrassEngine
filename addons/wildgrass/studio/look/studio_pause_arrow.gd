## Studio's waiting arrow (feature 27): `pause2.png`'s four drawings, top
## left, top right, bottom left, bottom right, each 16 frames of 60.
extends TextureRect

const STEP := 16.0 / 60.0

var _sheet: Texture2D
var _clock := 0.0


func show_sheet(sheet: Texture2D) -> void:
	_sheet = sheet
	_clock = 0.0
	_draw_cell(0)


func sheet() -> Texture2D:
	return _sheet


## The drawing shown after `seconds` shown: 0 to 3.
static func cell_at(seconds: float) -> int:
	return int(floorf(seconds / STEP)) % 4


func _process(delta: float) -> void:
	if _sheet == null or not is_visible_in_tree():
		_clock = 0.0
		return
	_clock += delta
	_draw_cell(cell_at(_clock))


func _draw_cell(cell: int) -> void:
	if _sheet == null:
		return
	var cut := texture as AtlasTexture
	if cut == null or cut.atlas != _sheet:
		cut = AtlasTexture.new()
		cut.atlas = _sheet
	var size := Vector2(_sheet.get_width() / 2.0, _sheet.get_height() / 2.0)
	cut.region = Rect2(Vector2(cell % 2, cell / 2) * size, size)
	texture = cut
