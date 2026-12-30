## Studio's shop (feature 34): the engine's shop drawn as the reference
## draws it, on 320 × 240, every number read from the reference's code.
## The background drifts (none when the script says
## `show_background: false`); the money window; the banner in the game's
## language; three buttons (four for Pokémon) about the cursor's line, the
## chosen one the second, a little to the left, each with its icon, its
## name and its price; the list sliding a line at a time; the arrow; the
## description window (a Pokémon's below the four buttons); the scroll
## bar. Its pictures come from the look's `interface_folder`
## (`WgStudioLookConfig`).
class_name WgStudioShopScreen
extends WgShopScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _LevelUp := preload("res://addons/wildgrass/party/level_up_screen.gd")

## The money window, and its two texts' boxes (x, y, width, height):
## the money's title, the amount against the right.
const MONEY_AT := Vector2(7, 4)
const MONEY_TITLE_BOX := Rect2i(5, 7, 34, 11)
const MONEY_AMOUNT_BOX := Rect2i(52, 8, 66, 9)
## The list's buttons: the first's corner, the step to the next, the chosen
## one's (the second) shift to the left; how many for items, for Pokémon.
const BUTTON_AT := Vector2i(128, 30)
const BUTTON_STEP := 38
const CHOSEN_SHIFT := -14
const CHOSEN_SLOT := 1
const ITEM_BUTTONS := 3
const POKEMON_BUTTONS := 4
## In a button: the name's box (centred), the price's box (to the right),
## an item's icon, a Pokémon's.
const NAME_BOX := Rect2i(37, 8, 92, 18)
const PRICE_BOX := Rect2i(133, 8, 37, 17)
const ITEM_ICON_AT := Vector2(3, 2)
const POKEMON_ICON_AT := Vector2(2, 0)
## Studio's colours of a button's name and price, and of the counts.
const NAME_COLOR := 10
const PRICE_COLOR := 0
const COUNT_COLOR := 10
## The list's slide, as the reference moves it: going up, every button 13
## up on each of the first two frames; going down, 12 down, the chosen one
## also 3 to the right; on the fourth, the buttons back in their places,
## the list drawn about its new line. No key is taken meanwhile.
const SLIDE_UP := -13
const SLIDE_DOWN := 12
const SLIDE_RIGHT := 3
const SLIDE_MOVES := 2
const SLIDE_END := 4
const FRAME := 1.0 / 60.0
## Half a second at x 105, half a second at 104.
const ARROW_AT := Vector2(105, 79)
const ARROW_SECONDS := 0.5
## The item's window and its boxes: the name, the description (wrapped),
## what is left, the bag's picture and how many it holds.
const ITEM_DETAILS_AT := Vector2(7, 144)
const ITEM_NAME_BOX := Rect2i(22, 8, 150, 9)
const DESCRIPTION_BOX := Rect2i(10, 22, 286, 16)
const ITEM_STOCK_BOX := Rect2i(23, 73, 145, 13)
const IN_BAG_AT := Vector2(256, 76)
const HELD_BOX := Rect2i(276, 76, 23, 8)
## The Pokémon's window and its boxes: the name (white), the level, the
## genus, what is left.
const POKEMON_DETAILS_AT := Vector2(7, 184)
const POKEMON_NAME_BOX := Rect2i(20, 9, 150, 9)
const LEVEL_BOX := Rect2i(14, 26, 286, 16)
const GENUS_BOX := Rect2i(58, 26, 286, 16)
const POKEMON_STOCK_BOX := Rect2i(205, 27, 145, 13)
## The scroll bar, its thumb a pixel to the left, from y 36 down this far
## (the Pokémon's longer) as the cursor goes from the first line to the last.
const SCROLL_AT := Vector2(310, 33)
const THUMB_TOP := 36
const ITEM_SCROLL_LENGTH := 90
const POKEMON_SCROLL_LENGTH := 128

## The pictures the shop draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"shop/money_window",
	"shop/banner_",
	"shop/button_list",
	"shop/arrow",
	"shop/item_desc_window",
	"shop/img_item_in_bag",
	"shop/pkm_desc_window",
	"shop/scroll",
	"shop/pkm_scroll",
	"shop/button_scroll",
]

@export_group("Studio texts")
## The money's title, before " :".
@export var money_title_text := "wg.money.title"

var look: WgStudioLookConfig
## The frame of the list's slide under way, -1 at rest.
var slide_frame := -1

var _frame: _Frame
var _clock := 0.0
var _slide_time := 0.0
## The slide's way: 1 the cursor down the list (the buttons up), -1 up.
var _slide_step := 0
## The cursor before a move, while `_move()` runs; -1 otherwise.
var _moving_from := -1
var _buttons: Array[Control] = []
var _arrow: TextureRect
var _thumb: TextureRect
var _held_count: Label


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures and the colours' palette; the shop's first opening
## then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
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
	_build(bool(args.get("pokemon", false)))
	super._on_open(args)


