## Studio's move reminder (feature 29): the engine's move reminder drawn as
## the reference draws it, every number read from its code. The background
## drifts; `summary/remind` over it; at the top the Pokémon's name, gender,
## level, icon (its drawings going round as the party's) and stats, the
## nature's raised and lowered ones coloured; five rows of moves down the
## left, each its selector, type, name and PP; the move under the cursor's
## type, category, power, accuracy and description; the four key buttons
## at the bottom, each clickable, and the bottom line asking which move to
## learn. What it shows and does stays the engine's. Point
## `wildgrass/screens/move_reminder` to its scene.
class_name WgStudioMoveReminderScreen
extends WgMoveReminderScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The pictures the reminder draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"team/win_txt",
	"summary/remind",
	"summary/remind_selector",
	"skill_categories",
	"battlebar_gender",
]
## The first row's corner, and how far each next one stands below it.
const ROW_AT := Vector2(12, 42)
const ROW_STEP := 32
## The reference's grid, as the summary's: two columns, a line every 16
## pixels; the move's details stand this much lower than the summary's.
const COLUMNS: Array[int] = [114, 211]
const COLUMN_WIDTH := 95
const FIRST_LINE := 19
const LINE := 16
const INFO_DROP := 71
## The icon's middle.
const ICON_AT := Vector2(94, 20)
## The stats, as the reference lists them: line and column each.
const STAT_PLACES: Dictionary[StringName, Vector2i] = {
	&"hp": Vector2i(1, 0),
	&"attack": Vector2i(2, 0),
	&"defense": Vector2i(3, 0),
	&"special_attack": Vector2i(1, 1),
	&"special_defense": Vector2i(2, 1),
	&"speed": Vector2i(3, 1),
}
## A stat's name, the nature raising it or lowering it; HP's never.
const RAISED_COLOR := 22
const LOWERED_COLOR := 23
## The key buttons' keys: confirm, down, up, cancel (cells of
## `pokedex/key_short`).
const KEY_CELLS: Array[int] = [2, 46, 45, 23]
## A key button pressed: its picture's row in `pokedex/buttons`.
const PRESSED_ROW := 20.0

@export_group("Texts")
## The key buttons' words, as Studio's (a key's picture beside each).
@export var button_select_text := "wg.summary.button_select"
@export var button_next_text := "wg.summary.button_next"
@export var button_previous_text := "wg.reminder.button_previous"
@export var button_quit_text := "wg.summary.button_quit"
@export var nature_text := "wg.summary.nature"
@export var stat_texts: Dictionary[StringName, String] = {
	&"hp": "wg.summary.hp",
	&"attack": "wg.summary.attack",
	&"defense": "wg.summary.defense",
	&"special_attack": "wg.summary.special_attack",
	&"special_defense": "wg.summary.special_defense",
	&"speed": "wg.summary.speed",
}

var look: WgStudioLookConfig

var _frame: _Frame
## The icon's sheet, its drawings, how long each stays, the one shown.
var _sheet: Texture2D
var _drawings := 1
var _step := 0.0
var _drawing := 0
var _icon_clock := 0.0


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures as the frame finds them and the types' sheet of the
## language; the reminder's first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	_Look.font(look_config, "20")
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	WgStudioSummaryScreen.types_sheet(look_config, language)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	texts = services.texts
	_frame = _Frame.new(look, texts)
	_build()
	super._on_open(args)


func _process(delta: float) -> void:
	if _frame != null:
		_frame.advance(delta)
	if _step > 0.0 and _drawings > 1:
		_icon_clock += delta
		while _icon_clock >= _step:
			_icon_clock -= _step
			_drawing = (_drawing + 1) % _drawings
			_show_drawing()
	super._process(delta)


## The rows are the look's own.
func _pointer_row(slot: int) -> Control:
	return part("Rows/Move%d" % slot) as Control


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## Shows the Pokémon, the moves shown and the one under the cursor.
func refresh() -> void:
	if _frame == null:
		return
	_show_pokemon()
	for at in SHOWN:
		var row := part("Rows/Move%d" % at) as Control
		var found: WgMove = (
			maker.move_of(moves[offset + at]) if offset + at < moves.size() else null
		)
		row.visible = found != null
		if found == null:
			continue
		(row.get_node(^"Type") as TextureRect).texture = _type_cell(found.type)
		_write("Rows/Move%d/Name" % at, _label(found.name))
		_write("Rows/Move%d/Pp" % at, str(found.pp))
	_show_info(maker.move_of(moves[cursor]) if cursor < moves.size() else null)
	_show_cursor()


## The selector on the row under the cursor.
func _show_cursor() -> void:
	for at in SHOWN:
		(part("Rows/Move%d/Selector" % at) as CanvasItem).visible = offset + at == cursor


