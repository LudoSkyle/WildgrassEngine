## Studio's save cards (feature 27, step 8), shared by its save and load
## screens: five cards in a row, 240 pixels apart, the one in the middle
## the chosen game's; each filled from a game's summary (feature 9) as the
## reference's save sign: the game's number, the player's sheet and name,
## where it was left, its badges, Pokédex and play time, its party's icons;
## or a free slot's "new game" card, or a damaged file's. A move slides
## them all a card along in 0.1 s, keys waiting meanwhile; the cursor's
## frame blinks round the middle card. Every number is read from the
## reference's code.
extends RefCounted

## A card's state: hidden (no game there), a game, a free slot, a damaged
## file.
enum State { HIDDEN, GAME, NEW, DAMAGED }

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The middle card's corner; each other one 240 further per place.
const BASE := Vector2(47, 51)
const SPACING := 240
## The cards' places, left to right: the middle one is 0.
const FIRST_PLACE := -1
const PLACES := 5
## A move slides the cards this long.
const MOVE_SECONDS := 0.1
## The cursor shows its first drawing this long, then its second as long.
const BLINK_SECONDS := 0.5
## The cursor's frame, a drawing a row of its picture, round the card.
const CURSOR_AT := Vector2(-4, -4)
## The player's sheet's first cell, its bottom's middle here.
const PLAYER_AT := Vector2(44, 62)
## The player's name, centred on x 45 in a box 16 high, color 9.
const NAME_AT := Vector2(45, 63)
const NAME_COLOR := 9
## The game's number, centred in the card's width at y 1.
const TITLE_AT := Vector2(0, 1)
const CARD_WIDTH := 226
## A free slot's or a damaged file's text, centred at y 4, color 10.
const NOTE_AT := Vector2(0, 4)
const NOTE_COLOR := 10
## Where the game was left, color 0.
const PLACE_AT := Vector2(91, 19)
## The badges', the Pokédex's and the play time's words at x 91 (color 26),
## their values right-aligned to x 216, a line every 16 from y 35.
const INFO_X := 91
const INFO_RIGHT := 216
const INFO_Y := 35
const INFO_COLOR := 26
## The party's six icons, their middles 35 apart from (24, 99).
const ICONS_AT := Vector2(24, 99)
const ICON_STEP := 35
const ICONS := 6
## The pictures the screens draw, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"load/box_main",
	"load/box_new",
	"load/box_corrupted",
	"load/cursor_main",
	"load/cursor_corrupted_new",
	"load/frame_load",
	"load/frame_save",
]

## The slot of each place of the row, in order; a place past either end
## shows no card.
var slots: Array[int] = []
## The place of the chosen card in `slots`.
var index := 0
## The cards, left to right: places -1 to 3.
var cards: Array[Control] = []

var look: WgStudioLookConfig
var frame: _Frame
var texts: WgTextsService
var save: WgSaveService
var pokemon: WgPokemonService
## The words: the game's number (`{slot}`), a damaged file, a free slot,
## the badges, the Pokédex, the play time.
var words := {}

var _slide := 0.0
var _step := 0
var _blink := 0.0
## Each card's icons: `[sheet, drawings, seconds a drawing]`.
var _icons: Dictionary[Control, Array] = {}
var _clock := 0.0


func _init(
	look_config: WgStudioLookConfig, studio_frame: _Frame, services: WgServices, said: Dictionary
) -> void:
	look = look_config
	frame = studio_frame
	texts = services.texts
	save = services.save
	pokemon = services.pokemon
	words = said


## Reads, as the game starts, the fonts and pictures the save and load
## screens draw (foundation: Screens). A game's player sheet and its
## party's icons depend on its file: read when its card first shows.
static func prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


## The slots the reference shows a card for: each up to the last game
## written, then a free one, within the `save` config's maximum.
static func card_slots(save_service: WgSaveService) -> Array[int]:
	var shown := save_service.slots()
	var last := 0
	for number in shown:
		if save_service.has(number):
			last = number
	return shown.slice(0, mini(last + 1, shown.size()))


## Builds the five cards on `parent`.
func build(parent: Control) -> void:
	for place in range(FIRST_PLACE, FIRST_PLACE + PLACES):
		var card := Control.new()
		card.name = "Card%d" % (place - FIRST_PLACE)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.position = _place_at(place)
		parent.add_child(card)
		cards.append(card)
		frame.sprite(card, "", Vector2.ZERO).name = "Box"
		var cursor := frame.sprite(card, "", CURSOR_AT)
		cursor.name = "Cursor"
		frame.sprite(card, "", Vector2.ZERO).name = "Player"
		_text(card, "Name", NAME_AT, NAME_COLOR)
		_text(card, "Title", TITLE_AT, 0)
		_text(card, "Note", NOTE_AT, NOTE_COLOR)
		_text(card, "Place", PLACE_AT, 0)
		for row: Array in [["Badges", 0], ["Pokedex", 1], ["Time", 2]]:
			var y: int = INFO_Y + 16 * row[1]
			_text(card, row[0] + "Word", Vector2(INFO_X, y), INFO_COLOR)
			_text(card, row[0], Vector2(INFO_RIGHT, y), INFO_COLOR)
		for at in ICONS:
			frame.sprite(card, "", Vector2.ZERO).name = "Icon%d" % at


