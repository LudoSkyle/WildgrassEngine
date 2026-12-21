## Studio's controls screen (feature 44): the engine's controls screen
## (`WgControlsScreen`) drawn as the reference draws it, on 320 × 240, every
## number read from the reference's code. The background drifts; the header
## `key_binding/overlay_<language>`; the frame `key_binding/cadre` at
## (3, 48), its top line the columns' words in colour 9; eight rows shown at
## once, 16 apart, the list scrolling with the cursor: the row's name, its
## description, four key pictures (`pokedex/key_short`) and the pad's
## (`pokedex/key_short_xbox`); the blue selector on the row, the red one on
## the cell. The cell awaiting a key blinks, "Press a key" on the bottom
## line. Reset is no row: Studio's Y key (`reset_action`) asks it, a key
## button at the bottom with the others, each showing its action's key as
## bound now. An input no picture shows is refused (`invalid_text`), as the
## reference takes only those.
class_name WgStudioControlsScreen
extends WgControlsScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The frame's corner; in it, the columns' left (name, description, keys),
## the top line's y and the first row's.
const FRAME_AT := Vector2(3, 48)
const NAME_X := 12
const DESCRIPTION_X := 72
const KEYS_X := 208
const TOP_Y := 5
const FIRST_Y := 26
## A row's height, a key picture's width; the rows shown at once.
const ROW_STEP := 16
const KEY_STEP := 16
const SHOWN := 8
## A text's box, as the reference gives it; a description is cut where the
## keys start.
const TEXT_WIDTH := 100
const DESCRIPTION_WIDTH := KEYS_X - DESCRIPTION_X - 2
## Studio's colours of the top line and of the rows.
const TOP_COLOR := 9
const ROW_COLOR := 0
## The awaited cell shows this long, then hides as long.
const BLINK_SECONDS := 0.5
## The keys' cells in `pokedex/key_short` (10 × 5), by the key's place: the
## reference's keys, the keypad's figures as the row's; 49 a blank key.
const KEY_SHEET: Dictionary[Key, int] = {
	KEY_SPACE: 36,
	KEY_BACKSPACE: 37,
	KEY_ENTER: 38,
	KEY_SHIFT: 39,
	KEY_CTRL: 40,
	KEY_ALT: 41,
	KEY_ESCAPE: 42,
	KEY_LEFT: 43,
	KEY_RIGHT: 44,
	KEY_UP: 45,
	KEY_DOWN: 46,
}
const BLANK_KEY := 49
## The pad's cells in `pokedex/key_short_xbox` (8 × 5), by Godot's button;
## the triggers pushed; 32 a blank button.
const PAD_SHEET: Dictionary[JoyButton, int] = {
	JOY_BUTTON_A: 0,
	JOY_BUTTON_B: 1,
	JOY_BUTTON_X: 2,
	JOY_BUTTON_Y: 3,
	JOY_BUTTON_DPAD_DOWN: 4,
	JOY_BUTTON_DPAD_RIGHT: 5,
	JOY_BUTTON_DPAD_UP: 6,
	JOY_BUTTON_DPAD_LEFT: 7,
	JOY_BUTTON_BACK: 8,
	JOY_BUTTON_START: 9,
	JOY_BUTTON_LEFT_SHOULDER: 10,
	JOY_BUTTON_RIGHT_SHOULDER: 11,
	JOY_BUTTON_LEFT_STICK: 14,
	JOY_BUTTON_RIGHT_STICK: 15,
}
const TRIGGER_SHEET: Dictionary[JoyAxis, int] = {
	JOY_AXIS_TRIGGER_LEFT: 12,
	JOY_AXIS_TRIGGER_RIGHT: 13,
}
const BLANK_PAD := 32

## The pictures the screen draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"team/win_txt",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"pokedex/key_short_xbox",
	"key_binding/cadre",
	"key_binding/overlay_",
	"key_binding/selecteur_blue",
	"key_binding/selecteur_red",
]

## The action that asks to reset: Studio's Y.
@export var reset_action := "ui_focus_prev"

@export_group("Studio texts")
## The top line: the columns' words.
@export var column_key_text := "wg.controls.column_key"
@export var column_description_text := "wg.controls.column_description"
@export var column_binding_text := "wg.controls.column_binding"
## The key buttons' words: confirm, right, reset, cancel; cancel's while a
## key is awaited.
@export var key_change_text := "wg.controls.key_change"
@export var key_select_text := "wg.controls.key_select"
@export var key_reset_text := "wg.controls.key_reset"
@export var key_quit_text := "wg.controls.key_quit"
@export var key_cancel_text := "wg.controls.key_cancel"
## Said for an input no picture shows.
@export var invalid_text := "wg.controls.invalid"

