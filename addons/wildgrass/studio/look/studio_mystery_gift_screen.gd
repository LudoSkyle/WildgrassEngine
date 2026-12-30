## The mystery gifts' menu drawn as Studio draws it, on 320 × 240, every
## number read from the reference: the lines in `mystery_gift/win_main`, the
## cursor's two drawings round one, the code looked for in
## `mystery_gift/win_code`. Point `wildgrass/screens/mystery_gift` to its scene.
class_name WgStudioMysteryGiftScreen
extends WgMysteryGiftScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_mystery_gift_parts.gd")

const LINES_AT: Array[Vector2] = [Vector2(43, 77), Vector2(43, 108), Vector2(43, 139)]
const LINE_SIZE := Vector2(234, 25)
const LINE_BOX := Rect2i(0, 1, 232, 21)
const CODE_AT := Vector2(43, 108)
## The code, centred on the screen.
const CODE_BOX := Rect2i(0, 1, 234, 22)
const CURSOR_SHIFT := Vector2(-4, -4)
## Seconds each of the cursor's two drawings shows.
const CURSOR_SECONDS := 0.5
const TEXT_COLOR := 9

var look: WgStudioLookConfig

var _frame: _Frame
var _cursor_picture: TextureRect
var _clock := 0.0


static func _prepare(services: WgServices) -> void:
	_Parts.prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_Parts.add_background(_frame, self)
	_Parts.add_overlay(_frame, self)
	var holder := Control.new()
	holder.name = "List"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	list = ^"List"
	_cursor_picture = _frame.sprite(holder, "", LINES_AT[0] + CURSOR_SHIFT)
	_cursor_picture.name = "Cursor"
	var box := _frame.sprite(self, _Parts.CODE, CODE_AT)
	box.name = "Code"
	_Parts.words(_frame, box, CODE_BOX, TEXT_COLOR, HORIZONTAL_ALIGNMENT_CENTER).name = "Text"
	code_label = ^"Code/Text"
	_frame.add_keys(self, [_Parts.SELECT_KEY, null, null, _Parts.QUIT_KEY])
	super._on_open(args)
	# The cursor over the lines.
	holder.move_child(_cursor_picture, -1)
	_draw_cursor()


func refresh() -> void:
	super.refresh()
	(get_node(^"Code") as CanvasItem).visible = not code.is_empty()
	_Frame.follow_shadow_of(get_node(code_label))
	_frame.set_keys(
		(
			[_Parts.SELECT_KEY, null, null, _Parts.QUIT_KEY]
			if code.is_empty()
			else [null, null, null, null]
		)
	)


func _process(delta: float) -> void:
	if _frame == null:
		return
	_clock += delta
	_frame.advance(delta)
	_draw_cursor()


func _make_line(at: int, text: String) -> Control:
	var line := _frame.sprite(get_node(list), _Parts.LINE, LINES_AT[at])
	line.name = "Line%d" % at
	line.size = LINE_SIZE
	var written := _Parts.words(_frame, line, LINE_BOX, TEXT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	written.name = "Text"
	written.text = text
	_Look.follow_shadow(written)
	return line


## The project's sheet `gift_char`; none without it.
func _code_picture() -> Texture2D:
	var folder := str(ProjectSettings.get_setting("wildgrass/paths/graphics", "res://graphics/"))
	return _Look.read_picture(folder.path_join("characters/%s.png" % _StudioEvents.GIFT_SHEET))


func _show_cursor() -> void:
	_cursor_picture.position = LINES_AT[cursor] + CURSOR_SHIFT


func _draw_cursor() -> void:
	# The second drawing first, as the reference.
	var drawing := 0 if fposmod(_clock, CURSOR_SECONDS * 2) >= CURSOR_SECONDS else 1
	_cursor_picture.texture = _Frame.cell(_frame.picture(_Parts.LINE_CURSOR), drawing, 1, 2)
