## The gifts to choose from drawn as Studio draws them: six lines in
## `mystery_gift/win_result`, the arrow swinging at the chosen one, the scroll
## bar on the right. Point `wildgrass/screens/mystery_gift_online` to its scene.
class_name WgStudioMysteryGiftOnlineScreen
extends WgMysteryGiftOnlineScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_mystery_gift_parts.gd")

const PANEL_AT := Vector2(21, 50)
const TITLE_BOX := Rect2i(10, 5, 256, 14)
const LINES_AT := Vector2i(15, 25)
const LINE_STEP := 19
const LINE_SIZE := Vector2i(250, 14)
## The arrow, from the panel's corner.
const ARROW_AT := Vector2(-2, 25)
const BAR_AT := Vector2(265, 23)
const BAR_LENGTH := 96
const TEXT_COLOR := 9

var look: WgStudioLookConfig

var _frame: _Frame
var _arrow: TextureRect
var _bar: TextureRect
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
	var window := _frame.sprite(self, _Parts.RESULT, PANEL_AT)
	window.name = "Panel"
	var said := _Parts.words(_frame, window, TITLE_BOX, TEXT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	said.name = "Title"
	title = ^"Panel/Title"
	list = ^"Panel"
	_bar = _Parts.add_bar(_frame, window, _Parts.RESULT_BAR, BAR_AT)
	_arrow = _frame.sprite(window, _Parts.ARROW, ARROW_AT)
	_arrow.name = "Arrow"
	_frame.add_keys(self, [_Parts.SELECT_KEY, null, null, _Parts.QUIT_KEY])
	super._on_open(args)


func _process(delta: float) -> void:
	if _frame == null:
		return
	_clock += delta
	_frame.advance(delta)
	_arrow.position.x = ARROW_AT.x + _Parts.swing(_clock)


func _make_line(slot: int) -> Control:
	# A line's whole height takes the pointer, its text in the middle.
	var line := Control.new()
	line.name = "Line%d" % slot
	line.position = Vector2(LINES_AT + Vector2i(0, slot * LINE_STEP))
	line.size = Vector2(LINE_SIZE.x, LINE_STEP)
	line.clip_contents = true
	get_node(list).add_child(line)
	_Parts.words(_frame, line, Rect2i(Vector2i.ZERO, LINE_SIZE), TEXT_COLOR).name = "Text"
	return line


func _line_label(slot: int) -> Label:
	return _rows[slot].get_node(^"Text") as Label


func _show_cursor() -> void:
	_arrow.position.y = ARROW_AT.y + (cursor - offset) * LINE_STEP
	_Parts.set_bar(_bar, cursor, gifts.size(), BAR_LENGTH)


func _write(written: Label, text: String) -> void:
	super._write(written, text)
	_Look.follow_shadow(written)
