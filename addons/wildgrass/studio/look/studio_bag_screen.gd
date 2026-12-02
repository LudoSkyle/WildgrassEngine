## Studio's bag (feature 27, step 3): the engine's bag screen drawn as the
## reference draws it, on 320 × 240. The background drifts; the pockets'
## bar, the pocket's name, the bag's drawing, which shakes as a pocket turns;
## a list of nine buttons sliding a line at a time, the cursor's line the
## third; an arrow; a scroll bar; the item's compact or wide info (the bag's
## `info`); the screen shaded but the line and the info while asking; the
## search bar; the top overlay and the key buttons at the bottom. It asks
## its questions as the reference: the question on the bottom line, the
## choices in button windows against the right. Its pictures come from the
## look's `interface_folder` (`WgStudioLookConfig`).
class_name WgStudioBagScreen
extends WgBagScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## Each pocket's cell in `bag/pockets_*.png` and drawing in `bag/bag.png`.
const POCKET_CELLS: Dictionary[StringName, int] = {
	&"items": 0, &"balls": 1, &"medicine": 2, &"tms": 3, &"key_items": 4, &"berries": 5, &"letters": 6, &"favourites": 7,
}
const POCKET_STEP := 20
const POCKET_Y := 198
const POCKET_SHOWN_Y := 192
## The list: its buttons, where the first stands, a line's height; the
## cursor's line is the third, a little to the left.
const SLOTS := 9
const CURSOR_SLOT := 2
const LIST_X := 191
const CURSOR_X := 183
const LIST_Y := 18
const LINE := 25
## A line's slide, in frames.
const SLIDE_FRAMES := 3
## The bag's drawing: its centre, and its x a frame as a pocket turns.
const BAG_AT := Vector2(71, 103)
const SHAKE: Array[int] = [71, 70, 69, 70, 70, 72, 73, 71]
const ARROW_AT := Vector2(166, 72)
## Half a second at x 166, half a second at 165.
const ARROW_SECONDS := 0.5
## The background drifts this far, right and down, in this time.
const DRIFT := 16
const DRIFT_SECONDS := 0.5
const SCROLL_AT := Vector2(309, 36)
const SCROLL_LENGTH := 160
## Text stands this much above its box, as Studio writes it.
const TEXT_RISE := 2
const FRAME := 1.0 / 60.0
## The choices' frame (`team/select_button`): its middle, and its contents'
## margins, as the reference cuts it; its right edge and its rows' bottom.
const CHOICE_BUILDER: Array[int] = [11, 3, 100, 16, 12, 3, 12, 3]
const CHOICES_RIGHT := 306
const CHOICES_BOTTOM := 200
const CHOICE_LINE := 16
## Added to the widest choice: the contents' margins, the cursor's room.
const CHOICE_ROOM := 36

## Emitted with the choice taken (or the cancel key's answer).
signal chosen(picked: int)

@export_group("Texts")
## The key buttons' words: the confirm key's in the `menu` mode and in the
## `hold` mode, the info key's, the sort key's, the cancel key's in each.
@export var key_action_text := "wg.bag.key_action"
@export var key_give_text := "wg.bag.key_give"
@export var key_info_text := "wg.bag.key_info"
@export var key_sort_text := "wg.bag.key_sort"
@export var key_quit_text := "wg.bag.key_quit"
@export var key_cancel_text := "wg.bag.key_cancel"

var look: WgStudioLookConfig
## The frame of the shake under way, -1 at rest.
var shake_frame := -1
## The list's offset as it slides, in pixels; 0 at rest.
var slide := 0.0

var _clock := 0.0
var _shake_time := 0.0
var _background: TextureRect
var _pockets: Control
var _bag: TextureRect
var _buttons: Array[TextureRect] = []
var _list: Control
var _arrow: TextureRect
var _thumb: TextureRect
var _compact: Control
var _wide: Control
var _compact_shadow: TextureRect
var _wide_shadow: TextureRect
var _search_bar: Control
var _keys: Control
var _colors: Image
var _line_window: Control
var _choices: Control
var _cursor: TextureRect
## While choosing: the choices, the one under the cursor, the cancel key's
## answer.
var _choice_count := 0
var choice := -1
var _cancel_answer := -1
var _trainer: Object


