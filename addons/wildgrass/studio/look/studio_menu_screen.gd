## Studio's pause menu (feature 27, step 2): the engine's menu drawn as
## Studio draws it. A button per entry against the right edge, its icon
## rocking while chosen, the map blurred beneath; the buttons slide in and
## out with the blur. Its look comes from the `look` config
## (`WgStudioLookConfig`).
class_name WgStudioMenuScreen
extends WgMenuScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _BlurShader := preload("res://addons/wildgrass/studio/look/studio_blur.gdshader")

## The first button's place, and the next ones' step down.
const FIRST_BUTTON := Vector2i(192, 16)
const BUTTON_STEP := 24
## The chosen button stands this far to the left.
const CHOSEN_SHIFT := -6
## The buttons slide this far to the right, and back, in this time.
const SLIDE := 150
const SLIDE_SECONDS := 0.25
## The icon's cell in `menu_icons.png`, where it stands in its button, and
## the point it turns about: on the window's pixels, as Studio turns it.
const ICON_CELL := Vector2i(23, 22)
const ICON_AT := Vector2i(12, 0)
const ICON_PIVOT := Vector2i(11, 11)
## The chosen icon swings from SWING degrees to -SWING and back, in this
## time; counter-clockwise first.
const SWING := 15.0
const SWING_SECONDS := 1.0
## The text's left, and its top: a capital then stands 7 pixels below the
## button's top, as on Studio's screen.
const TEXT_X := 40
const TEXT_Y := 6

## Emitted when a slide ends.
signal slid

var look: WgStudioLookConfig
## The buttons' offset to the right, in game pixels: 0 in place, SLIDE out.
var offset := SLIDE
## The blur's opacity, 0 to 1.
var blur := 0.0
## The chosen entry's index, marked once the buttons are in place; -1 none.
var chosen := -1
## Seconds since the chosen icon started swinging.
var swing_time := 0.0

var _trainer: Object
var _background: Texture2D
var _icons: Texture2D
var _blur_rect: ColorRect
var _row: Control
var _marked := false
## The slide under way: `from`, `to`, `blur_from`, `blur_to`, `elapsed`,
## `started`.
var _slide := {}
var _sliding := false


## Builds Studio's look as the game starts (foundation: Screens): the
## text's theme and fonts, the buttons and the icons.
static func _prepare(services: Object) -> void:
	var look := _Look.config_of(services.get(&"config"))
	_Look.text_theme(look)
	_Look.picture(look, look.interface_folder, "menu_button")
	_Look.picture(look, look.interface_folder, "menu_icons")


func _on_open(args: Dictionary) -> void:
	_trainer = _service(args, &"trainer")
	var registry: Variant = _service(args, &"config")
	if registry == null:
		var talk: Variant = _service(args, &"dialogue")
		registry = talk.get(&"_config") if talk is Object and talk != null else null
	look = _Look.config_of(registry)
	theme = _Look.text_theme(look)
	_background = _Look.picture(look, look.interface_folder, "menu_button")
	_icons = _Look.picture(look, look.interface_folder, "menu_icons")
	_blur_rect = ColorRect.new()
	_blur_rect.name = "Blur"
	_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur_material := ShaderMaterial.new()
	blur_material.shader = _BlurShader
	_blur_rect.material = blur_material
	add_child(_blur_rect)
	_row = Control.new()
	_row.name = "Buttons"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_show_state()
	super._on_open(args)


## Studio's cancel plays no sound.
func _on_input(event: InputEvent) -> bool:
	if not _busy and dialogue != null and dialogue.is_action(event, "cancel"):
		take_quietly()
	return super._on_input(event)


func _process(delta: float) -> void:
	if not _slide.is_empty():
		# A slide starts on the first frame that shows it, as the
		# reference's: the time spent opening the screen does not count.
		if _slide["started"]:
			_slide["elapsed"] += delta
		_slide["started"] = true
		var done: bool = _slide["elapsed"] >= SLIDE_SECONDS
		var progress := 1.0 if done else float(_slide["elapsed"]) / SLIDE_SECONDS
		offset = slide_offset(_slide["from"], _slide["to"], progress)
		blur = lerpf(_slide["blur_from"], _slide["blur_to"], progress)
		if done:
			_slide = {}
	if chosen >= 0:
		swing_time += delta
	_show_state()
	if _slide.is_empty() and _sliding:
		_sliding = false
		slid.emit()


## The offset `progress` (0 to 1) into a slide from `from` to `to`, on whole
## pixels as Studio truncates them.
static func slide_offset(from: int, to: int, progress: float) -> int:
	return int(from + (to - from) * progress)


