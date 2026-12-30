## Studio's bag (feature 27, step 3): the engine's bag screen drawn as the
## reference draws it, on 320 × 240. The background drifts; the pockets'
## bar, the pocket's name, the bag's drawing, which shakes as a pocket turns;
## a list of nine buttons sliding a line at a time, the cursor's line the
## third; an arrow; a scroll bar; the item's compact or wide info (the bag's
## `info`); the screen shaded but the line and the info while asking; the
## search bar; the top overlay and the key buttons at the bottom. It asks
## its questions as the reference: the question on the bottom line, the
## choices in button windows against the right. Opened to sell (feature
## 34), the compact info shows the selling price, the first key "sell".
## Its pictures come from the look's `interface_folder`
## (`WgStudioLookConfig`).
class_name WgStudioBagScreen
extends WgBagScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## Each pocket's cell in `bag/pockets_*.png` and drawing in `bag/bag.png`.
const POCKET_CELLS: Dictionary[StringName, int] = {
	&"items": 0,
	&"balls": 1,
	&"medicine": 2,
	&"tms": 3,
	&"key_items": 4,
	&"berries": 5,
	&"letters": 6,
	&"favourites": 7,
}
## Studio's sheets hold these many pockets; a game's hold more, of these
## sizes, once `look.pocket_icons` names one after them.
const POCKET_COUNT := 8
const POCKET_WIDTH := 20
const BAG_HEIGHT := 58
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
const SCROLL_AT := Vector2(309, 36)
const SCROLL_LENGTH := 160
## In the `sell` mode, the selling price's right edge in the compact info,
## and its top.
const SELL_PRICE_AT := Vector2(140, 1)
const FRAME := 1.0 / 60.0
## The choices' windows: their right edge and their rows' bottom.
const CHOICES_RIGHT := 306
const CHOICES_BOTTOM := 200

## The pictures the bag draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"team/win_txt",
	"team/select_button",
	"tcard/button_background",
	"icons/return",
	"bag/win_pocket",
	"bag/button_list",
	"bag/arrow",
	"bag/scroll",
	"bag/button_scroll",
	"bag/search_bar",
	"bag/win_info_compact",
	"bag/win_info_wide",
	"bag/selec_compact_shadow",
	"bag/selec_wide_shadow",
	"bag/icon_fav",
	"bag/num_x",
	"bag/overlay_",
	"bag/pockets_active",
	"bag/pockets_inactive",
	"bag/bag",
	"bag/bag_girl",
	"pokedex/buttons",
	"pokedex/key_short",
]

@export_group("Texts")
## The key buttons' words: the confirm key's in the `menu` mode and in the
## `hold`, `battle`, `plant`, `sell` and PC's modes, the info key's, the sort
## key's, the cancel key's in each.
@export var key_action_text := "wg.bag.key_action"
@export var key_give_text := "wg.bag.key_give"
@export var key_use_text := "wg.bag.key_use"
@export var key_plant_text := "wg.bag.key_plant"
@export var key_sell_text := "wg.bag.key_sell"
@export var key_deposit_text := "wg.bag.key_deposit"
@export var key_withdraw_text := "wg.bag.key_withdraw"
@export var key_toss_text := "wg.bag.key_toss"
@export var key_info_text := "wg.bag.key_info"
@export var key_sort_text := "wg.bag.key_sort"
@export var key_quit_text := "wg.bag.key_quit"
@export var key_cancel_text := "wg.bag.key_cancel"

var look: WgStudioLookConfig
## The frame of the shake under way, -1 at rest.
var shake_frame := -1
## The list's offset as it slides, in pixels; 0 at rest.
var slide := 0.0

## The choice under the cursor while asking; -1 otherwise.
var choice: int:
	get:
		return _frame.choice if _frame != null else -1

