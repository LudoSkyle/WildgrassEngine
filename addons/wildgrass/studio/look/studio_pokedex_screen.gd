## Studio's Pokédex list (feature 27): the engine's Pokédex drawn as the
## reference draws it, on 320 × 240, every number read from the reference's
## code. The background drifts; six buttons (`pokedex/but_list`) a row each,
## the cursor's further left and lit, the others behind
## `pokedex/but_listshadow`, the cursor on the third once the list is long
## and the first ones empty near the top; the arrow before the cursor's,
## its half-second step; the scroll bar; the frame; the face panel (the
## species' front picture and name); the species seen and caught, their
## words in bold; the key buttons at the bottom. Its pictures come from the
## look's `interface_folder` (`WgStudioLookConfig`).
class_name WgStudioPokedexScreen
extends WgPokedexScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")
const _LevelUp := preload("res://addons/wildgrass/party/level_up_screen.gd")

## The buttons: the cursor's left edge and the others', the first's top,
## each the next's this far above.
const SELECTED_X := 147
const UNSELECTED_X := 163
const FIRST_Y := 22
const ROW_HEIGHT := 40
## On a button: the catch mark, the icon's middle, the number and name.
const CATCH_AT := Vector2(119, 9)
const ICON_MIDDLE := Vector2(17, 15)
const NUMBER_AT := Vector2(35, 1)
const NAME_AT := Vector2(35, 16)
const TEXT_WIDTH := 116
## The list keeps the cursor on the third button once it has this many
## rows.
const LONG_LIST := 5
## The arrow: its left edge, how far below the button's top; it steps two
## pixels right and back each half second.
const ARROW_X := 127
const ARROW_BELOW := 11
const ARROW_STEP := 2
const ARROW_SECONDS := 0.5
## The scroll bar and its button: the button travels this far.
const SCROLL_AT := Vector2(309, 36)
const SCROLL_BUTTON_X := 308
const SCROLL_TOP := 41
const SCROLL_ROOM := 150
## The species seen and caught: the panel, each word's box, the count a
## gap after the word.
const COUNTS_AT := Vector2(0, 152)
const SEEN_AT := Vector2(2, 152)
const CAUGHT_AT := Vector2(2, 180)
const COUNT_BOX := Vector2(79, 26)
const COUNT_GAP := 4

@export_group("Texts")
## The key buttons' words: the entry, the list's other half, quit.
@export var button_infos_text := "wg.pokedex.button_infos"
@export var button_list_text := "wg.pokedex.button_list"
@export var button_quit_text := "wg.pokedex.button_quit"
## The counts' words.
@export var seen_text := "wg.pokedex.seen"
@export var caught_text := "wg.pokedex.caught"

var look: WgStudioLookConfig
## How far the arrow stands right of its place now (0 to 2).
var arrow_shift := 0
## The background's clock, given to the entry so it drifts on.
var drift_clock := 0.0

var _frame: _Frame
var _face: Control
var _arrow: TextureRect
var _scroll: TextureRect
var _scroll_button: TextureRect
var _arrow_clock := 0.0


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts and pictures; the Pokédex's first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	_Parts.prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	texts = services.texts
	_build()
	super._on_open(args)
	_Pointer.scroll_at_edges(self, _cards, _can_step)


func _process(delta: float) -> void:
	if _frame == null:
		return
	drift_clock += delta
	_frame.advance(delta)
	_arrow_clock += delta
	# The reference's arrow goes two pixels right in a quarter second and
	# back, drawn at the whole pixel it has reached.
	var phase := fposmod(_arrow_clock, ARROW_SECONDS) / (ARROW_SECONDS / 2)
	arrow_shift = int(ARROW_STEP * (phase if phase <= 1.0 else 2.0 - phase))
	if _arrow != null:
		_arrow.position.x = ARROW_X + arrow_shift


## Every node, in the reference's order: the background, the buttons, the
## scroll bar, the counts, the frame, the face panel, the arrow, the keys.
func _build() -> void:
	_frame.add_background(self)
	var cards := Control.new()
	cards.name = "List"
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards)
	_scroll = _frame.sprite(self, "pokedex/scroll", SCROLL_AT)
	_scroll.name = "Scroll"
	_scroll_button = _frame.sprite(_scroll, "pokedex/but_scroll", Vector2(-1, 0))
	_scroll_button.name = "Button"
	var counts := _frame.sprite(self, "pokedex/winnum", COUNTS_AT)
	counts.name = "Counts"
	for pair: Array in [["Seen", SEEN_AT, seen_text], ["Caught", CAUGHT_AT, caught_text]]:
		var at: Vector2 = pair[1] - COUNTS_AT
		var word := _Parts.add_bold(_frame, counts, at, int(COUNT_BOX.x), int(COUNT_BOX.y))
		word.name = pair[0] + "Word"
		_Parts.set_bold(word, texts.label(pair[2]), look)
		var count := _frame.label(
			counts,
			Vector2(_Parts.bold_width(look, texts.label(pair[2])) + COUNT_GAP, at.y),
			int(COUNT_BOX.x),
			HORIZONTAL_ALIGNMENT_LEFT,
			_Parts.WORDS_COLOR,
			"0",
			false,
			int(COUNT_BOX.y)
		)
		count.name = pair[0]
	_frame.sprite(self, "pokedex/frame", Vector2.ZERO).name = "Frame"
	_face = _Parts.add_face(_frame, self)
	_arrow = _frame.sprite(self, "pokedex/arrow", Vector2(ARROW_X, 0))
	_arrow.name = "Arrow"
	_frame.add_keys(self, [])
	# The engine's nodes it draws its own way.
	list = ^"List"
	scroll_bar = ^"None"
	header = ^"None"
	picture = ^"None"
	species_name = ^"None"
	hide_after_last_seen = false
	quiet_moves = true


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


