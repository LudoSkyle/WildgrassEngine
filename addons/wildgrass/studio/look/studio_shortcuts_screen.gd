## Studio's shortcuts screen (feature 27): the engine's shortcuts
## (`WgShortcutsScreen`, feature 8) drawn as the reference draws them, on
## 320 × 240, every number read from the reference's code. The map behind
## blurred as the pause menu's; a `shop/button_list` row per key, centred,
## up the highest, each 38 pixels above the next, the last 28 above the
## bottom's 2: the item's icon at (3, 2), its name centred in (37, 8), 92
## wide, in colour 10, its count `ｘN` right in (130, 8), 38 wide, the key's
## picture at (168, 9); a key with no item says `empty_text` (Studio's
## item 0, `None`), without icon or count. The quit key alone at the
## bottom. A click on a row uses its item, on the quit key closes.
class_name WgStudioShortcutsScreen
extends WgShortcutsScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _BlurShader := preload("res://addons/wildgrass/studio/look/studio_blur.gdshader")

## A row's picture, its height and the room under it; the lowest row's
## bottom above the screen's.
const ROW := "shop/button_list"
const ROW_STEP := 38
const BOTTOM_ROOM := 28
## In a row: the icon's corner; the name's box and its colour; the count's
## box and its colour; the key's picture.
const ICON_AT := Vector2(3, 2)
const NAME_AT := Vector3i(37, 8, 92)
const NAME_HEIGHT := 18
const NAME_COLOR := 10
const COUNT_AT := Vector3i(130, 8, 38)
const COUNT_COLOR := 0
const KEY_AT := Vector2(168, 9)
## The keys' cells in `pokedex/key_short`, from the top row.
const KEY_CELLS: Array[int] = [_Frame.KEY_UP, _Frame.KEY_LEFT, _Frame.KEY_DOWN, _Frame.KEY_RIGHT]

## The pictures the screen draws, read as the game starts.
const PICTURES: Array[String] = [
	ROW,
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
]

@export_group("Studio texts")
## The quit key's word.
@export var key_quit_text := "wg.bag.key_quit"

var look: WgStudioLookConfig

var _frame: _Frame


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures and the colours' palette; the first opening then
## reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture_name: String in PICTURES:
		_Frame.find_picture(look_config, picture_name, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	var behind := ColorRect.new()
	behind.name = "Behind"
	behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur := ShaderMaterial.new()
	blur.shader = _BlurShader
	blur.set_shader_parameter(&"game_size", Vector2(320, 240))
	behind.material = blur
	add_child(behind)
	var holder := Control.new()
	holder.name = "Rows"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	rows = ^"Rows"
	var keys := _frame.picture("pokedex/key_short")
	for at in KEY_CELLS.size():
		var row := _frame.sprite(holder, ROW, Vector2.ZERO)
		row.name = String(WgBagService.KEYS[at]).capitalize()
		row.position = Vector2(
			(320 - row.size.x) / 2, 240 - (row.size.y + 2) * (KEY_CELLS.size() - at) - BOTTOM_ROOM
		)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(_on_row_input.bind(WgBagService.KEYS[at]))
		var icon := _frame.sprite(row, "", ICON_AT)
		icon.name = "Icon"
		var written := _frame.label(
			row,
			Vector2(NAME_AT.x, NAME_AT.y),
			NAME_AT.z,
			HORIZONTAL_ALIGNMENT_CENTER,
			NAME_COLOR,
			"0",
			false,
			NAME_HEIGHT
		)
		written.name = "Name"
		var count := _frame.label(
			row,
			Vector2(COUNT_AT.x, COUNT_AT.y),
			COUNT_AT.z,
			HORIZONTAL_ALIGNMENT_RIGHT,
			COUNT_COLOR,
			"0",
			false,
			_Frame.LINE
		)
		count.name = "Count"
		var key := _frame.sprite(row, "", KEY_AT)
		key.name = "Key"
		key.texture = _Frame.cell(keys, KEY_CELLS[at], 10, 5)
		if key.texture != null:
			key.size = key.texture.get_size()
	_frame.add_keys(self, [null, null, null, key_quit_text])
	var quit := get_node(^"Keys/Key3") as Control
	quit.mouse_filter = Control.MOUSE_FILTER_STOP
	quit.gui_input.connect(_on_quit_input)
	super._on_open(args)


## Shows each key's item as the reference: its icon, its name, `ｘ` and
## the count held in the font's figures, any item registered.
func refresh() -> void:
	var box := get_node_or_null(rows)
	if box == null or bag == null:
		return
	for key in WgBagService.KEYS:
		var row := box.get_node_or_null(String(key).capitalize())
		if row == null:
			continue
		var id := bag.on_key(key)
		var item := bag.item(id) if not id.is_empty() else null
		(row.get_node(^"Icon") as TextureRect).texture = item.icon if item != null else null
		var written := row.get_node(^"Name") as Label
		written.text = texts.label(item.name if item != null else empty_text)
		_Look.follow_shadow(written)
		var count := row.get_node(^"Count") as Label
		count.text = "ｘ" + _Frame.figures(bag.count(id)) if item != null else ""
		_Look.follow_shadow(count)


## A click on a row uses its key's item, as the reference's.
func _on_row_input(event: InputEvent, key: StringName) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not _busy:
		_use(key)


## A click released on the quit key closes the screen, as the reference's.
func _on_quit_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var quit := get_node(^"Keys/Key3") as Control
	if (
		click != null
		and not click.pressed
		and click.button_index == MOUSE_BUTTON_LEFT
		and Rect2(Vector2.ZERO, quit.size).has_point(click.position)
	):
		close()