func _process(delta: float) -> void:
	if _frame == null:
		return
	_clock += delta
	_frame.advance(delta)
	_arrow.position.x = (
		ARROW_AT.x - (1 if fposmod(_clock, ARROW_SECONDS * 2) >= ARROW_SECONDS else 0)
	)
	if slide_frame < 0:
		return
	_slide_time += delta
	slide_frame = floori(_slide_time / FRAME + 0.001)
	if slide_frame >= SLIDE_END:
		slide_frame = -1
		_show_buttons()
		return
	var moves := mini(slide_frame, SLIDE_MOVES)
	for slot in _buttons.size():
		var shift := Vector2(0, (SLIDE_UP if _slide_step > 0 else SLIDE_DOWN) * moves)
		if _slide_step < 0 and slot == CHOSEN_SLOT:
			shift.x = SLIDE_RIGHT * moves
		_buttons[slot].position = _button_place(slot) + shift


## No key taken while the list slides, quietly.
func _on_input(event: InputEvent) -> bool:
	if slide_frame >= 0:
		take_quietly()
		return true
	return super._on_input(event)


## Over a line, nothing: the list keeps the cursor's line on the button
## `CHOSEN_SLOT`, so any other moves it. The list's edges step it
## (`_Pointer.scroll_at_edges`).
func _point_slot(_slot: int) -> void:
	pass


## A step `direction` stays in the list, nothing running.
func _can_step(direction: int) -> bool:
	return _pointable(_cursor + direction)


func _click_slot(slot: int) -> void:
	click_on(_cursor - CHOSEN_SLOT + slot)


## Not while the list slides, as the keys.
func _pointable(line: int) -> bool:
	return slide_frame < 0 and super._pointable(line)


## Button `slot`: its `Icon`, `Name` and `Price`.
func button_node(slot: int) -> Control:
	return _buttons[slot] if slot < _buttons.size() else null


## The held count's text, beside the bag's picture.
func held_node() -> Label:
	return _held_count


func _move(step: int) -> void:
	_moving_from = _cursor
	super._move(step)
	_moving_from = -1


## The buttons drawn about the cursor's line, or, the cursor a line on,
## sliding there first; the scroll bar's thumb at the cursor's place.
func _show_selected(again: bool) -> void:
	super._show_selected(again)
	if _buttons.is_empty():
		return
	var moved := _cursor - _moving_from
	if _moving_from >= 0 and absi(moved) == 1:
		_slide_step = moved
		_slide_time = 0.0
		slide_frame = 0
	else:
		_show_buttons()
	var length := POKEMON_SCROLL_LENGTH if pokemon else ITEM_SCROLL_LENGTH
	_thumb.position.y = THUMB_TOP + length * _cursor / maxi(lines().size() - 1, 1)


## The good's details as the engine writes them; for an item, how many the
## bag holds as a bare number beside its picture, as the reference.
func _show_good() -> void:
	super._show_good()
	if _held_count != null and not pokemon:
		var line := selected()
		_held_count.text = str(bag.count(line["id"])) if not line.is_empty() else ""


func _show_money(amount: int) -> void:
	super._show_money(amount)
	var title := get_node_or_null(^"Money/Title") as Label
	if title != null:
		title.text = "%s :" % texts.label(shops.money_text(money_title_text))
	var amount_label := get_node_or_null(money) as Label
	if amount_label != null and look != null:
		amount_label.position.x = (MONEY_AMOUNT_BOX.end.x - _Text.width_of(look, amount_label.text))


## The buttons in their places about the cursor's line: the line before it
## in the first, the cursor's in the second; a button past either end of
## the list hidden. Each its good's icon, name and price (bare figures, as
## the reference writes them).
func _show_buttons() -> void:
	var shown := lines()
	for slot in _buttons.size():
		var button := _buttons[slot]
		button.position = _button_place(slot)
		var at := _cursor - CHOSEN_SLOT + slot
		button.visible = at >= 0 and at < shown.size()
		var line: Dictionary = shown[at] if button.visible else {}
		var shown_icon := button.get_node(^"Icon") as TextureRect
		shown_icon.texture = _icon_of(line) if button.visible else null
		(button.get_node(^"Name") as Label).text = _name_of(line) if button.visible else ""
		(button.get_node(^"Price") as Label).text = str(line["price"]) if button.visible else ""
		var price_label := button.get_node(^"Price") as Label
		price_label.position.x = PRICE_BOX.end.x - _Text.width_of(look, price_label.text)
		_Look.follow_shadow(button.get_node(^"Name") as Label)


func _icon_of(line: Dictionary) -> Texture2D:
	if not pokemon:
		var item := bag.item(line["id"])
		return item.icon if item != null else null
	var kind := species.find(line["species"])
	var form := kind.find_form(line["form"]) if kind != null else null
	return _LevelUp.first_drawing(form.picture(&"icon")) if form != null else null


