## Studio's options screen (feature 27): the engine's options screen drawn as
## the reference draws it, on 320 × 240, every number read from the
## reference's code. The background drifts; the description window on the
## left, the option's name and description in it; a button per option on
## the right, four shown at once, the list scrolling with the cursor; the
## arrow before the chosen one, a pixel to the right every other half
## second; the header `options/frame`; the quit key alone at the bottom.
## Its pictures come from the look's `interface_folder`
## (`WgStudioLookConfig`).
class_name WgStudioOptionsScreen
extends WgOptionsScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The buttons' window: its corner and size; what passes it is cut.
const BUTTONS_AT := Vector2(160, 45)
const BUTTONS_SIZE := Vector2(156, 156)
## A button's left in the window, and the next one's step down.
const BUTTON_X := 19
const BUTTON_STEP := 40
## Buttons shown at once: past them, the list scrolls with the cursor.
const SHOWN := 4
## In a button: the option's name in its box (16 high), color 10; its value
## centred in a box 96 wide (16 high), color 0.
const NAME_AT := Vector2(8, 3)
const VALUE_AT := Vector2(14, 19)
const VALUE_WIDTH := 96
## The description window, and in it the option's name (a box 13 high,
## color 25) and its description (151 wide, a line every 16).
const DESCRIPTION_AT := Vector2(0, 45)
const TITLE_AT := Vector2(3, 19)
const TITLE_HEIGHT := 13
const TEXT_AT := Vector2(3, 37)
const TEXT_WIDTH := 151
## The arrow's top below its button's top: the button's middle less the
## arrow's; a pixel to the right in the second half of every second.
const ARROW_Y := 12
const ARROW_SECONDS := 1.0
## Studio's colors of the texts.
const NAME_COLOR := 10
const VALUE_COLOR := 0
const TITLE_COLOR := 25
const TEXT_COLOR := 0

## The pictures the screen draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"options/description",
	"options/option",
	"options/arrow",
	"options/frame",
]

@export_group("Texts")
## The quit key's word, the only key shown.
@export var key_quit_text := "wg.options.key_quit"

var look: WgStudioLookConfig
## How far the list is scrolled, in game pixels.
var scroll := 0

var _frame: _Frame
var _clock := 0.0
var _list: Control
var _arrow: TextureRect
var _title: Label
var _text: Label


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures as the frame finds them and the colours' palette;
## the first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_build()
	super._on_open(args)


func _process(delta: float) -> void:
	_clock += delta
	_frame.advance(delta)
	if _arrow != null:
		_arrow.position.x = 1 if fposmod(_clock, ARROW_SECONDS) >= ARROW_SECONDS / 2 else 0


## Cancel closes without a sound, as the reference's.
func _on_input(event: InputEvent) -> bool:
	if dialogue != null and dialogue.is_action(event, "cancel"):
		take_quietly()
	return super._on_input(event)


## The button of row `at`, or null.
func button(at: int) -> Control:
	return _list.get_node_or_null(NodePath("Button%d" % at)) as Control if _list != null else null


## Over a row, the cursor there only where the list stays: a list moving
## under the pointer would bring another row under it. The list's edges
## step it (`_Pointer.scroll_at_edges`).
func point_at(at: int) -> void:
	if _scroll_for(at) == scroll:
		super.point_at(at)


## A button per row, made once and written again after.
func _show_rows() -> void:
	for at in maxi(rows.size(), _list.get_child_count() - 1):
		var made := button(at)
		if at >= rows.size():
			if made != null:
				_list.remove_child(made)
				made.queue_free()
			continue
		if made == null:
			made = _make_button(at)
		var name_label := made.get_node(^"Name") as Label
		name_label.text = name_of(rows[at])
		_Look.follow_shadow(name_label)
		_show_value(at)
	_list.move_child(_arrow, -1)


func _show_value(at: int) -> void:
	var made := button(at)
	if made == null:
		return
	var value := made.get_node(^"Value") as Label
	var text := value_text_of(rows[at])
	value.text = text
	value.position.x = _Text.centred_x(VALUE_AT.x, VALUE_WIDTH, _Text.width_of(look, text))
	_Look.follow_shadow(value)


## The arrow before the chosen button, the list scrolled as the reference
## scrolls it, and the option's name and description.
func _show_cursor() -> void:
	scroll = _scroll_for(cursor)
	_list.position.y = -scroll
	_arrow.position.y = BUTTON_STEP * cursor + ARROW_Y
	_arrow.visible = not rows.is_empty()
	var id := selected()
	_title.text = name_of(id) if not rows.is_empty() else ""
	_Look.follow_shadow(_title)
	_text.text = (
		_Text.wrapped(look, description_of(id), TEXT_WIDTH) if not rows.is_empty() else ""
	)
	_Look.follow_shadow(_text)


func _build() -> void:
	_frame.add_background(self)
	var described := _frame.sprite(self, "options/description", DESCRIPTION_AT)
	described.name = "Description"
	_title = _frame.label(
		described, TITLE_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, TITLE_COLOR, "0", false, TITLE_HEIGHT
	)
	_title.name = "Title"
	_text = _frame.label(
		described, TEXT_AT, TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, TEXT_COLOR, "0", true, 16
	)
	_text.name = "Text"
	# Broken into lines by `wrapped`, as the reference breaks them.
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	for copy: Node in _text.get_children():
		(copy as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	_frame.sprite(self, "options/frame", Vector2.ZERO).name = "Header"
	_frame.add_keys(self, [null, null, null, key_quit_text])
	var window := Control.new()
	window.name = "Buttons"
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.clip_contents = true
	window.position = BUTTONS_AT
	window.size = BUTTONS_SIZE
	add_child(window)
	var edge_rows: Array[Control] = [window]
	# Its keys stop at the list's ends.
	_Pointer.scroll_at_edges(self, edge_rows)
	_list = Control.new()
	_list.name = "List"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(_list)
	_arrow = _frame.sprite(_list, "options/arrow", Vector2(0, ARROW_Y))
	_arrow.name = "Arrow"


## How far the list is scrolled with the cursor on row `at`.
func _scroll_for(at: int) -> int:
	return clampi(at - SHOWN / 2 + 1, 0, maxi(rows.size() - SHOWN, 0)) * BUTTON_STEP


func _make_button(at: int) -> Control:
	var made := _frame.sprite(_list, "options/option", Vector2(BUTTON_X, BUTTON_STEP * at))
	made.name = "Button%d" % at
	_Pointer.listen(made, point_at.bind(at), click_on.bind(at))
	_frame.label(made, NAME_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, NAME_COLOR).name = "Name"
	_frame.label(made, VALUE_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, VALUE_COLOR).name = "Value"
	return made