## Wires each card to the pointer (feature 44): `on_point` and `on_click`
## are given the card's place from the middle one, 0.
func listen(on_point: Callable, on_click: Callable) -> void:
	for at in cards.size():
		var place := FIRST_PLACE + at
		_Pointer.listen(cards[at], on_point.bind(place), on_click.bind(place))


## What the pointer does on the card at `place` (0 the middle one), over it
## or, `clicked`, pressing it: `step`, the places the row slides, and
## `confirm`, true to choose the middle card. Over a card, nothing: the row
## sliding under a still pointer would slide it again. A click on the
## middle card chooses it; on another, the row slides to it.
static func pointer_act(place: int, clicked: bool) -> Dictionary:
	if not clicked:
		return {"step": 0, "confirm": false}
	return {"step": place, "confirm": place == 0}


## Fills every card from the games, the chosen one in the middle; its
## cursor blinks from its first drawing.
func fill() -> void:
	for at in cards.size():
		_fill_card(cards[at], index + FIRST_PLACE + at)
		cards[at].position = _place_at(FIRST_PLACE + at)
	_blink = 0.0
	_show_cursor()


## Moves the chosen card `step` places (from the last, the first; from the
## first, the last), the cards sliding there; false if there is none to go
## to.
func move(step: int) -> bool:
	if slots.size() <= 1:
		return false
	index = wrapi(index + step, 0, slots.size())
	_step = step
	_slide = MOVE_SECONDS
	_show_cursor()
	return true


## True while the cards slide: keys wait.
func is_moving() -> bool:
	return _slide > 0.0


## The slot of the chosen card; 0 if none.
func selected() -> int:
	return slots[index] if index < slots.size() else 0


func advance(delta: float) -> void:
	_clock += delta
	if _slide > 0.0:
		_slide = maxf(_slide - delta, 0.0)
		var moved := roundi(SPACING * (1.0 - _slide / MOVE_SECONDS)) * -_step
		for at in cards.size():
			cards[at].position = _place_at(FIRST_PLACE + at) + Vector2(moved, 0)
		if _slide <= 0.0:
			fill()
	else:
		_blink += delta
		_show_cursor()
	for card: Control in _icons:
		_show_icons(card)


## The card at place `place` of the row: its game, a free slot, a damaged
## file, or none.
func state_of(at: int) -> State:
	if at < 0 or at >= slots.size():
		return State.HIDDEN
	var summary := save.summary(slots[at])
	if summary.is_empty():
		return State.NEW
	return State.DAMAGED if summary.get("damaged", false) else State.GAME


func _fill_card(card: Control, at: int) -> void:
	var state := state_of(at)
	card.visible = state != State.HIDDEN
	_icons.erase(card)
	if state == State.HIDDEN:
		return
	var game := state == State.GAME
	var box := card.get_node(^"Box") as TextureRect
	box.texture = frame.picture(
		(
			"load/box_main"
			if game
			else ("load/box_new" if state == State.NEW else "load/box_corrupted")
		)
	)
	box.size = box.texture.get_size() if box.texture != null else Vector2.ZERO
	# The pointer finds the card over its box.
	card.size = box.size
	var cursor := card.get_node(^"Cursor") as TextureRect
	cursor.set_meta(
		&"sheet", frame.picture("load/cursor_main" if game else "load/cursor_corrupted_new")
	)
	for child: Node in card.get_children():
		if child != box and child != cursor:
			(child as CanvasItem).visible = game
	var note := card.get_node(^"Note") as Label
	note.visible = not game
	if not game:
		_centre(note, texts.label(words["new" if state == State.NEW else "damaged"]))
		return
	var summary := save.summary(slots[at])
	_centre(card.get_node(^"Title") as Label, texts.label(words["title"], {"slot": slots[at]}))
	_show_player(card, summary)
	var name_label := card.get_node(^"Name") as Label
	_write(name_label, str(summary.get("name", "")))
	name_label.position.x = (_Text.centred_x(NAME_AT.x, 0, _Text.width_of(look, name_label.text)))
	_write(card.get_node(^"Place") as Label, _place_of(summary))
	var seconds := int(float(summary.get("seconds", 0.0)))
	var values := [
		str(int(summary.get("badges", 0))),
		str(int(summary.get("pokedex", 0))),
		"%02d:%02d" % [seconds / 3600, (seconds / 60) % 60],
	]
	for row: Array in [["Badges", "badges", 0], ["Pokedex", "pokedex", 1], ["Time", "time", 2]]:
		_write(card.get_node(row[0] + "Word") as Label, texts.label(words[row[1]]))
		var value := card.get_node(row[0]) as Label
		_write(value, values[row[2]])
		value.position.x = INFO_RIGHT - _Text.width_of(look, value.text)
	_set_icons(card, summary.get("party", []) as Array if summary.get("party") is Array else [])