## The pictures the bag draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond", "team/win_txt", "team/select_button", "tcard/button_background", "icons/return",
	"bag/win_pocket", "bag/button_list", "bag/arrow", "bag/scroll", "bag/button_scroll", "bag/search_bar",
	"bag/win_info_compact", "bag/win_info_wide", "bag/selec_compact_shadow", "bag/selec_wide_shadow",
	"bag/icon_fav", "bag/num_x", "bag/overlay_en", "bag/pockets_active", "bag/pockets_inactive",
	"bag/bag", "bag/bag_girl", "pokedex/buttons", "pokedex/key_short",
]


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures, the cursor and the colours' palette; the bag's
## first opening then reads none of them.
static func _prepare(services: Object) -> void:
	var look := _Look.config_of(services.get(&"config"))
	_Look.text_theme(look)
	for id: String in ["0", "20"]:
		_Look.font(look, id)
	for picture: String in PICTURES + ["bag/overlay_%s" % TranslationServer.get_locale().get_slice("_", 0)]:
		_Look.picture(look, look.interface_folder, picture)
	_Look.picture(look, look.skins_folder, "cursor")
	_Look.image(look, look.skins_folder, "_colors")


func _on_open(args: Dictionary) -> void:
	var registry: Variant = _service(args, &"config")
	if registry == null:
		var talk: Variant = _service(args, &"dialogue")
		registry = talk.get(&"_config") if talk is Object and talk != null else null
	look = _Look.config_of(registry)
	theme = _Look.text_theme(look)
	_trainer = _service(args, &"trainer")
	_colors = _Look.image(look, look.skins_folder, "_colors")
	_build()
	super._on_open(args)
	if is_closed():
		return
	_build_keys()
	_show_info()


func _process(delta: float) -> void:
	_clock += delta
	# The background drifts back to its start, for ever.
	var drift := fposmod(_clock, DRIFT_SECONDS) / DRIFT_SECONDS
	_background.position = Vector2(DRIFT, DRIFT) * drift - Vector2(DRIFT, DRIFT)
	_arrow.position.x = ARROW_AT.x - (1 if fposmod(_clock, ARROW_SECONDS * 2) >= ARROW_SECONDS else 0)
	if shake_frame >= 0:
		_shake_time += delta
		shake_frame = mini(roundi(_shake_time / FRAME), SHAKE.size() - 1)
		_bag.position.x = SHAKE[shake_frame] - _bag.size.x / 2
		if shake_frame == SHAKE.size() - 1:
			shake_frame = -1
	if slide != 0.0:
		slide = move_toward(slide, 0.0, LINE / float(SLIDE_FRAMES) * delta / FRAME)
		_list.position.y = slide


func _on_input(event: InputEvent) -> bool:
	if choice < 0:
		return super._on_input(event)
	if dialogue.is_action(event, "up"):
		_point(wrapi(choice - 1, 0, _choice_count))
	elif dialogue.is_action(event, "down"):
		_point(wrapi(choice + 1, 0, _choice_count))
	elif dialogue.is_action(event, "confirm"):
		chosen.emit(choice)
	elif dialogue.is_action(event, "cancel"):
		chosen.emit(_cancel_answer)
	return true


## As the reference asks in its bag: the question on the bottom line, over
## the first three key buttons; the choices in button windows against the
## right, the cursor's line marked.
func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	# A value may be a label itself (an item's name), as the message box reads it.
	var shown := {}
	for key: Variant in values:
		shown[key] = texts.label(values[key]) if values[key] is String else values[key]
	_show_line(texts.label(text, shown))
	_open_choices(choices, shown)
	_cancel_answer = cancel if cancel >= 0 else choices.size() - 1
	var picked: int = await chosen
	choice = -1
	_choices.visible = false
	_show_line("")
	return picked


## The bottom line: `said`, or hidden when empty; the key buttons it covers
## hidden while it shows.
func _show_line(said: String) -> void:
	_line_window.visible = not said.is_empty()
	var line := _line_window.get_node(^"Text") as Label
	line.text = said
	_Look.follow_shadow(line)
	for at in 3:
		var key := _keys.get_node_or_null(NodePath("Key%d" % at)) as CanvasItem
		if key != null:
			key.visible = said.is_empty()


