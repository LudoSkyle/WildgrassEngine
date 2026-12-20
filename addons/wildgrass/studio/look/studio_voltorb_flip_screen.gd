## Studio's Voltorb Flip: the engine's game drawn as the reference draws
## it, on 320 × 240. `voltorbflip/empty_board` under it all; the title, the
## coins, the round's coins and the level in bold, font 20 at 22; each
## column's and row's points and Voltorbs in `voltorbflip/numbers`; the
## cards (`voltorbflip/tiles`) narrowing and widening as they turn, their
## memo marks (`voltorbflip/markers`); the memo's four marks
## (`voltorbflip/memo_tiles`) and its last row (`voltorbflip/memo_button`);
## the cursor gliding from cell to cell; a card's points or a Voltorb's
## blast (`voltorbflip_number`, `voltorbflip_explode`); the black veil
## (`transparent_black`) over it all while asking to play. What it shows
## and does stays the engine's. Point `wildgrass/screens/voltorb_flip` to
## its scene.
class_name WgStudioVoltorbFlipScreen
extends WgVoltorbFlipScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")

## The pictures the game draws, read as the game starts.
const PICTURES: Array[String] = [
	"voltorbflip/empty_board",
	"voltorbflip/tiles",
	"voltorbflip/markers",
	"voltorbflip/memo_tiles",
	"voltorbflip/memo_button",
	"voltorbflip/numbers",
	"voltorbflip_number",
	"voltorbflip_explode",
	"transparent_black",
]
## The board's corner, a cell's step; a card's corner in its cell, and the
## point it turns about.
const BOARD_AT := Vector2(6, 42)
const CELL := 32
const CARD_IN_CELL := Vector2(3, 3)
const CARD_PIVOT := Vector2(14, 14)
## The memo's corner and a row's step; a mark's corner in its row.
const MEMO_AT := Vector2(199, 44)
const MEMO_ROW := 23
const MARK_IN_ROW := Vector2(3, 2)
## The quit button's corner.
const QUIT_AT := Vector2(166, 202)
## The columns' first counter and the rows' first one; the units and the
## Voltorbs from the tens.
const COLUMN_COUNTER_AT := Vector2(18, 204)
const ROW_COUNTER_AT := Vector2(178, 44)
const UNITS_STEP := Vector2(7, 0)
const VOLTORBS_STEP := Vector2(7, 13)
## The texts: their boxes, font, size and colors.
const TITLE_BOX := Rect2(0, 0, 320, 35)
const COINS_BOX := Rect2(227, 172, 81, 24)
const GAIN_BOX := Rect2(248, 203, 60, 24)
const LEVEL_BOX := Rect2(203, 203, 24, 24)
const TEXT_FONT := "20"
const TEXT_SIZE := 22
const TITLE_COLOR := 10
const NUMBERS_COLOR := 7
## The effects' frames and the point under the card they start from: a
## card's points, 4 frames; a blast, 8.
const POINTS_DRAWINGS := 4
const BLAST_DRAWINGS := 8
const POINTS_ORIGIN := Vector2(1, 2)
const BLAST_ORIGIN := Vector2(4, 5)

var look: WgStudioLookConfig

var _studio: _Frame
var _built := false


## Builds Studio's look as the game starts (foundation: Screens): its bold
## font and its pictures as the frame finds them; an opening then reads
## none.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Parts.bold_font(look_config, TEXT_FONT, TEXT_SIZE)
	_Look.image(look_config, look_config.skins_folder, "_colors")
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_studio = _Frame.new(look, services.texts)
	super._on_open(args)


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## Where the cursor stands on `cell`: the quit button, a memo row or a
## board cell.
static func cursor_at(cell: Vector2i) -> Vector2:
	if cell.y > SIDE - 1:
		return QUIT_AT
	if cell.x > SIDE - 1:
		return MEMO_AT + Vector2(0, MEMO_ROW * cell.y)
	return BOARD_AT + Vector2(cell) * CELL


## Where the pointer finds `cell`, as the reference's: a card's picture, a
## memo row's, the memo's off button's, or the quit button, drawn in the
## board, as big as the cursor.
func _cell_rect(cell: Vector2i) -> Rect2:
	if cell.y == QUIT_ROW:
		return Rect2(QUIT_AT, (part("cursor") as Control).size)
	if cell.x == MEMO_COLUMN:
		var row := part("memo/" + (str(cell.y) if cell.y < MARKS else "off")) as Control
		return Rect2(MEMO_AT + MARK_IN_ROW + row.position, row.size)
	var card := part("cards/%d" % WgVoltorbFlipBoard.place_of(cell.x, cell.y)) as Control
	return Rect2(card.position, (card.get_node(^"back") as Control).size)