var _frame: _Frame
var _clock := 0.0
var _shake_time := 0.0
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
var _trainer: WgTrainerService


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures, the cursor and the colours' palette; the bag's
## first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look := _Look.config_of(services.config)
	_Look.text_theme(look)
	for id: String in ["0", "20"]:
		_Look.font(look, id)
	# Each found as the frame finds it, in the game's language.
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look, picture, language)
	_Look.picture(look, look.skins_folder, "cursor")
	_Look.image(look, look.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_trainer = services.trainer
	_frame = _Frame.new(look, services.texts)
	_build(StringName(args.get("mode", &"menu")))
	super._on_open(args)
	if is_closed():
		return
	_show_info()


func _process(delta: float) -> void:
	_clock += delta
	_frame.advance(delta)
	_arrow.position.x = (
		ARROW_AT.x - (1 if fposmod(_clock, ARROW_SECONDS * 2) >= ARROW_SECONDS else 0)
	)
	if shake_frame >= 0:
		_shake_time += delta
		shake_frame = mini(roundi(_shake_time / FRAME), SHAKE.size() - 1)
		_bag.position.x = SHAKE[shake_frame] - _bag.size.x / 2
		if shake_frame == SHAKE.size() - 1:
			shake_frame = -1
	if slide != 0.0:
		slide = move_toward(slide, 0.0, LINE / float(SLIDE_FRAMES) * delta / FRAME)
		_list.position.y = slide


## While choosing, up and down held go again every 0.15 s, as the
## reference's choices (`studio_frame.gd`); else as the engine's screen.
func _repeats(key: String) -> bool:
	return _frame.repeats(key) or super._repeats(key)


func _repeat_pace(key: String) -> Vector2:
	var paced := _frame.repeat_pace(key)
	return paced if paced != Vector2.ZERO else super._repeat_pace(key)


func _on_input(event: InputEvent) -> bool:
	return _frame.handle(event, dialogue, self) or super._on_input(event)


## As the reference asks in its bag: the question on the bottom line, over
## the first three key buttons; the choices in button windows against the
## right, the cursor's line marked.
func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	return await _frame.ask(text, choices, values, cancel, _choices_place)


## The choices' windows against x 306, their rows' bottom at y 200.
func _choices_place(size: Vector2) -> Vector2:
	return Vector2(CHOICES_RIGHT - size.x, CHOICES_BOTTOM - (size.y - 6))


func refresh() -> void:
	super.refresh()
	if _list == null:
		return
	# The pocket's name and the letters typed, their shadows on them too.
	for written: NodePath in [pocket_name, search]:
		_Look.follow_shadow(get_node(written) as Control)
	while _pockets.get_child_count() < pockets.size():
		var at := _pockets.get_child_count()
		var made := _sprite(_pockets, "", Vector2(POCKET_STEP * at, POCKET_Y))
		_Pointer.listen(made, point_at_pocket.bind(at), point_at_pocket.bind(at))
	for at in _pockets.get_child_count():
		var cell := _pockets.get_child(at) as TextureRect
		var shown := pockets[at] == pocket
		cell.texture = _pocket_cell(
			"bag/pockets_active" if shown else "bag/pockets_inactive", pockets[at]
		)
		cell.position = Vector2(POCKET_STEP * at, POCKET_SHOWN_Y if shown else POCKET_Y)
	_bag.texture = _pocket_cell("bag/bag_girl" if _is_girl() else "bag/bag", pocket, true)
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
		(window.get_node(^"Icon") as TextureRect).texture = (
			item.icon if item != null else cancel_icon
		)
		var counted := item != null and item.consumed
		(window.get_node(^"Times") as CanvasItem).visible = counted
		(window.get_node(^"Count") as Label).text = _Frame.figures(_count(id)) if counted else ""
		(window.get_node(^"Name") as Label).text = texts.label(item.name) if item != null else ""
		_Look.follow_shadow(window.get_node(^"Count"))
		_Look.follow_shadow(window.get_node(^"Name"))
	(_wide.get_node(^"Favourite") as CanvasItem).visible = item != null and bag.is_registered(id)
	_Look.follow_shadow(_wide.get_node(^"Description"))
	# The selling price against x 140 of the compact info, as the reference.
	var shown_price := get_node(price) as Label
	shown_price.position.x = SELL_PRICE_AT.x - _Text.width_of(look, shown_price.text)
	_Look.follow_shadow(shown_price)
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
		label.text = (
			texts.label(bag.item(_shown[line]).name if line < _shown.size() else cancel_line)
			if button.visible
			else ""
		)
		_Look.follow_shadow(label)


## The buttons stand about the cursor's line, slot 2 its own.
func _line_at(slot: int) -> int:
	return _line() - CURSOR_SLOT + slot


## Over a line, nothing: the list keeps the cursor's line in one place, so
## any other moves it. The list's edges step it (`_Pointer.scroll_at_edges`).
func _point_slot(_slot: int) -> void:
	pass


## A step `direction` stays in the list, nothing running.
func _can_step(direction: int) -> bool:
	return _pointable(_line() + direction)


func _build(shown_mode: StringName) -> void:
	_frame.add_background(self)
	_bag = _sprite(self, "", Vector2.ZERO)
	_bag.name = "Bag"
	_pockets = Control.new()
	_pockets.name = "Pockets"
	_pockets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pockets)
	var name_window := _sprite(self, "bag/win_pocket", Vector2(15, 4))
	name_window.name = "Pocket"
	var pocket_label := _text(
		name_window, Vector2(5, 6), 87, HORIZONTAL_ALIGNMENT_CENTER, 10, "0", false, 13
	)
	pocket_label.name = "Name"
	pocket_name = get_path_to(pocket_label)
	_list = Control.new()
	_list.name = "List"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list)
	for slot in SLOTS:
		var button := _sprite(
			_list,
			"bag/button_list",
			Vector2(CURSOR_X if slot == CURSOR_SLOT else LIST_X, LIST_Y + LINE * slot)
		)
		button.name = "Button%d" % slot
		_Pointer.listen(button, _point_slot.bind(slot), _click_slot.bind(slot))
		_text(button, Vector2(7, 4), 0, HORIZONTAL_ALIGNMENT_LEFT, 10, "0", false, 13).name = "Name"
		_buttons.append(button)
	var rows: Array[Control] = []
	rows.assign(_buttons)
	_Pointer.scroll_at_edges(self, rows, _can_step)
	_arrow = _sprite(self, "bag/arrow", ARROW_AT)
	_arrow.name = "Arrow"
	_sprite(self, "bag/scroll", SCROLL_AT).name = "Scroll"
	_thumb = _sprite(self, "bag/button_scroll", SCROLL_AT - Vector2(1, 0))
	_thumb.name = "Thumb"
	_compact = _info_window(
		"Compact",
		"bag/win_info_compact",
		Vector2(9, 145),
		Vector2(1, 3),
		Vector2(35, 7),
		Vector2(41, 1),
		Vector2(36, 16)
	)
	var shown_price := _text(
		_compact, SELL_PRICE_AT, 0, HORIZONTAL_ALIGNMENT_LEFT, 10, "0", false, 13
	)
	shown_price.name = "Price"
	price = get_path_to(shown_price)
	_compact_shadow = _sprite(self, "bag/selec_compact_shadow", Vector2.ZERO)
	_compact_shadow.name = "CompactShade"
	_compact_shadow.visible = false
	_wide_shadow = _sprite(self, "bag/selec_wide_shadow", Vector2.ZERO)
	_wide_shadow.name = "WideShade"
	_wide_shadow.visible = false
	# The arrow and the wide info stand above the shade.
	move_child(_arrow, -1)
	_wide = _info_window(
		"Wide",
		"bag/win_info_wide",
		Vector2(0, 33),
		Vector2(0, 3),
		Vector2(34, 7),
		Vector2(41, 1),
		Vector2(34, 17)
	)
	_sprite(_wide, "bag/icon_fav", Vector2(147, 6)).name = "Favourite"
	var shown_description := _text(
		_wide, Vector2(3, 37), 151, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", true, 16
	)
	shown_description.name = "Description"
	description = get_path_to(shown_description)
	# `overlay_<language>`, else `overlay_en`, as every picture is found.
	var overlay := _sprite(self, "bag/overlay_", Vector2.ZERO)
	overlay.name = "Overlay"
	# No sort key on what the PC holds.
	var sort_word := "" if _PcLists.reads_pc(shown_mode) else key_sort_text
	var leave_word := key_quit_text if shown_mode == &"menu" else key_cancel_text
	_frame.add_keys(self, [_confirm_word(shown_mode), key_info_text, sort_word, leave_word])
	_search_bar = _sprite(self, "bag/search_bar", Vector2(3, 220))
	_search_bar.name = "SearchBar"
	_search_bar.visible = false
	var letters := _text(
		_search_bar, Vector2(29, 1), 200, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", false, 13
	)
	letters.name = "Letters"
	search = get_path_to(letters)
	# The questions' bottom line and the choices' windows, above it all.
	_frame.add_asking(self)
	# The engine's own nodes: none here.
	list = ^"None"
	icon = ^"None"
	details = ^"None"