func _open_choices(choices: Array, values: Dictionary) -> void:
	for child: Node in _choices.get_children():
		if child != _cursor:
			_choices.remove_child(child)
			child.queue_free()
	var font := _Look.font(look, "0")
	var font_size := _Look.font_size(look, "0")
	var widest := 0.0
	var labels: Array[Label] = []
	for at in choices.size():
		var given: Variant = choices[at]
		var shown := texts.label(str(given.get("text", "")) if given is Dictionary else str(given), values)
		var label := _text(_choices, Vector2(24, 3 + CHOICE_LINE * at), 0, HORIZONTAL_ALIGNMENT_LEFT, 7 if given is Dictionary and given.get("disabled", false) else 0)
		label.name = "Choice%d" % at
		label.text = shown
		_Look.follow_shadow(label)
		labels.append(label)
		if font != null:
			widest = maxf(widest, font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var size := Vector2(ceilf(widest) + CHOICE_ROOM, CHOICE_LINE * choices.size() + 6)
	_choices.size = size
	_choices.position = Vector2(CHOICES_RIGHT - size.x, CHOICES_BOTTOM - CHOICE_LINE * choices.size())
	_choices.move_child(_cursor, -1)
	_choice_count = choices.size()
	_choices.visible = true
	_point(0)


func _point(at: int) -> void:
	choice = at
	_cursor.position = Vector2(8, 3 + CHOICE_LINE * at)


func refresh() -> void:
	super.refresh()
	if _list == null:
		return
	while _pockets.get_child_count() < pockets.size():
		_sprite(_pockets, "", Vector2(POCKET_STEP * _pockets.get_child_count(), POCKET_Y))
	for at in _pockets.get_child_count():
		var cell := _pockets.get_child(at) as TextureRect
		var shown := pockets[at] == pocket
		cell.texture = _cell(_picture("bag/pockets_active" if shown else "bag/pockets_inactive"), POCKET_CELLS.get(pockets[at], 0), 8, 1)
		cell.position = Vector2(POCKET_STEP * at, POCKET_SHOWN_Y if shown else POCKET_Y)
	_bag.texture = _cell(_picture("bag/bag_girl" if _is_girl() else "bag/bag"), POCKET_CELLS.get(pocket, 0), 1, 8)
	if _bag.texture != null:
		_bag.size = _bag.texture.get_size()
		_bag.position = BAG_AT - _bag.size / 2
	_search_bar.visible = is_searching()
	_show_list()


## The list's nine buttons about the cursor's line; the item's info.
func _show_selected() -> void:
	super._show_selected()
	if _list == null:
		return
	_show_list()
	var id := selected()
	var item := bag.item(id) if not id.is_empty() else null
	var cancel_icon := _picture("icons/return")
	for window: Control in [_compact, _wide]:
		(window.get_node(^"Icon") as TextureRect).texture = item.icon if item != null else cancel_icon
		var counted := item != null and item.consumed
		(window.get_node(^"Times") as CanvasItem).visible = counted
		(window.get_node(^"Count") as Label).text = _studio_number(bag.count(id)) if counted else ""
		(window.get_node(^"Name") as Label).text = texts.label(item.name) if item != null else ""
		_Look.follow_shadow(window.get_node(^"Count"))
		_Look.follow_shadow(window.get_node(^"Name"))
	(_wide.get_node(^"Favourite") as CanvasItem).visible = item != null and bag.is_registered(id)
	_Look.follow_shadow(_wide.get_node(^"Description"))
	var lines := maxi(_shown.size(), 1)
	_thumb.position = Vector2(SCROLL_AT.x - 1, SCROLL_AT.y + SCROLL_LENGTH * _line() / lines)


func _move(step: int) -> void:
	var before := _line()
	super._move(step)
	# A line at a time slides; going round the end jumps.
	if absi(_line() - before) == 1:
		slide = LINE * signf(_line() - before)
		_list.position.y = slide


func _turn(step: int) -> void:
	super._turn(step)
	if bag.info() == &"compact":
		shake_frame = 0
		_shake_time = 0.0
		_bag.position.x = SHAKE[0] - _bag.size.x / 2


## The bag's drawing and the compact info, or the wide info.
func _show_info() -> void:
	super._show_info()
	if _compact == null:
		return
	var wide := bag.info() == &"wide"
	_compact.visible = not wide
	_bag.visible = not wide
	_wide.visible = wide
	(_wide.get_node(^"Description") as CanvasItem).visible = true
	_show_shade(_compact_shadow.visible or _wide_shadow.visible)


## While asking, the screen shaded but the line and the info.
func _show_details(shown: bool) -> void:
	super._show_details(shown)
	_show_shade(not shown)


func _show_shade(shaded: bool) -> void:
	if _compact_shadow == null:
		return
	_compact_shadow.visible = shaded and bag.info() == &"compact"
	_wide_shadow.visible = shaded and bag.info() == &"wide"


## The buttons: slot 2 the cursor's line, the others about it; the slots
## before the first line or past the Cancel line hidden.
func _show_list() -> void:
	for slot in SLOTS:
		var line := _line() - CURSOR_SLOT + slot
		var button := _buttons[slot]
		button.visible = line >= 0 and line <= _shown.size()
		var label := button.get_node(^"Name") as Label
		label.text = texts.label(bag.item(_shown[line]).name if line < _shown.size() else cancel_line) if button.visible else ""
		_Look.follow_shadow(label)


func _build() -> void:
	_background = _sprite(self, "team/fond", Vector2(-DRIFT, -DRIFT))
	_background.name = "Background"
	_bag = _sprite(self, "", Vector2.ZERO)
	_bag.name = "Bag"
	_pockets = Control.new()
	_pockets.name = "Pockets"
	_pockets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pockets)
	var name_window := _sprite(self, "bag/win_pocket", Vector2(15, 4))
	name_window.name = "Pocket"
	var pocket_label := _text(name_window, Vector2(5, 4), 87, HORIZONTAL_ALIGNMENT_CENTER, 10)
	pocket_label.name = "Name"
	pocket_name = get_path_to(pocket_label)
	_list = Control.new()
	_list.name = "List"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	for slot in SLOTS:
		var button := _sprite(_list, "bag/button_list", Vector2(CURSOR_X if slot == CURSOR_SLOT else LIST_X, LIST_Y + LINE * slot))
		button.name = "Button%d" % slot
		_text(button, Vector2(7, 4), 0, HORIZONTAL_ALIGNMENT_LEFT, 10).name = "Name"
		_buttons.append(button)
	_arrow = _sprite(self, "bag/arrow", ARROW_AT)
	_arrow.name = "Arrow"
	_sprite(self, "bag/scroll", SCROLL_AT).name = "Scroll"
	_thumb = _sprite(self, "bag/button_scroll", SCROLL_AT - Vector2(1, 0))
	_thumb.name = "Thumb"
	_compact = _info_window("Compact", "bag/win_info_compact", Vector2(9, 145), Vector2(1, 3), Vector2(35, 7), Vector2(41, -1), Vector2(36, 14))
	_compact_shadow = _sprite(self, "bag/selec_compact_shadow", Vector2.ZERO)
	_compact_shadow.name = "CompactShade"
	_compact_shadow.visible = false
	_wide_shadow = _sprite(self, "bag/selec_wide_shadow", Vector2.ZERO)
	_wide_shadow.name = "WideShade"
	_wide_shadow.visible = false
	# The arrow and the wide info stand above the shade.
	move_child(_arrow, -1)
	_wide = _info_window("Wide", "bag/win_info_wide", Vector2(0, 33), Vector2(0, 3), Vector2(34, 7), Vector2(41, -1), Vector2(34, 15))
	_sprite(_wide, "bag/icon_fav", Vector2(147, 6)).name = "Favourite"
	var shown_description := _text(_wide, Vector2(3, 35), 151, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", true)
	shown_description.name = "Description"
	description = get_path_to(shown_description)
	var overlay := _sprite(self, "bag/overlay_%s" % TranslationServer.get_locale().get_slice("_", 0), Vector2.ZERO)
	if overlay.texture == null:
		overlay.texture = _picture("bag/overlay_en")
	overlay.name = "Overlay"
	_keys = _sprite(self, "tcard/button_background", Vector2(0, 214))
	_keys.name = "Keys"
	_search_bar = _sprite(self, "bag/search_bar", Vector2(3, 220))
	_search_bar.name = "SearchBar"
	_search_bar.visible = false
	var letters := _text(_search_bar, Vector2(29, -1), 200, HORIZONTAL_ALIGNMENT_LEFT, 0)
	letters.name = "Letters"
	search = get_path_to(letters)
	# The questions' bottom line and the choices' windows, above it all.
	_line_window = _sprite(self, "team/win_txt", Vector2(0, 217))
	_line_window.name = "Line"
	_line_window.visible = false
	_text(_line_window, Vector2(5, 3), 238, HORIZONTAL_ALIGNMENT_LEFT, 9).name = "Text"
	_choices = Panel.new()
	_choices.name = "Choices"
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.visible = false
	var frame := _picture("team/select_button")
	if frame != null:
		_choices.add_theme_stylebox_override(&"panel", _Look.skin_box(frame, CHOICE_BUILDER))
	add_child(_choices)
	_cursor = TextureRect.new()
	_cursor.name = "Cursor"
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.texture = _Look.picture(look, look.skins_folder, "cursor")
	_choices.add_child(_cursor)
	# The engine's own nodes: none here.
	list = ^"None"
	icon = ^"None"
	details = ^"None"


## The bottom's four key buttons, the words of the mode.
func _build_keys() -> void:
	var sheet := _picture("pokedex/buttons")
	var keys := _picture("pokedex/key_short")
	var words := [key_give_text if mode == &"hold" else key_action_text, key_info_text, key_sort_text, key_quit_text if mode == &"menu" else key_cancel_text]
	# Studio's keys: C, V, B and X, their cells in `key_short.png`.
	var key_cells := [2, 21, 1, 23]
	for at in 4:
		var button := _sprite(_keys, "", Vector2(3 + 80 * at, 5))
		button.name = "Key%d" % at
		if sheet != null:
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(75 if at == 3 else 0, 0, 74, 19)
			button.texture = cell
			button.size = cell.region.size
		if keys != null:
			var key := _sprite(button, "", Vector2(0, 1))
			key.texture = _cell(keys, key_cells[at], 10, 5)
			key.size = Vector2(16, 16)
		_text(button, Vector2(17, 3), 51, HORIZONTAL_ALIGNMENT_LEFT, 21 if at == 3 else 20, "20").text = texts.label(words[at])


func _info_window(window_name: String, picture: String, at: Vector2, icon_at: Vector2, times_at: Vector2, count_at: Vector2, name_at: Vector2) -> Control:
	var window := _sprite(self, picture, at)
	window.name = window_name
	_sprite(window, "", icon_at).name = "Icon"
	(window.get_node(^"Icon") as TextureRect).size = Vector2(32, 32)
	_sprite(window, "bag/num_x", times_at).name = "Times"
	_text(window, count_at, 0, HORIZONTAL_ALIGNMENT_LEFT, 10).name = "Count"
	_text(window, name_at, 0, HORIZONTAL_ALIGNMENT_LEFT, 24).name = "Name"
	return window


func _sprite(parent: Node, picture: String, at: Vector2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP
	if not picture.is_empty():
		sprite.texture = _picture(picture)
		if sprite.texture != null:
			sprite.size = sprite.texture.get_size()
	sprite.position = at
	parent.add_child(sprite)
	return sprite


## A text as Studio writes it: in its box at `at`, 2 pixels up, `width`
## wide (0: as long as it is), in color `color` and its shadow, font `font`.
func _text(parent: Node, at: Vector2, width: int, align: HorizontalAlignment, color: int, font := "0", wrap := false) -> Label:
	var label := Label.new()
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = align
	label.position = at - Vector2(0, TEXT_RISE)
	if width > 0:
		label.size.x = width
	var used := _Look.font(look, font)
	if used != null:
		label.add_theme_font_override(&"font", used)
	label.add_theme_font_size_override(&"font_size", _Look.font_size(look, font))
	var pair := _color_pair(color)
	label.add_theme_color_override(&"font_color", pair[0])
	label.add_theme_color_override(&"font_shadow_color", pair[1])
	parent.add_child(label)
	_Look.add_shadow(label, look)
	for child: Node in label.get_children():
		var material := (child as CanvasItem).material as ShaderMaterial
		if material != null:
			material.set_shader_parameter(&"shadow", pair[1])
	return label


## Studio's color `id`: its fill and its shadow, from the windowskins'
## `_colors.png` (row 1, row 2); the look's text colors without it.
func _color_pair(id: int) -> Array[Color]:
	if _colors == null or id >= _colors.get_width() or _colors.get_height() < 3:
		return [look.text_color, look.shadow_color]
	return [_colors.get_pixel(id, 1), _colors.get_pixel(id, 2)]


func _picture(picture: String) -> Texture2D:
	return _Look.picture(look, look.interface_folder, picture) if not picture.is_empty() else null


## Cell `index` of a sheet of `columns` × `rows`; null without the sheet.
static func _cell(sheet: Texture2D, index: int, columns: int, rows: int) -> Texture2D:
	if sheet == null:
		return null
	var cell := AtlasTexture.new()
	cell.atlas = sheet
	var size := Vector2(sheet.get_width() / columns, sheet.get_height() / rows)
	cell.region = Rect2(Vector2(index % columns, index / columns) * size, size)
	return cell


## A count in Studio's figures: the font's own digits, which stand beside
## the `×` as the reference writes them.
static func _studio_number(count: int) -> String:
	var figures := "│┤╡╢╖╕╣║╗╝"
	var written := ""
	for digit in str(count):
		written += figures[digit.to_int()]
	return written


func _is_girl() -> bool:
	return _trainer != null and bool(_trainer.get(&"girl"))