func _show_info(shown: WgMove) -> void:
	if _frame == null:
		return
	for path: String in ["Power", "Accuracy", "Description", "Type", "Category"]:
		(part("Info/" + path) as CanvasItem).visible = shown != null
	if shown == null:
		return
	_write("Info/Power", str(shown.power) if shown.power > 0 else _label(none_text), true)
	_write("Info/Accuracy", str(shown.accuracy) if shown.accuracy > 0 else _label(none_text), true)
	_write("Info/Description", _Text.wrapped(look, _label(shown.description), 195))
	(part("Info/Type") as TextureRect).texture = _type_cell(shown.type)
	(part("Info/Category") as TextureRect).texture = _Frame.cell(
		_frame.picture("skill_categories"), shown.category, 1, 3
	)


## Asks which move to learn on the bottom line, the key buttons it covers
## hidden, or takes it away.
func _show_help(shown: bool) -> void:
	super._show_help(shown)
	if _frame != null:
		_frame.show_line(
			_label(which_text, {"pokemon": _label(pokemon.display_name())}) if shown else ""
		)


func _on_input(event: InputEvent) -> bool:
	# The mouse moved takes the question away, as the reference's.
	if event is InputEventMouseMotion and not teaching:
		_show_help(false)
		return true
	return super._on_input(event)


func _show_pokemon() -> void:
	var name_text := _write("Top/Name", _label(pokemon.display_name()))
	var gender_mark := part("Top/Gender") as TextureRect
	gender_mark.texture = _Frame.cell(
		_frame.picture("battlebar_gender"),
		(
			1
			if pokemon.gender == WgPokemon.Gender.MALE
			else (2 if pokemon.gender == WgPokemon.Gender.FEMALE else 0)
		),
		3,
		1
	)
	gender_mark.position.x = 13 + _Text.width_of(look, name_text)
	var level_word := _write("Top/LevelWord", _label(level_text))
	(part("Top/Level") as Label).position.x = 14 + _Text.width_of(look, level_word)
	_write("Top/Level", str(pokemon.level))
	_set_icon()
	var nature: WgNature = pokemon.nature_data()
	_write(
		"Top/Nature",
		texts.label(nature_text, {"nature": _label(nature.name) if nature != null else ""})
	)
	for stat: StringName in STAT_PLACES:
		var factor := nature.factor(stat) if nature != null and stat != &"hp" else 100
		var name_shown := part("Top/" + String(stat)) as Label
		_frame.set_color(
			name_shown, 0 if factor == 100 else (RAISED_COLOR if factor > 100 else LOWERED_COLOR)
		)
		_Frame.follow_shadow_of(name_shown)
		_write(
			"Top/%sNumber" % stat,
			(
				"%d / %d" % [pokemon.hp, pokemon.max_hp()]
				if stat == &"hp"
				else str(pokemon.stat(stat))
			),
			true
		)


func _set_icon() -> void:
	_sheet = pokemon.picture(&"icon")
	_drawings = 1
	if _sheet != null and _sheet.get_height() > 0:
		_drawings = maxi(_sheet.get_width() / _sheet.get_height(), 1)
	_step = WgPartyPlace.icon_step(pokemon) if not pokemon.is_egg() else 0.0
	_drawing = 0
	_icon_clock = 0.0
	_show_drawing()


## The icon's drawing shown, its middle at `ICON_AT`, as the reference
## aligns it.
func _show_drawing() -> void:
	var icon_node := part("Top/Icon") as TextureRect
	icon_node.visible = _sheet != null
	if _sheet == null:
		return
	var width := _sheet.get_width() / _drawings
	var cut := AtlasTexture.new()
	cut.atlas = _sheet
	cut.region = Rect2(width * _drawing, 0, width, _sheet.get_height())
	icon_node.texture = cut
	icon_node.size = cut.region.size
	icon_node.position = ICON_AT - Vector2(width / 2, _sheet.get_height() / 2)


## Writes `text` in the label at `path`, its shadow too; right-aligned in
## its box as the reference. Returns the text.
func _write(path: String, text: String, right := false) -> String:
	var written := part(path) as Label
	written.text = text
	var box: Vector2 = written.get_meta(&"box")
	if right:
		written.position.x = box.x + box.y - _Text.width_of(look, text)
	_Look.follow_shadow(written)
	return text


## Type `id`'s cell of the types' sheet; null for a type without a row.
func _type_cell(id: Variant) -> Texture2D:
	var row := int(look.type_rows.get(str(id), 0))
	var sheet := WgStudioSummaryScreen.types_sheet(look, _frame.language)
	if row <= 0 or sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(
		Vector2(0, row * WgStudioSummaryScreen.TYPE_CELL.y), WgStudioSummaryScreen.TYPE_CELL
	)
	return cut


