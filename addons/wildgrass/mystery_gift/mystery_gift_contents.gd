## What a gift held, four things at a time: its Pokémon, its eggs, then its
## items, each with its picture and how many, and with more than one page the
## page shown ("2/3"). Used by the screen of a gift opening and by the one of
## the gifts received.
class_name WgMysteryGiftContents
extends Control

const SHOWN := 4
## A line's height in the engine's look.
const LINE := 34
## The page's mark in the engine's look, at the end of the last line.
const MARK_WIDTH := 48
const EGG_TEXT := "wg.pokemon.egg"

## Everything the gift held, each `{icon, name, count}`.
var things: Array[Dictionary] = []
var page := 0

var _slots: Array[Control] = []
var _mark: Label


## What `entry`, one of `Wildgrass.mystery_gifts.received()`, held. What the
## game has no more shows its id, without a picture.
static func things_of(entry: Dictionary, services: WgServices) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var eggs: Array[Dictionary] = []
	for each: Dictionary in entry.get("pokemon", []):
		if each["egg"]:
			eggs.append(_egg_of(each, services))
		else:
			found.append(_pokemon_of(each, services))
	found.append_array(eggs)
	for pair: Array in entry.get("items", []):
		var item := services.items.item(StringName(str(pair[0]))) as WgItem
		(
			found
			. append(
				{
					"icon": item.icon if item != null else null,
					"name": services.texts.label(item.name) if item != null else str(pair[0]),
					"count": int(pair[1]),
				}
			)
		)
	return found


static func _pokemon_of(each: Dictionary, services: WgServices) -> Dictionary:
	var species := services.species.find(StringName(str(each["species"]))) as WgSpecies
	var form := species.find_form(int(each["form"])) if species != null else null
	return {
		"icon": _first(form.picture(&"icon", each["shiny"], each["female"]) if form else null),
		"name": services.texts.label(species.name) if species != null else str(each["species"]),
		"count": 1,
	}


static func _egg_of(each: Dictionary, services: WgServices) -> Dictionary:
	var species := services.species.find(StringName(str(each["species"]))) as WgSpecies
	var form := species.find_form(int(each["form"])) if species != null else null
	var icon := form.picture(&"egg_icon") if form != null else null
	if icon == null:
		icon = services.pokemon.egg_picture(&"icon")
	return {"icon": _first(icon), "name": services.texts.label(EGG_TEXT), "count": 1}


## The first drawing of an icon's sheet, as wide as it is high.
static func _first(sheet: Texture2D) -> Texture2D:
	if sheet == null or sheet.get_width() <= sheet.get_height():
		return sheet
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(0, 0, sheet.get_height(), sheet.get_height())
	return cut


## Shows what `entry` held, from its first page.
func show_gift(entry: Dictionary, services: WgServices) -> void:
	_build()
	things = things_of(entry, services)
	page = 0
	refresh()


## The page shown among all of them, hidden with one: a click or a tap on it
## turns the page, by the screen that shows this.
func page_mark() -> Label:
	_build()
	return _mark


func pages() -> int:
	return maxi(ceili(float(things.size()) / SHOWN), 1)


## Goes `direction` pages on, from the last to the first; false with one page.
func turn(direction: int) -> bool:
	if pages() < 2:
		return false
	page = wrapi(page + direction, 0, pages())
	refresh()
	return true


func refresh() -> void:
	for slot in _slots.size():
		var at := page * SHOWN + slot
		_fill(_slots[slot], things[at] if at < things.size() else {})
	_mark.visible = pages() > 1
	_mark.text = "%d/%d" % [page + 1, pages()]


func _build() -> void:
	if not _slots.is_empty():
		return
	for slot in SHOWN:
		_slots.append(_make_slot(slot))
	_mark = _make_mark()
	_mark.name = "Page"
	_mark.visible = false


func _make_mark() -> Label:
	var made := Label.new()
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(made)
	made.anchor_left = 1.0
	made.anchor_right = 1.0
	made.offset_left = -MARK_WIDTH
	made.offset_right = 0.0
	made.offset_top = (SHOWN - 1) * LINE
	made.offset_bottom = SHOWN * LINE
	return made


## One thing's place: its `Icon`, `Count` and `Name`.
func _make_slot(slot: int) -> Control:
	var made := HBoxContainer.new()
	made.name = "Slot%d" % slot
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Up to the page's mark.
	made.anchor_right = 1.0
	made.offset_right = -MARK_WIDTH
	made.offset_top = slot * LINE
	made.offset_bottom = (slot + 1) * LINE
	var icon := TextureRect.new()
	icon.name = "Icon"
	# Its own size, a pixel for a pixel.
	icon.custom_minimum_size = Vector2(32, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	made.add_child(icon)
	for part: String in ["Count", "Name"]:
		var written := Label.new()
		written.name = part
		written.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		made.add_child(written)
		if part == "Name":
			written.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			written.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(made)
	return made


## Shows `thing` in `slot`; an empty one shows nothing.
func _fill(slot: Control, thing: Dictionary) -> void:
	(slot.get_node(^"Icon") as TextureRect).texture = thing.get("icon")
	(slot.get_node(^"Count") as Label).text = "x%d" % thing["count"] if thing.has("count") else ""
	(slot.get_node(^"Name") as Label).text = thing.get("name", "")
