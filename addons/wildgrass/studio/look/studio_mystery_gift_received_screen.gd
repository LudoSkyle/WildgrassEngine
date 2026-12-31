## The gifts received drawn as Studio draws them: the one under the cursor on
## top, the list sliding a line at a time, faster while a key is held; opened,
## its window unfolds in half a second over what it held, the others pushed
## down. Point `wildgrass/screens/mystery_gift_received` to its scene.
class_name WgStudioMysteryGiftReceivedScreen
extends WgMysteryGiftReceivedScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_mystery_gift_parts.gd")
const _Contents := preload("res://addons/wildgrass/studio/look/studio_mystery_gift_contents.gd")

const LINES_AT := Vector2(19, 41)
const LINE_STEP := 28
const TITLE_BOX := Rect2i(26, 5, 235, 13)
## A window's height and its border's place, folded and unfolded.
const FOLDED := 20.0
const UNFOLDED := 107.0
const BORDER_FOLDED := 17.0
const BORDER_UNFOLDED := 104.0
const UNFOLD_SECONDS := 0.5
## Seconds of a slide of the list: the first ones, then while the key is held.
const SLIDE_SECONDS: Array[float] = [0.25, 0.25, 0.15, 0.15, 0.15, 0.05]
const CONTENTS_AT := Vector2(23, 63)
## What it held shows down to there, from the screen's top.
const CLIP_FOLDED := 61.0
const CLIP_UNFOLDED := 148.0
const ARROW_AT := Vector2(3, 46)
const BAR_AT := Vector2(310, 38)
const BAR_LENGTH := 153
const NONE_AT := Vector2(43, 108)
const NONE_BOX := Rect2i(10, 4, 214, 15)
const TITLE_COLOR := 10
const NONE_COLOR := 9

var look: WgStudioLookConfig

var _frame: _Frame
var _arrow: TextureRect
var _bar: TextureRect
var _clip: Control
var _clock := 0.0
## How far the gift on top is unfolded, 0 to 1.
var _unfolded := 0.0
## The line that comes in at the bottom, or goes there, as the list slides.
var _extra: Control
## The slide under way: its way (0: none), and how far, 0 to 1.
var _slide := 0
var _slid := 0.0
## Slides in a row with the key held.
var _held := 0