func _button_place(slot: int) -> Vector2:
	return Vector2(
		BUTTON_AT.x + (CHOSEN_SHIFT if slot == CHOSEN_SLOT else 0), BUTTON_AT.y + BUTTON_STEP * slot
	)


func _build(for_pokemon: bool) -> void:
	_frame.add_background(self)
	background = ^"Background"
	for slot in POKEMON_BUTTONS if for_pokemon else ITEM_BUTTONS:
		var button := _frame.sprite(self, "shop/button_list", _button_place(slot))
		button.name = "Button%d" % slot
		var shown_icon := _frame.sprite(
			button, "", POKEMON_ICON_AT if for_pokemon else ITEM_ICON_AT
		)
		shown_icon.name = "Icon"
		_text(button, NAME_BOX, HORIZONTAL_ALIGNMENT_CENTER, NAME_COLOR).name = "Name"
		var price_label := _text(button, PRICE_BOX, HORIZONTAL_ALIGNMENT_LEFT, PRICE_COLOR)
		price_label.name = "Price"
		_Frame.unshadow(price_label)
		_Pointer.listen(button, _point_slot.bind(slot), _click_slot.bind(slot))
		_buttons.append(button)
	_Pointer.scroll_at_edges(self, _buttons, _can_step)
	var window := _frame.sprite(self, "shop/money_window", MONEY_AT)
	window.name = "Money"
	var title := _plain(window, MONEY_TITLE_BOX, -1)
	title.name = "Title"
	var amount := _plain(window, MONEY_AMOUNT_BOX, -1)
	amount.name = "Amount"
	money = get_path_to(amount)
	# `banner_<language>`, else `banner_en`, as every picture is found.
	_frame.sprite(self, "shop/banner_", Vector2.ZERO).name = "Banner"
	_arrow = _frame.sprite(self, "shop/arrow", ARROW_AT)
	_arrow.name = "Arrow"
	if for_pokemon:
		_build_pokemon_details()
	else:
		_build_item_details()
	var scroll := _frame.sprite(
		self, "shop/pkm_scroll" if for_pokemon else "shop/scroll", SCROLL_AT
	)
	scroll.name = "Scroll"
	_thumb = _frame.sprite(self, "shop/button_scroll", Vector2(SCROLL_AT.x - 1, THUMB_TOP))
	_thumb.name = "Thumb"
	# The engine's own nodes: none here.
	list = ^"None"
	scroll_bar = ^"None"
	icon = ^"None"


func _build_item_details() -> void:
	var window := _frame.sprite(self, "shop/item_desc_window", ITEM_DETAILS_AT)
	window.name = "Details"
	good_name = get_path_to(_plain(window, ITEM_NAME_BOX, 0, "Name"))
	description = get_path_to(_plain(window, DESCRIPTION_BOX, 0, "Description", true))
	in_stock = get_path_to(_plain(window, ITEM_STOCK_BOX, COUNT_COLOR, "Stock"))
	_frame.sprite(window, "shop/img_item_in_bag", IN_BAG_AT).name = "InBag"
	_held_count = _plain(window, HELD_BOX, COUNT_COLOR, "Held")
	held = ^"None"


func _build_pokemon_details() -> void:
	var window := _frame.sprite(self, "shop/pkm_desc_window", POKEMON_DETAILS_AT)
	window.name = "Details"
	good_name = get_path_to(_plain(window, POKEMON_NAME_BOX, -1, "Name"))
	description = get_path_to(_plain(window, LEVEL_BOX, 0, "Level"))
	held = get_path_to(_plain(window, GENUS_BOX, 0, "Genus"))
	in_stock = get_path_to(_plain(window, POKEMON_STOCK_BOX, COUNT_COLOR, "Stock"))


## A text in its box (x, y, width, height) on `parent`, in Studio's color
## `color` with its shadow.
func _text(parent: Node, box: Rect2i, align: HorizontalAlignment, color: int) -> Label:
	return _frame.label(
		parent, Vector2(box.position), box.size.x, align, color, "0", false, box.size.y
	)


## A text with no shadow in its box on `parent`, in Studio's color `color`
## or white (-1), named `text_name`, wrapped if asked.
func _plain(parent: Node, box: Rect2i, color: int, text_name := "", wrap := false) -> Label:
	var made := _frame.label(
		parent,
		Vector2(box.position),
		box.size.x,
		HORIZONTAL_ALIGNMENT_LEFT,
		maxi(color, 0),
		"0",
		wrap,
		box.size.y
	)
	_Frame.unshadow(made)
	if color < 0:
		made.add_theme_color_override(&"font_color", Color.WHITE)
	if not text_name.is_empty():
		made.name = text_name
	return made