## Where a game was left: its zone's name, else its zone, else its map.
func _place_of(summary: Dictionary) -> String:
	return str(WgSaveScreen.describe(summary, texts)["place"])


func _show_player(card: Control, summary: Dictionary) -> void:
	var player := card.get_node(^"Player") as TextureRect
	var path := str(summary.get("character", ""))
	var sheet := (
		load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
	)
	player.texture = _Frame.cell(sheet, 0, 4, 4)
	if player.texture == null:
		player.visible = false
		return
	var size := player.texture.get_size()
	player.size = size
	player.position = PLAYER_AT - Vector2(floorf(size.x / 2.0), size.y)


func _set_icons(card: Control, party: Array) -> void:
	var shown: Array = []
	for at in ICONS:
		var icon := card.get_node(NodePath("Icon%d" % at)) as TextureRect
		var entry: Dictionary = party[at] if at < party.size() and party[at] is Dictionary else {}
		var sheet := _icon_of(entry)
		icon.visible = sheet != null
		var drawings := 1
		var step := 0.0
		if sheet != null:
			drawings = maxi(sheet.get_width() / maxi(sheet.get_height(), 1), 1)
			var rate := float(entry.get("hp_rate", 1.0))
			var egg := bool(entry.get("egg", false))
			step = WgPartyPlace.icon_step_of(
				StringName(str(entry.get("status", ""))), rate, rate > 0.0 and not egg
			)
			var width := sheet.get_width() / drawings
			icon.size = Vector2(width, sheet.get_height())
			icon.position = (
				ICONS_AT
				+ Vector2(ICON_STEP * at, 0)
				- Vector2(floorf(width / 2.0), floorf(sheet.get_height() / 2.0))
			)
		shown.append([sheet, drawings, step])
	_icons[card] = shown
	_show_icons(card)


## A Pokémon's icon from its summary; null for none, or for a species
## the game no longer has.
func _icon_of(entry: Dictionary) -> Texture2D:
	if entry.is_empty() or pokemon == null:
		return null
	var made := WgPokemon.new()
	made.species = StringName(str(entry.get("species", "")))
	made.form = int(entry.get("form", 0))
	made.set_shiny(bool(entry.get("shiny", false)))
	made.gender = WgPokemon.Gender.FEMALE if entry.get("female", false) else WgPokemon.Gender.MALE
	made.steps_left = 1 if entry.get("egg", false) else 0
	if made.species.is_empty() or not pokemon.bind(made):
		return null
	return made.picture(&"icon")


func _show_icons(card: Control) -> void:
	var shown: Array = _icons.get(card, [])
	for at in shown.size():
		var given: Array = shown[at]
		var icon := card.get_node(NodePath("Icon%d" % at)) as TextureRect
		var sheet := given[0] as Texture2D
		if sheet == null:
			continue
		var drawings: int = given[1]
		var step: float = given[2]
		var drawing := int(_clock / step) % drawings if step > 0.0 and drawings > 1 else 0
		var cut := icon.texture as AtlasTexture
		if cut == null or cut.atlas != sheet:
			cut = AtlasTexture.new()
			cut.atlas = sheet
		cut.region = Rect2(drawing * icon.size.x, 0, icon.size.x, sheet.get_height())
		icon.texture = cut


## The cursor round the middle card, still; its drawing of the blink.
func _show_cursor() -> void:
	for at in cards.size():
		var cursor := cards[at].get_node(^"Cursor") as TextureRect
		cursor.visible = at == -FIRST_PLACE and _slide <= 0.0
		if not cursor.visible:
			continue
		var row := 1 if fposmod(_blink, BLINK_SECONDS * 2) >= BLINK_SECONDS else 0
		var cut := (
			_Frame.cell(cursor.get_meta(&"sheet", null) as Texture2D, row, 1, 2) as AtlasTexture
		)
		cursor.texture = cut
		cursor.size = cut.region.size if cut != null else Vector2.ZERO


func _place_at(place: int) -> Vector2:
	return BASE + Vector2(SPACING * place, 0)


func _text(card: Control, node_name: String, at: Vector2, color: int) -> void:
	frame.label(card, at, 0, HORIZONTAL_ALIGNMENT_LEFT, color, "0", false, 16).name = node_name


func _write(written: Label, text: String) -> void:
	written.text = text
	_Look.follow_shadow(written)


## Writes `text` centred in the card's width, as the reference centres it.
func _centre(written: Label, text: String) -> void:
	_write(written, text)
	written.position.x = _Text.centred_x(0, CARD_WIDTH, _Text.width_of(look, text))