## A text in its box: at (`x`, `y`), `width` wide, in `color`; `name`
## under `parent`.
func _box_text(
	parent: Node,
	text_name: String,
	at: Vector2,
	width: int,
	color: int,
	wrap := false,
	align := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var made := _frame.label(parent, at, width, align, color, "0", wrap, 16)
	made.name = text_name
	made.set_meta(&"box", Vector2(at.x, width))
	if wrap:
		# Broken into lines by `wrapped`, as the reference breaks them.
		made.autowrap_mode = TextServer.AUTOWRAP_OFF
		for copy: Node in made.get_children():
			(copy as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	return made


## A grid line's text, `drop` lower: line `line`, column `column`, as the
## reference's `add_line`.
func _grid(parent: Node, text_name: String, line: int, column: int, color: int, drop := 0) -> Label:
	return _box_text(
		parent,
		text_name,
		Vector2(COLUMNS[column], FIRST_LINE + line * LINE + drop),
		COLUMN_WIDTH,
		color
	)


func _holder(holder_name: String) -> Control:
	var made := Control.new()
	made.name = holder_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	return made


func _build() -> void:
	_frame.add_background(self)
	_frame.sprite(self, "summary/remind", Vector2.ZERO).name = "Picture"
	_build_top()
	# The move's details' words, then the details.
	var words := _holder("Words")
	for word: Array in [
		["Type", 0, 0, type_text],
		["Category", 1, 0, category_text],
		["Power", 0, 1, power_text],
		["Accuracy", 1, 1, accuracy_text]
	]:
		var made := _grid(words, word[0], word[1], word[2], 0, INFO_DROP)
		made.text = _label(word[3])
		_Look.follow_shadow(made)
	var details := _holder("Info")
	_grid(details, "Power", 0, 1, 1, INFO_DROP)
	_grid(details, "Accuracy", 1, 1, 1, INFO_DROP)
	_box_text(
		details, "Description", Vector2(COLUMNS[0], FIRST_LINE + 2 * LINE + INFO_DROP), 195, 1, true
	)
	_frame.sprite(details, "", Vector2(175, 21 + INFO_DROP)).name = "Type"
	_frame.sprite(details, "", Vector2(175, 37 + INFO_DROP)).name = "Category"
	var rows := _holder("Rows")
	for at in SHOWN:
		var row := Control.new()
		row.name = "Move%d" % at
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.position = ROW_AT + Vector2(0, ROW_STEP * at)
		rows.add_child(row)
		var selector := _frame.sprite(row, "summary/remind_selector", Vector2(-2, 0))
		selector.name = "Selector"
		# The pointer finds the row by its selector's size.
		row.size = selector.size
		_frame.sprite(row, "", Vector2(0, 17)).name = "Type"
		_box_text(row, "Name", Vector2(2, 0), 110, 0)
		var pp_word := _box_text(row, "PpWord", Vector2(34, 16), 110, 0)
		pp_word.text = _label(pp_text)
		_Look.follow_shadow(pp_word)
		_box_text(row, "Pp", Vector2(34, 16), 60, 1, false, HORIZONTAL_ALIGNMENT_CENTER)
	# Its own clicks: X and Y go down and up, as the reference's.
	_frame.add_keys(
		self,
		[button_select_text, button_next_text, button_previous_text, button_quit_text],
		KEY_CELLS,
		false
	)
	for at in 4:
		var key := part("Keys/Key%d" % at) as Control
		key.mouse_filter = Control.MOUSE_FILTER_STOP
		key.gui_input.connect(_on_key_input.bind(at))
	_frame.add_line(self)
	# The engine's own nodes: none here, but the question's line.
	pokemon_name = ^"None"
	pokemon_level = ^"None"
	list = ^"None"
	info = ^"None"
	help = ^"Line"


func _build_top() -> void:
	var top := _holder("Top")
	_box_text(top, "Name", Vector2(11, 8), 100, 9)
	_frame.sprite(top, "", Vector2(0, 10)).name = "Gender"
	_box_text(top, "LevelWord", Vector2(11, 22), 60, 9)
	_box_text(top, "Level", Vector2(14, 22), 95, 11)
	_frame.sprite(top, "", ICON_AT).name = "Icon"
	_grid(top, "Nature", 0, 0, 0)
	for stat: StringName in STAT_PLACES:
		var place := STAT_PLACES[stat]
		var made := _grid(top, String(stat), place.x, place.y, 0)
		made.text = _label(stat_texts.get(stat, ""))
		_Look.follow_shadow(made)
		_grid(top, "%sNumber" % stat, place.x, place.y, 1)


## A click on a key button, as the reference's: pressed, it shows pressed;
## released on it, its key's action: teach, next, previous, quit.
func _on_key_input(event: InputEvent, at: int) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or teaching:
		return
	var key := part("Keys/Key%d" % at) as TextureRect
	var cut := key.texture as AtlasTexture
	if cut != null:
		cut.region.position.y = PRESSED_ROW if click.pressed else 0.0
	if click.pressed or not Rect2(Vector2.ZERO, key.size).has_point(click.position):
		return
	_show_help(false)
	match at:
		0:
			_teach()
		1:
			move_cursor(cursor + 1)
		2:
			move_cursor(cursor - 1)
		3:
			close()
