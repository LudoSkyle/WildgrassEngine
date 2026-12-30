## A gift opening drawn as Studio draws it: `mystery_gift/anim_gift`'s five
## drawings falling on `mystery_gift/anim_ground`, then its window with what it
## held. Point `wildgrass/screens/mystery_gift_opening` to its scene.
class_name WgStudioMysteryGiftOpeningScreen
extends WgMysteryGiftOpeningScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_mystery_gift_parts.gd")
const _Contents := preload("res://addons/wildgrass/studio/look/studio_mystery_gift_contents.gd")

const GROUND_AT := Vector2(96, 140)
const GROUND_ALPHA := 160.0 / 255.0
const GIFT_X := 112.0
const SUMMARY_AT := Vector2(20, 62)
const BORDER_AT := Vector2(0, 104)
const TITLE_BOX := Rect2i(26, 5, 235, 13)
## From the window's corner.
const CONTENTS_AT := Vector2(4, 24)
const TITLE_COLOR := 10

var look: WgStudioLookConfig

var _frame: _Frame


static func _prepare(services: WgServices) -> void:
	_Parts.prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_Parts.add_background(_frame, self)
	var moving := Control.new()
	moving.name = "Animation"
	moving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moving)
	var ground := _frame.sprite(moving, _Parts.GROUND, GROUND_AT)
	ground.name = "Ground"
	ground.modulate.a = GROUND_ALPHA
	_frame.sprite(moving, "", Vector2(GIFT_X, fall_from)).name = "Gift"
	var shown := Control.new()
	shown.name = "Summary"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shown)
	_Parts.add_overlay(_frame, shown)
	var window := _frame.sprite(shown, _Parts.CONTENT, SUMMARY_AT)
	window.name = "Window"
	_frame.sprite(window, _Parts.BORDER, BORDER_AT).name = "Border"
	_Parts.words(_frame, window, TITLE_BOX, TITLE_COLOR).name = "Title"
	title = ^"Summary/Window/Title"
	var held := _Contents.new()
	held.name = "Contents"
	held.frame = _frame
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held.position = CONTENTS_AT
	window.add_child(held)
	contents = ^"Summary/Window/Contents"
	var bright := ColorRect.new()
	bright.name = "White"
	bright.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bright.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bright)
	super._on_open(args)
	# Over the part that takes a click for confirm: the key button's own.
	_frame.add_keys(self, [null, null, null, _Parts.QUIT_KEY])
	(get_node(^"Keys") as CanvasItem).visible = false


func _process(delta: float) -> void:
	if _frame != null:
		_frame.advance(delta)
	super._process(delta)


func _show_summary() -> void:
	(get_node(^"Keys") as CanvasItem).visible = true
	super._show_summary()


func _draw_gift(drawing: int) -> void:
	var shown := get_node(gift_picture) as TextureRect
	shown.texture = _Frame.cell(_frame.picture(_Parts.GIFT), drawing, 1, DRAWINGS)
	if shown.texture != null:
		shown.size = shown.texture.get_size()


func _write(written: Label, text: String) -> void:
	super._write(written, text)
	_Look.follow_shadow(written)
