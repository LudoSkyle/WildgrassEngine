## Studio's column menu: the engine's pause menu (`WgMenuScreen`) as an
## older game draws it, with Studio's pictures. A column of the entries
## shown in a `WIDTH` window of the player's message frame, flush with the
## top right corner, `ROW` pixels a line and `MARGIN` above and below,
## fitting the entries; Studio's cursor at the start of the chosen line.
## Each opening starts on the first entry; up and down go round, confirm
## runs the entry, cancel closes. A game picks it in the options
## (`menu_style`, the `options` config's `menu_styles`).
class_name WgStudioColumnMenuScreen
extends WgMenuScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The window's width, a line's height, the room above and below the lines.
const WIDTH := 96
const ROW := 16
const MARGIN := 8
## The entries' left in the window, as its scene places them; the cursor
## stands at 6, its ink 3 pixels in, at 9 as the older game's arrow.
const TEXT_X := 18

@export_group("Nodes")
## The window around the lines.
@export var window: NodePath = ^"Menu"
## The `TextureRect` of the cursor.
@export var cursor: NodePath = ^"Menu/Cursor"

var look: WgStudioLookConfig

var _frame: _Frame


static func _prepare(services: WgServices) -> void:
	var look := _Look.config_of(services.config)
	_Look.text_theme(look)
	_Look.skin(look, "cursor")


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	var panel := get_node(window) as Panel
	var box := _Look.window(look, skin_name())
	if box != null:
		panel.add_theme_stylebox_override(&"panel", box)
	var arrow := get_node(cursor) as TextureRect
	arrow.texture = _Look.skin(look, "cursor")
	if arrow.texture != null:
		arrow.size = arrow.texture.get_size()
	# Each opening starts on the first entry.
	var menu_service: WgMenuService = services.menu
	if menu_service != null and not menu_service.shown().is_empty():
		menu_service.cursor = menu_service.shown()[0]["id"]
	super._on_open(args)


## The skin of its window: the message frame the player picked, else the
## look's first.
func skin_name() -> String:
	var talk: WgDialogueService = services.dialogue if services != null else null
	if talk != null and not talk.style.is_empty():
		return talk.style
	var first: Variant = look.frames[0] if not look.frames.is_empty() else {}
	return str((first as Dictionary).get("skin", "message")) if first is Dictionary else "message"


## Up and down alone go again, held.
func _repeats(key: String) -> bool:
	return key == "up" or key == "down"


## A line per entry shown, the window fitting them.
func _build() -> void:
	var entries := get_node(list) as Control
	for line in _buttons:
		if line.get_parent() != null:
			line.get_parent().remove_child(line)
		line.queue_free()
	_buttons.clear()
	for entry in _shown:
		var line := _frame.label(
			entries,
			Vector2(0, ROW * _buttons.size()),
			WIDTH - TEXT_X,
			HORIZONTAL_ALIGNMENT_LEFT,
			0,
			"0",
			false,
			ROW
		)
		line.text = texts.label(entry["text"])
		_Look.follow_shadow(line)
		_listen(line, _buttons.size())
		_buttons.append(line)
	entries.size = Vector2(WIDTH - TEXT_X, ROW * _shown.size())
	var panel := get_node(window) as Control
	panel.offset_left = -WIDTH
	panel.offset_bottom = MARGIN * 2 + ROW * _shown.size()


func _retext() -> void:
	for index in _buttons.size():
		var line := _buttons[index] as Label
		if line != null:
			line.text = texts.label(_shown[index]["text"])
			_Look.follow_shadow(line)


func _show_cursor() -> void:
	var arrow := get_node(cursor) as Control
	arrow.visible = _cursor() >= 0
	arrow.position.y = MARGIN + ROW * maxi(_cursor(), 0) + floorf((ROW - arrow.size.y) / 2.0)