## The confirm key's word in `shown_mode`.
func _confirm_word(shown_mode: StringName) -> String:
	var words: Dictionary[StringName, String] = {
		&"hold": key_give_text,
		&"battle": key_use_text,
		&"plant": key_plant_text,
		&"sell": key_sell_text,
		_PcLists.DEPOSIT: key_deposit_text,
		_PcLists.WITHDRAW: key_withdraw_text,
		_PcLists.TOSS: key_toss_text,
	}
	return words.get(shown_mode, key_action_text)


func _info_window(
	window_name: String,
	picture: String,
	at: Vector2,
	icon_at: Vector2,
	times_at: Vector2,
	count_at: Vector2,
	name_at: Vector2
) -> Control:
	var window := _sprite(self, picture, at)
	window.name = window_name
	_sprite(window, "", icon_at).name = "Icon"
	(window.get_node(^"Icon") as TextureRect).size = Vector2(32, 32)
	_sprite(window, "bag/num_x", times_at).name = "Times"
	_text(window, count_at, 0, HORIZONTAL_ALIGNMENT_LEFT, 10, "0", false, 13).name = "Count"
	_text(window, name_at, 0, HORIZONTAL_ALIGNMENT_LEFT, 24, "0", false, 13).name = "Name"
	return window


func _sprite(parent: Node, picture: String, at: Vector2) -> TextureRect:
	return _frame.sprite(parent, picture, at)