func refresh() -> void:
	super.refresh()
	if _frame == null:
		return
	_write("Counts/Seen", str(pokedex.seen_count()))
	_write("Counts/Caught", str(pokedex.caught_count()))


func _write(path: String, text: String) -> void:
	var written := part(path) as Label
	written.text = text
	_Frame.follow_shadow_of(written)


## A button: `pokedex/but_list`, the catch mark, the icon, the number and
## the name, `pokedex/but_listshadow` over it unless under the cursor.
func _make_card() -> Control:
	var card := TextureRect.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.stretch_mode = TextureRect.STRETCH_KEEP
	card.texture = _frame.picture("pokedex/but_list")
	if card.texture != null:
		card.size = card.texture.get_size()
	_frame.sprite(card, "pokedex/catch", CATCH_AT).name = "Catch"
	var icon := _frame.sprite(card, "", ICON_MIDDLE)
	icon.name = "Icon"
	for pair: Array in [["Number", NUMBER_AT], ["Name", NAME_AT]]:
		var written := _frame.label(
			card, pair[1], TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, _Parts.WORDS_COLOR, "0", false, 16
		)
		written.name = pair[0]
	_frame.sprite(card, "pokedex/but_listshadow", Vector2.ZERO).name = "Shadow"
	return card


## As the reference: the number always, the icon and the name once seen,
## the catch mark once caught; nothing past the list's ends.
func _show_row(card: Control, row: Dictionary) -> void:
	card.visible = not row.is_empty()
	if row.is_empty():
		return
	var seen: bool = row["seen"]
	(card.get_node(^"Catch") as CanvasItem).visible = row["caught"]
	var icon := card.get_node(^"Icon") as TextureRect
	var form := species.form(row["species"], row["form"]) if seen else null
	icon.texture = _LevelUp.first_drawing(form.picture(&"icon")) if form != null else null
	icon.visible = icon.texture != null
	if icon.texture != null:
		icon.size = icon.texture.get_size()
		icon.position = ICON_MIDDLE - (icon.size / 2).floor()
	var found := species.find(row["species"]) if seen else null
	var number := card.get_node(^"Number") as Label
	number.text = figures_text(row)
	_Frame.follow_shadow_of(number)
	var shown_name := card.get_node(^"Name") as Label
	shown_name.text = texts.label(found.name) if found != null else ""
	_Frame.follow_shadow_of(shown_name)


func _show_selected(card: Control, is_selected: bool) -> void:
	var slot := card.get_index()
	card.position = Vector2(
		SELECTED_X if is_selected else UNSELECTED_X, FIRST_Y + ROW_HEIGHT * slot
	)
	(card.get_node(^"Shadow") as CanvasItem).visible = not is_selected
	if is_selected and _arrow != null:
		_arrow.position.y = card.position.y + ARROW_BELOW


## The face panel, the arrow, the scroll bar and the keys as the cursor
## stands.
func _show_species(row: Dictionary) -> void:
	if _frame == null:
		return
	var seen: bool = row.get("seen", false) and species.has(row.get("species", &""))
	_Parts.show_face(
		_face,
		species.find(row["species"]) if seen else null,
		species.form(row["species"], row["form"]) if seen else null,
		false,
		texts,
		look
	)
	var count := _rows.size()
	_arrow.visible = count > 0
	_scroll.visible = count > 1
	if count > 1:
		_scroll_button.position.y = SCROLL_TOP + SCROLL_ROOM * cursor / (count - 1) - SCROLL_AT.y
	# The entry greyed on a species not seen; the full list's key hidden
	# when no key turns it.
	var greyed: Array[bool] = [not seen, false, false, false]
	_frame.set_keys(
		[
			button_infos_text,
			null,
			(
				button_list_text
				if not str(pokedex.config().actions.get("list", "")).is_empty()
				else null
			),
			button_quit_text
		],
		_Frame.KEY_CELLS,
		greyed
	)


## A row's number in the font's own figures, three of them, as the
## reference writes it.
static func figures_text(row: Dictionary) -> String:
	var written := ""
	for digit in number_text(row):
		written += _Frame.figures(digit.to_int())
	return written


## As the reference: the first row in the first button while the list is
## short or the cursor on its first two rows, the first button empty;
## further, the cursor on the third.
func _first_in_view(at: int, _first: int) -> int:
	return -1 if _rows.size() < LONG_LIST or at < 2 else at - 2


## A step `direction` stays in the list, nothing running.
func _can_step(direction: int) -> bool:
	return _pointable(cursor + direction)


## The entry drifts on from the list's background.
func _entry_args() -> Dictionary:
	var args := super._entry_args()
	args["drift"] = drift_clock
	return args