static func _prepare(services: WgServices) -> void:
	_Parts.prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_Parts.add_background(_frame, self)
	var lines := Control.new()
	lines.name = "List"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	list = ^"List"
	var nothing := _frame.sprite(self, _Parts.LINE, NONE_AT)
	nothing.name = "None"
	nothing.visible = false
	var said := _Parts.words(_frame, nothing, NONE_BOX, NONE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	said.name = "Text"
	none = ^"None/Text"
	_Parts.add_overlay(_frame, self)
	_bar = _Parts.add_bar(_frame, self, _Parts.LIST_BAR, BAR_AT)
	_arrow = _frame.sprite(self, _Parts.ARROW, ARROW_AT)
	_arrow.name = "Arrow"
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.size = Vector2(320, CLIP_FOLDED)
	add_child(_clip)
	var held := _Contents.new()
	held.name = "Contents"
	held.frame = _frame
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held.position = CONTENTS_AT
	_clip.add_child(held)
	contents = ^"Clip/Contents"
	_frame.add_keys(self, [_Parts.SELECT_KEY, null, null, _Parts.QUIT_KEY])
	_extra = _make_line(SHOWN)
	super._on_open(args)
	nothing.visible = gifts.is_empty()
	_arrow.visible = not gifts.is_empty()
	_bar.visible = gifts.size() > 1


func refresh() -> void:
	super.refresh()
	# Every line shows: those under the gift open are pushed down.
	for slot in _rows.size():
		_rows[slot].visible = cursor + slot < gifts.size()
		_rows[slot].modulate = Color.WHITE
	_frame.set_keys(
		(
			[null, null, null, _Parts.CANCEL_KEY]
			if is_unfolded
			else [_Parts.SELECT_KEY if not gifts.is_empty() else null, null, null, _Parts.QUIT_KEY]
		)
	)
	_place()


func _process(delta: float) -> void:
	if _frame == null:
		return
	_clock += delta
	_frame.advance(delta)
	_arrow.position.x = ARROW_AT.x - _Parts.swing(_clock)
	var goal := 1.0 if is_unfolded else 0.0
	if not is_equal_approx(_unfolded, goal):
		_unfolded = move_toward(_unfolded, goal, delta / UNFOLD_SECONDS)
		_place()
	if _slide != 0:
		_slid += delta / SLIDE_SECONDS[mini(_held, SLIDE_SECONDS.size() - 1)]
		if _slid >= 1.0:
			_slide = 0
		_place()


func _on_input(event: InputEvent) -> bool:
	if not _is_moving() and event.is_pressed():
		_held = _held + 1 if event.has_meta(&"repeat") else 0
	return super._on_input(event)


func _is_moving() -> bool:
	return _slide != 0 or not is_equal_approx(_unfolded, 1.0 if is_unfolded else 0.0)


## The list slides a line; further, at once.
func _move(direction: int) -> void:
	var before := cursor
	super._move(direction)
	if absi(cursor - before) != 1:
		return
	_slide = cursor - before
	_slid = 0.0
	_place()


## Places the lines, the window unfolding and the scroll bar as they are now.
func _place() -> void:
	var unfolding := smoothstep(0.0, 1.0, _unfolded)
	var left := 1.0 - smoothstep(0.0, 1.0, _slid) if _slide != 0 else 0.0
	for slot in _rows.size():
		_place_line(_rows[slot], slot, slot + _slide * left, unfolding)
	# Going down, the gift left goes off the top; going up, the last one the
	# bottom.
	var gone := -1 if _slide > 0 else SHOWN
	var at := cursor + gone
	_extra.visible = _slide != 0 and at >= 0 and at < gifts.size()
	if _extra.visible:
		_write(_extra.get_node(^"Title") as Label, WgMysteryGift.title_in(gifts[at]["title"]))
		_place_line(_extra, gone, gone + _slide * left, 0.0)
		_extra.modulate.a = left
	# The one coming in shows as it comes.
	if not _rows.is_empty():
		for slot in _rows.size():
			_rows[slot].modulate.a = 1.0
		if _slide != 0:
			_rows[SHOWN - 1 if _slide > 0 else 0].modulate.a = 1.0 - left
	_contents().visible = _unfolded > 0.0
	_clip.size.y = lerpf(CLIP_FOLDED, CLIP_UNFOLDED, unfolding)
	_Parts.set_bar(_bar, cursor, gifts.size(), BAR_LENGTH)


func _place_line(line: Control, slot: int, place: float, unfolding: float) -> void:
	line.position = LINES_AT + Vector2(0, roundf(LINE_STEP * place))
	var is_top := slot == 0
	if slot > 0:
		line.position.y += roundf((UNFOLDED - FOLDED) * unfolding)
	line.size.y = roundf(lerpf(FOLDED, UNFOLDED, unfolding)) if is_top else FOLDED
	(line.get_node(^"Window") as Control).size.y = line.size.y
	(line.get_node(^"Border") as Control).position.y = (
		roundf(lerpf(BORDER_FOLDED, BORDER_UNFOLDED, unfolding)) if is_top else BORDER_FOLDED
	)


func _make_line(slot: int) -> Control:
	var line := Control.new()
	line.name = "Line%d" % slot
	get_node(list).add_child(line)
	# The window's top, cut to its height.
	var window := Control.new()
	window.name = "Window"
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(window)
	var picture := _frame.sprite(window, _Parts.CONTENT, Vector2.ZERO)
	window.size = Vector2(picture.size.x, FOLDED)
	line.size = window.size
	_frame.sprite(line, _Parts.BORDER, Vector2(0, BORDER_FOLDED)).name = "Border"
	_Parts.words(_frame, line, TITLE_BOX, TITLE_COLOR).name = "Title"
	if slot == SHOWN:
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _line_label(slot: int) -> Label:
	return _rows[slot].get_node(^"Title") as Label


func _write(written: Label, text: String) -> void:
	super._write(written, text)
	_Look.follow_shadow(written)