## The chosen icon's angle `seconds` into its swing: 15° to -15° in half a
## second, back in the other half.
static func swing_angle(seconds: float) -> float:
	var phase := fposmod(seconds, SWING_SECONDS) / SWING_SECONDS
	if phase < 0.5:
		return SWING - 2.0 * SWING * (phase / 0.5)
	return -SWING + 2.0 * SWING * ((phase - 0.5) / 0.5)


## The row of `menu_icons.png` entry `id` shows; -1 for none.
func icon_row(id: StringName) -> int:
	if id == &"bag" and _trainer != null and bool(_trainer.get(&"girl")):
		return look.menu_girl_bag
	return int(look.menu_icons.get(String(id), -1))


## Slides in with the blur, then marks the chosen entry.
func _appear() -> void:
	await _slide_to(0, 1.0)
	_mark(true)


## Unmarks the chosen entry, then slides out with the blur.
func _leave() -> void:
	_mark(false)
	await _slide_to(SLIDE, 0.0)


func _hide_for_entry() -> void:
	await _leave()
	visible = false


## Back from an entry's screen: the chosen entry marked at once, the buttons
## sliding in.
func _show_after_entry() -> void:
	visible = true
	_mark(true)
	await _slide_to(0, 1.0)


func _slide_to(to: int, blur_to: float) -> void:
	_slide = {"from": offset, "to": to, "blur_from": blur, "blur_to": blur_to, "elapsed": 0.0, "started": false}
	_sliding = true
	await slid


func _mark(on: bool) -> void:
	_marked = on
	_show_cursor()


## A button per entry: Studio's picture, its icon, its text.
func _build() -> void:
	if _row == null:
		return
	for button in _buttons:
		button.queue_free()
		if button.get_parent() != null:
			button.get_parent().remove_child(button)
	_buttons.clear()
	for entry in _shown:
		var button := Control.new()
		button.name = "Button%d" % _buttons.size()
		button.size = Vector2(126, 23)
		if _background != null:
			button.size = _background.get_size()
			var picture := TextureRect.new()
			picture.name = "Picture"
			picture.texture = _background
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(picture)
		var row := icon_row(entry["id"])
		if row >= 0 and _icons != null:
			button.add_child(_icon(row))
		var text := _Look.shadowed_label(_text_of(entry), look)
		text.name = "Text"
		text.position = Vector2(TEXT_X, TEXT_Y)
		button.add_child(text)
		_listen(button, _buttons.size())
		_buttons.append(button)
		_row.add_child(button)


## The trainer card's text is the player's name.
func _buttons_in_place() -> bool:
	return _buttons[0].get_parent() == _row


func _retext() -> void:
	for index in _buttons.size():
		var text := _buttons[index].get_node_or_null(^"Text") as Label
		if text != null:
			text.text = _text_of(_shown[index])
			_Look.follow_shadow(text)


func _text_of(entry: Dictionary) -> String:
	if entry["id"] == &"trainer_card" and _trainer != null:
		return str(_trainer.get(&"name"))
	return texts.label(entry["text"])


func _icon(row: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cell := AtlasTexture.new()
	cell.atlas = _icons
	cell.region = Rect2(Vector2(0, row * ICON_CELL.y), ICON_CELL)
	icon.texture = cell
	icon.position = Vector2(ICON_AT)
	icon.size = Vector2(ICON_CELL)
	icon.pivot_offset = Vector2(ICON_PIVOT)
	icon.set_meta(&"row", row)
	return icon


## The chosen entry follows the cursor once marked; a new one swings anew.
func _show_cursor() -> void:
	var now := _cursor() if _marked else -1
	if now != chosen:
		swing_time = 0.0
	chosen = now
	_show_state()


## Every button where it stands, each icon's cell and angle, the blur.
func _show_state() -> void:
	if _blur_rect != null:
		_blur_rect.color = Color(1, 1, 1, floorf(blur * 255.0) / 255.0)
		(_blur_rect.material as ShaderMaterial).set_shader_parameter(&"game_size", size)
	for index in _buttons.size():
		var button := _buttons[index]
		var is_chosen := index == chosen
		button.position = Vector2(FIRST_BUTTON.x + offset + (CHOSEN_SHIFT if is_chosen else 0), FIRST_BUTTON.y + index * BUTTON_STEP)
		var icon := button.get_node_or_null(^"Icon") as TextureRect
		if icon != null:
			(icon.texture as AtlasTexture).region.position = Vector2((1 if is_chosen else 0) * ICON_CELL.x, int(icon.get_meta(&"row")) * ICON_CELL.y)
			# Counter-clockwise for a positive angle; Godot's turns clockwise.
			icon.rotation_degrees = -swing_angle(swing_time) if is_chosen else 0.0
