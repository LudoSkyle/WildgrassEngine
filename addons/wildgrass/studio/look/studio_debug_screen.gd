## Studio's debug screen: the engine's debug tools (`WgDebugScreen`) drawn
## as Studio's screens. The drifting background; a band across the top with
## the page's title; the lines in a window of the player's message frame,
## `ROWS` of `ROW` pixels at a time, following the cursor, Studio's cursor
## beside the chosen one; the keys at the bottom: confirm, cancel. Point
## `wildgrass/screens/debug` to its scene.
class_name WgStudioDebugScreen
extends WgDebugScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## A line's height, and the lines the window shows at a time.
const ROW := 16
const ROWS := 10
## The title's place in the band, and its colour in Studio's palette.
const TITLE_AT := Vector2(10, 4)
const TITLE_COLOR := 9

@export_group("Nodes")
## The window around the lines.
@export var window: NodePath = ^"Window"
## The `TextureRect` of the cursor, in the window.
@export var pointer: NodePath = ^"Window/Cursor"

@export_group("Studio texts")
## The keys' words: confirm, cancel.
@export var key_choose_text := "wg.party.key_confirm"
@export var key_back_text := "wg.party.key_cancel"

var look: WgStudioLookConfig
## The first line the window shows.
var top := 0

var _frame: _Frame
## A line's top in its row, as Studio places a text in its box.
var _line_top := 0.0


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_frame.add_background(self)
	_frame.add_keys(self, [key_choose_text, null, null, key_back_text])
	var panel := get_node(window) as Panel
	var box := _Look.window(look, skin_name())
	if box != null:
		panel.add_theme_stylebox_override(&"panel", box)
	# The title in the band, as Studio's screens write theirs.
	var heading := _frame.label(
		get_node(^"Band"), TITLE_AT, 300, HORIZONTAL_ALIGNMENT_LEFT, TITLE_COLOR
	)
	heading.name = "Title"
	var arrow := get_node(pointer) as TextureRect
	arrow.texture = _Look.skin(look, "cursor")
	if arrow.texture != null:
		arrow.size = arrow.texture.get_size()
	super._on_open(args)


func _process(delta: float) -> void:
	_frame.advance(delta)


## The skin of its window: the message frame the player picked, else the
## look's first.
func skin_name() -> String:
	var talk: WgDialogueService = services.dialogue if services != null else null
	if talk != null and not talk.style.is_empty():
		return talk.style
	var first: Variant = look.frames[0] if not look.frames.is_empty() else {}
	return str((first as Dictionary).get("skin", "message")) if first is Dictionary else "message"


func refresh() -> void:
	super.refresh()
	var heading := get_node_or_null(title) as Label
	if heading != null:
		_Look.follow_shadow(heading)


## A line of Studio's text per line shown, in the window's list.
func _draw_lines() -> void:
	var box := get_node(list) as Control
	for line in _buttons:
		if line.get_parent() != null:
			line.get_parent().remove_child(line)
		line.queue_free()
	_buttons.clear()
	for shown in _shown:
		var line := _frame.label(
			box, Vector2.ZERO, int(box.size.x), HORIZONTAL_ALIGNMENT_LEFT, 0, "0", false, ROW
		)
		line.text = debug.label_of(shown, texts)
		_Look.follow_shadow(line)
		_line_top = line.position.y
		_buttons.append(line)


## The window follows the cursor, kept where it was while the cursor is in
## it and never past the last line: the lines from `top` shown, the cursor
## beside its own.
func _show_cursor() -> void:
	top = clampi(top, cursor - ROWS + 1, cursor)
	top = clampi(top, 0, maxi(_buttons.size() - ROWS, 0))
	for index in _buttons.size():
		var row := index - top
		_buttons[index].visible = row >= 0 and row < ROWS
		_buttons[index].position.y = _line_top + ROW * row
	var arrow := get_node(pointer) as Control
	var lines := get_node(list) as Control
	arrow.visible = not _buttons.is_empty()
	arrow.position.y = lines.position.y + ROW * (cursor - top) + floorf((ROW - arrow.size.y) / 2.0)