## How wide card `place` is drawn, 0 to 1: narrowing in its turn's first 8
## frames, widening in its last 8, its new face shown; whole when still,
## its frames at 0.
func card_width(place: int) -> float:
	var frames := turned[place]
	return 1.0 - frames / 8.0 if frames <= TURN_FACE else (frames - TURN_FACE - 1) / 8.0


func _show() -> void:
	_build()
	_show_texts()
	_show_counters()
	_show_cards()
	_show_memo()
	_show_cursor()
	_show_effect()
	(part("veil") as CanvasItem).visible = veiled


## No Godot theme: the pictures are nodes.
func _draw() -> void:
	pass


func _build() -> void:
	if _built:
		return
	_built = true
	_studio.sprite(self, "voltorbflip/empty_board", Vector2.ZERO).name = "background"
	_bold("title", TITLE_BOX, TITLE_COLOR, true, false)
	_bold("coins", COINS_BOX, NUMBERS_COLOR, false, true)
	_bold("gain", GAIN_BOX, NUMBERS_COLOR, false, true)
	_bold("level", LEVEL_BOX, NUMBERS_COLOR, false, false)
	var counters := _holder(self, "counters", Vector2.ZERO)
	for line in SIDE:
		_add_counter(counters, "column%d" % line, COLUMN_COUNTER_AT + Vector2(CELL * line, 0))
		_add_counter(counters, "row%d" % line, ROW_COUNTER_AT + Vector2(0, CELL * line))
	var cards := _holder(self, "cards", Vector2.ZERO)
	for place in SIDE * SIDE:
		@warning_ignore("integer_division")
		var cell := Vector2(place / SIDE, place % SIDE)
		var card := _holder(cards, str(place), BOARD_AT + CARD_IN_CELL + cell * CELL)
		for side: String in ["back", "front"]:
			var shown := _studio.sprite(card, "", Vector2.ZERO)
			shown.name = side
			shown.pivot_offset = CARD_PIVOT
		for mark in MARKS:
			_studio.sprite(card, "", -CARD_IN_CELL).name = "mark%d" % mark
	var memo_rows := _holder(self, "memo", MEMO_AT + MARK_IN_ROW)
	for mark in MARKS:
		_studio.sprite(memo_rows, "", Vector2(0, MEMO_ROW * mark)).name = str(mark)
	_studio.sprite(memo_rows, "", Vector2(-1, MEMO_ROW * MARKS)).name = "off"
	_studio.sprite(self, "", Vector2.ZERO).name = "cursor"
	_studio.sprite(self, "", Vector2.ZERO).name = "effect"
	_studio.sprite(self, "transparent_black", Vector2.ZERO).name = "veil"


func _holder(parent: Node, holder_name: String, at: Vector2) -> Control:
	var made := Control.new()
	made.name = holder_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.position = at
	parent.add_child(made)
	return made


func _bold(text_name: String, box: Rect2, color: int, centred: bool, right: bool) -> void:
	var written := _Parts.add_bold(
		_studio,
		self,
		box.position,
		int(box.size.x),
		int(box.size.y),
		centred,
		right,
		color,
		TEXT_FONT,
		TEXT_SIZE
	)
	written.name = text_name


## A line's counter: its points' tens and units, its Voltorbs below.
func _add_counter(parent: Node, counter_name: String, at: Vector2) -> void:
	var counter := _holder(parent, counter_name, at)
	_studio.sprite(counter, "", Vector2.ZERO).name = "tens"
	_studio.sprite(counter, "", UNITS_STEP).name = "units"
	_studio.sprite(counter, "", VOLTORBS_STEP).name = "voltorbs"


func _show_texts() -> void:
	var texts := services.texts
	_Parts.set_bold(part("title") as Control, texts.label(title_text).to_upper(), look)
	_Parts.set_bold(part("coins") as Control, "%07d" % coins_shown, look)
	_Parts.set_bold(part("gain") as Control, "%05d" % gain_shown, look)
	_Parts.set_bold(
		part("level") as Control, texts.label(level_label_text, {"level": level_shown}), look
	)


func _show_counters() -> void:
	for line in SIDE:
		_show_counter(
			"column%d" % line, board.points_in_column(line), board.voltorbs_in_column(line)
		)
		_show_counter("row%d" % line, board.points_in_row(line), board.voltorbs_in_row(line))