var look: WgStudioLookConfig
## The first row shown.
var first := 0

var _frame: _Frame
var _clock := 0.0
var _list: Control
var _row_selector: TextureRect
var _cell_selector: TextureRect


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures and the colours' palette; the first opening then
## reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


## The cell of `event`, a key, in `pokedex/key_short`: by the key the
## player's keyboard shows there, else by its place; -1 for a key the sheet
## lacks.
static func key_cell(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null:
		return -1
	var place := WgControlsService._code(key)
	var shown := WgControlsService._shown_code(place)
	for code: Key in [shown, place]:
		if code >= KEY_A and code <= KEY_Z:
			return code - KEY_A
		if code >= KEY_0 and code <= KEY_9:
			return 26 + code - KEY_0
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			return 26 + code - KEY_KP_0
		if KEY_SHEET.has(code):
			return KEY_SHEET[code]
	return -1


## The cell of `event`, a pad's, in `pokedex/key_short_xbox`; -1 for a
## button or a push the sheet lacks.
static func pad_cell(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		return PAD_SHEET.get((event as InputEventJoypadButton).button_index, -1)
	var motion := event as InputEventJoypadMotion
	if motion != null and motion.axis_value > 0.0:
		return TRIGGER_SHEET.get(motion.axis, -1)
	return -1


func _init() -> void:
	crossfade = _Look.CROSSFADE
	reset_row = false


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	super._on_open(args)


func _process(delta: float) -> void:
	_clock += delta
	if _frame != null:
		_frame.advance(delta)
	var shown := cell_picture(row, cell)
	if shown != null:
		shown.visible = not waiting or fposmod(_clock, BLINK_SECONDS * 2) < BLINK_SECONDS


## Studio's Y asks to reset; else as the engine's.
func _on_input(event: InputEvent) -> bool:
	if (
		not _busy
		and not waiting
		and InputMap.has_action(reset_action)
		and event.is_action_pressed(reset_action)
	):
		ask_reset()
		return true
	return super._on_input(event)


## The picture of cell `at_cell` of row `at`; null if none.
func cell_picture(at: int, at_cell: int) -> TextureRect:
	if _list == null:
		return null
	return _list.get_node_or_null(NodePath("Row%d/Cell%d" % [at, at_cell])) as TextureRect


## The cell of `pokedex/key_short` a key button shows for `action`: its
## first key the sheet has, as the reference finds it; blank without.
func key_cell_of(action: String) -> int:
	if InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			var found := key_cell(event)
			if found >= 0:
				return found
	return BLANK_KEY


func _build() -> void:
	_frame.add_background(self)
	_frame.sprite(self, "key_binding/overlay_", Vector2.ZERO).name = "Header"
	var framed := _frame.sprite(self, "key_binding/cadre", FRAME_AT)
	framed.name = "Frame"
	var columns := [
		[NAME_X, column_key_text],
		[DESCRIPTION_X, column_description_text],
		[KEYS_X, column_binding_text]
	]
	for column: Array in columns:
		var top := _frame.label(
			framed, Vector2(column[0], TOP_Y), TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, TOP_COLOR
		)
		top.name = "Column%d" % columns.find(column)
		top.text = texts.label(str(column[1]))
		_Look.follow_shadow(top)
	var window := Control.new()
	window.name = "Rows"
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.clip_contents = true
	window.position = Vector2(0, FIRST_Y)
	window.size = Vector2(framed.size.x, ROW_STEP * SHOWN)
	framed.add_child(window)
	var edge_rows: Array[Control] = [window]
	_Pointer.scroll_at_edges(self, edge_rows, _can_step)
	_list = Control.new()
	_list.name = "List"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(_list)
	_row_selector = _frame.sprite(_list, "key_binding/selecteur_blue", Vector2.ZERO)
	_row_selector.name = "RowSelector"
	_cell_selector = _frame.sprite(_list, "key_binding/selecteur_red", Vector2.ZERO)
	_cell_selector.name = "CellSelector"
	_frame.add_keys(self, _key_words(), _key_cells())
	_frame.add_line(self)


func _show_rows() -> void:
	if _list == null:
		return
	for made: Node in _list.get_children():
		if made != _row_selector and made != _cell_selector:
			_list.remove_child(made)
			made.free()
	for at in rows.size():
		var line := Control.new()
		line.name = "Row%d" % at
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = Vector2(0, ROW_STEP * at)
		_list.add_child(line)
		var named := _frame.label(
			line, Vector2(NAME_X, 0), TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, ROW_COLOR
		)
		named.name = "Name"
		named.text = name_of(at)
		_Look.follow_shadow(named)
		var cut := Control.new()
		cut.name = "Description"
		cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cut.clip_contents = true
		cut.position = Vector2(DESCRIPTION_X, 0)
		cut.size = Vector2(DESCRIPTION_WIDTH, ROW_STEP)
		line.add_child(cut)
		var described := _frame.label(cut, Vector2.ZERO, 0, HORIZONTAL_ALIGNMENT_LEFT, ROW_COLOR)
		described.name = "Text"
		described.text = description_of(at)
		_Look.follow_shadow(described)
		for at_cell in PAD_CELL + 1:
			var picture := _frame.sprite(line, "", Vector2(KEYS_X + KEY_STEP * at_cell, 0))
			picture.name = "Cell%d" % at_cell
			_Pointer.listen(picture, _point_cell.bind(at, at_cell), click_on.bind(at, at_cell))
			_show_cell(at, at_cell)
	_list.move_child(_row_selector, -1)
	_list.move_child(_cell_selector, -1)


func _show_cell(at: int, at_cell: int) -> void:
	var picture := cell_picture(at, at_cell)
	if picture == null:
		return
	var given := controls.cell(str(rows[at]["action"]), at_cell)
	if at_cell == PAD_CELL:
		var found := pad_cell(given) if given != null else -1
		picture.texture = _Frame.cell(
			_frame.picture("pokedex/key_short_xbox"), found if found >= 0 else BLANK_PAD, 8, 5
		)
	else:
		var found := key_cell(given) if given != null else -1
		picture.texture = _Frame.cell(
			_frame.picture("pokedex/key_short"), found if found >= 0 else BLANK_KEY, 10, 5
		)
	picture.size = picture.texture.get_size() if picture.texture != null else Vector2.ZERO
	picture.visible = true
	# The key buttons show the keys as bound now.
	_frame.set_keys(_key_words(), _key_cells(), [], _key_actions())


## The list scrolled as the reference's options scroll it, the selectors on
## the row and the cell.
func _show_cursor() -> void:
	if _list == null:
		return
	first = _first_for(row)
	_list.position.y = -ROW_STEP * first
	var top := ROW_STEP * row + 1
	_row_selector.position = Vector2(NAME_X - 1, top)
	_cell_selector.position = Vector2(KEYS_X + 1 + KEY_STEP * cell, top)
	_row_selector.visible = not rows.is_empty()
	_cell_selector.visible = not rows.is_empty()
	_show_waiting(waiting)


func _show_waiting(on: bool) -> void:
	if _frame == null:
		return
	_clock = 0.0
	for at in rows.size():
		for at_cell in PAD_CELL + 1:
			var picture := cell_picture(at, at_cell)
			if picture != null:
				picture.visible = true
	_frame.show_line(texts.label(press_text) if on else "")
	_frame.set_keys(_key_words(), _key_cells(), [], _key_actions())


## Refused, as the reference takes only these: a key or a pad's input no
## picture shows.
func _refusal(event: InputEvent) -> String:
	var found := pad_cell(event) if cell == PAD_CELL else key_cell(event)
	return texts.label(invalid_text) if found < 0 else ""


func _key_words() -> Array:
	if waiting:
		return [null, null, null, key_cancel_text]
	return [key_change_text, key_select_text, key_reset_text, key_quit_text]


func _key_cells() -> Array[int]:
	var cells: Array[int] = []
	for action: String in _key_actions():
		cells.append(key_cell_of(action))
	return cells


## The actions the key buttons show and a click on one presses.
func _key_actions() -> Array[String]:
	return ["ui_accept", "ui_right", reset_action, "ui_cancel"]


## Over a cell, the cursor there only where the list stays: a list moving
## under the pointer would bring another row under it. The list's edges
## step it (`_Pointer.scroll_at_edges`).
func _point_cell(at: int, at_cell: int) -> void:
	if _first_for(at) == first:
		point_at(at, at_cell)


## The first row shown with the cursor on row `at`.
func _first_for(at: int) -> int:
	return clampi(at - SHOWN / 2 + 1, 0, maxi(rows.size() - SHOWN, 0))


## A step `direction` stays in the list, nothing running.
func _can_step(direction: int) -> bool:
	return _pointable(row + direction, cell)