func _text(
	parent: Node,
	at: Vector2,
	width: int,
	align: HorizontalAlignment,
	color: int,
	font := "0",
	wrap := false,
	height := 0
) -> Label:
	return _frame.label(parent, at, width, align, color, font, wrap, height)


func _picture(picture: String) -> Texture2D:
	return _frame.picture(picture)


## Pocket `id`'s cell in the sheet `picture`, its cells side by side, or one
## under the other if `down`: the look's `pocket_icons`, else Studio's own; a
## cell the sheet has not is the items'.
func _pocket_cell(picture: String, id: StringName, down := false) -> Texture2D:
	var sheet := _picture(picture)
	var count := POCKET_COUNT
	var asked := look.pocket_icons.values()
	if sheet != null and not asked.is_empty() and int(asked.max()) >= POCKET_COUNT:
		var held := sheet.get_height() / BAG_HEIGHT if down else sheet.get_width() / POCKET_WIDTH
		count = maxi(count, held)
	var cell := int(look.pocket_icons.get(String(id), POCKET_CELLS.get(id, 0)))
	if cell < 0 or cell >= count:
		cell = 0
	return _cell(sheet, cell, 1 if down else count, count if down else 1)


static func _cell(sheet: Texture2D, index: int, columns: int, rows: int) -> Texture2D:
	return _Frame.cell(sheet, index, columns, rows)


func _is_girl() -> bool:
	return _trainer != null and bool(_trainer.girl)