func _show_counter(counter_name: String, counted_points: int, voltorbs_counted: int) -> void:
	var sheet := _studio.picture("voltorbflip/numbers")
	var counter := part("counters/" + counter_name)
	@warning_ignore("integer_division")
	_cut(counter.get_node(^"tens"), sheet, counted_points / 10, 10, 1)
	_cut(counter.get_node(^"units"), sheet, counted_points % 10, 10, 1)
	_cut(counter.get_node(^"voltorbs"), sheet, voltorbs_counted, 10, 1)


func _show_cards() -> void:
	var tiles := _studio.picture("voltorbflip/tiles")
	var markers := _studio.picture("voltorbflip/markers")
	for place in SIDE * SIDE:
		var card := part("cards/%d" % place)
		var back := card.get_node(^"back") as TextureRect
		var front := card.get_node(^"front") as TextureRect
		_cut(back, tiles, 0, 5, 1)
		var worth := board.cards[place]
		_cut(front, tiles, 1 if worth == WgVoltorbFlipBoard.VOLTORB else worth + 1, 5, 1)
		back.visible = not faces[place]
		front.visible = faces[place]
		var width := card_width(place)
		back.scale = Vector2(width, 1)
		front.scale = Vector2(width, 1)
		for mark in MARKS:
			var shown := card.get_node("mark%d" % mark) as TextureRect
			_cut(shown, markers, 2 + mark, 6, 1)
			shown.visible = marks[place] & (1 << mark) != 0


func _show_memo() -> void:
	var sheet := _studio.picture("voltorbflip/memo_tiles")
	for mark in MARKS:
		_cut(part("memo/%d" % mark), sheet, mark + (MARKS if memo == mark else 0), MARKS, 2)
	_cut(
		part("memo/off"), _studio.picture("voltorbflip/memo_button"), 0 if is_marking() else 1, 2, 1
	)


## The cursor where its glide stands: from its last cell to its new one in
## 8 frames, the first one still.
func _show_cursor() -> void:
	var cursor_shown := part("cursor") as TextureRect
	_cut(cursor_shown, _studio.picture("voltorbflip/markers"), 1 if is_marking() else 0, 6, 1)
	var to := cursor_at(cursor)
	if cursor_moved < 0:
		cursor_shown.position = to
		return
	var from := cursor_at(cursor_from)
	var gone := maxi(cursor_moved - 1, 0) / float(CURSOR_FRAMES)
	cursor_shown.position = (from + (to - from) * gone).floor()


## A card's points or a Voltorb's blast over the card turned, its drawing
## the effect's; its frames cut as the reference cuts them, whole pixels.
func _show_effect() -> void:
	var shown := part("effect") as TextureRect
	shown.visible = effect != Effect.NONE
	if effect == Effect.NONE:
		return
	var blast := effect == Effect.BLAST
	var sheet := _studio.picture("voltorbflip_explode" if blast else "voltorbflip_number")
	var drawings := BLAST_DRAWINGS if blast else POINTS_DRAWINGS
	_cut(shown, sheet, effect_drawing, drawings, 1)
	if sheet == null:
		return
	@warning_ignore("integer_division")
	var drawn := Vector2i(sheet.get_width() / drawings, sheet.get_height())
	@warning_ignore("integer_division")
	var origin := (BLAST_ORIGIN if blast else POINTS_ORIGIN) + Vector2(drawn / 4)
	@warning_ignore("integer_division")
	var cell := Vector2(effect_place / SIDE, effect_place % SIDE)
	shown.position = BOARD_AT + CARD_IN_CELL + cell * CELL - origin


## Shows cell `index` of `sheet`, `columns` × `rows` cells of whole pixels,
## on `shown`; nothing without the sheet.
static func _cut(shown: Node, sheet: Texture2D, index: int, columns: int, rows: int) -> void:
	var drawn := shown as TextureRect
	if sheet == null:
		drawn.texture = null
		return
	@warning_ignore("integer_division")
	var size := Vector2i(sheet.get_width() / columns, sheet.get_height() / rows)
	var cut := drawn.texture as AtlasTexture
	if cut == null or cut.atlas != sheet:
		cut = AtlasTexture.new()
		cut.atlas = sheet
		drawn.texture = cut
	@warning_ignore("integer_division")
	cut.region = Rect2(Vector2i(index % columns, index / columns) * size, size)
	drawn.size = Vector2(size)
