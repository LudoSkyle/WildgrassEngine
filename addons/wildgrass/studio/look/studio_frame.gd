## What Studio's screens share (feature 27), drawn as the reference draws
## them: the background drifting, the four key buttons at the bottom, each
## clicked doing its key, the bottom line where a question is asked, the choices in button windows;
## and how a picture, a sheet's cell or a text is made. A screen keeps one,
## its nodes added to the screen itself.
extends RefCounted

## Emitted with the choice taken (or the cancel key's answer).
signal chosen(picked: int)
## Emitted when confirm is pressed on a greyed choice: none taken, the
## screen plays its buzzer, as the reference.
signal refused

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Pace := preload("res://addons/wildgrass/studio/look/studio_choice_pace.gd")

## The background drifts this far, right and down, in this time.
const DRIFT := 16
const DRIFT_SECONDS := 0.5
## Text stands this much above its box, as Studio writes it.
const TEXT_RISE := 2
## Each text's box height, as the reference gives it: a line of font 0 is
## 16 high.
const LINE := 16
## The key buttons: their row, every 80 pixels from x 3.
const KEYS_AT := Vector2(0, 214)
## Studio's keys, C, V, B and X: their cells in `pokedex/key_short.png`;
## and the arrows'.
const KEY_CELLS: Array[int] = [2, 21, 1, 23]
const KEY_CONFIRM := 2
## A greyed key button: its picture's row in `pokedex/buttons` (the
## reference's pressed one) and how much of its key and word shows.
const GREYED_ROW := 20.0
const GREYED_FADE := 0.5
const KEY_CANCEL := 23
const KEY_LEFT := 43
const KEY_RIGHT := 44
const KEY_UP := 45
const KEY_DOWN := 46
## The action each key's picture stands for, Studio's buttons: a click on a
## key button presses it.
const KEY_ACTIONS: Dictionary[int, String] = {
	2: "ui_accept",
	21: "ui_focus_next",
	1: "ui_focus_prev",
	23: "ui_cancel",
	5: "button_l",
	6: "button_r",
	43: "ui_left",
	44: "ui_right",
	45: "ui_up",
	46: "ui_down",
}
## The choices' frame (`team/select_button`): its middle, its contents'
## margins, as the reference cuts it; a row's height; added to the widest
## choice: the contents' margins and the cursor's room.
const CHOICE_BUILDER: Array[int] = [11, 3, 100, 16, 12, 3, 12, 3]
const CHOICE_LINE := 16
const CHOICE_ROOM := 36
## The reference's waits while choosing (`studio_choice_pace.gd`): no key
## taken this long once the choices show; up and down resting this long
## after each move, confirm and cancel taken.
const CHOICE_WAIT := _Pace.WAIT
const CHOICE_REST := _Pace.REST

var look: WgStudioLookConfig
var texts: WgTextsService
## The game's language (`fr`, `en`…), for the pictures drawn in words.
var language := "en"
## The choice under the cursor while choosing; -1 otherwise.
var choice := -1

var _colors: Image
var _clock := 0.0
var _background: TextureRect
var _keys: Control
## The key buttons hidden for want of a word.
var _keys_hidden: Array[bool] = [false, false, false, false]
## The screen of the key buttons, the action each presses ("" none) and
## those greyed.
var _keys_screen: WgScreen
var _key_actions: Array[String] = ["", "", "", ""]
var _keys_greyed: Array[bool] = [false, false, false, false]
var _line: Control
var _choices: Control
var _cursor: TextureRect
var _choice_count := 0
## The choices greyed (`{"disabled": true}`), by their place.
var _greyed: Array[bool] = []
var _cancel_answer := -1
var _pace := _Pace.new()


func _init(look_config: WgStudioLookConfig, texts_service: WgTextsService) -> void:
	look = look_config
	texts = texts_service
	language = TranslationServer.get_locale().get_slice("_", 0)
	_colors = _Look.image(look, look.skins_folder, "_colors")


## The drifting background, first under `screen`.
func add_background(screen: Control) -> void:
	_background = sprite(screen, "team/fond", Vector2(-DRIFT, -DRIFT))
	_background.name = "Background"
	screen.move_child(_background, 0)


## The four key buttons, each its key's picture (a cell of `cells`) and its
## word in `words`; `clicked`, a click on one presses its key, as the
## reference's (else the screen wires them itself).
func add_keys(
	screen: Control, words: Array, cells: Array[int] = KEY_CELLS, clicked := true
) -> void:
	_keys = sprite(screen, "tcard/button_background", KEYS_AT)
	_keys.name = "Keys"
	_keys_screen = screen as WgScreen if clicked else null
	var sheet := picture("pokedex/buttons")
	for at in 4:
		var button := sprite(_keys, "", Vector2(3 + 80 * at, 5))
		button.name = "Key%d" % at
		if sheet != null:
			var cut := AtlasTexture.new()
			cut.atlas = sheet
			cut.region = Rect2(75 if at == 3 else 0, 0, 74, 19)
			button.texture = cut
			button.size = cut.region.size
		var key := sprite(button, "", Vector2(0, 1))
		key.name = "Key"
		key.size = Vector2(16, 16)
		var font_size := 21 if at == 3 else 20
		var word := label(
			button, Vector2(17, 3), 51, HORIZONTAL_ALIGNMENT_LEFT, font_size, "20", false, 13
		)
		word.name = "Word"
		if _keys_screen != null:
			button.mouse_filter = Control.MOUSE_FILTER_STOP
			button.gui_input.connect(_on_key_input.bind(at))
	set_keys(words, cells)


## The key buttons' words and their keys' cells; a button without a word
## (empty or null) hidden; a button `greyed` (by its place) shown pressed,
## its key and word faded: a key that does nothing there. A click on a
## button presses its key's action (`KEY_ACTIONS`), or the one `actions`
## gives at its place.
func set_keys(
	words: Array, cells: Array[int] = KEY_CELLS, greyed: Array[bool] = [], actions: Array = []
) -> void:
	if _keys == null:
		return
	for at in 4:
		_key_actions[at] = (
			str(actions[at]) if at < actions.size() else KEY_ACTIONS.get(cells[at], "")
		)
		_keys_greyed[at] = at < greyed.size() and greyed[at]
	var keys := picture("pokedex/key_short")
	for at in 4:
		var button := _keys.get_node(NodePath("Key%d" % at)) as Control
		var given: Variant = words[at] if at < words.size() else null
		var word := str(given) if given != null else ""
		_keys_hidden[at] = word.is_empty()
		button.visible = not _keys_hidden[at] and not (at < 3 and _line != null and _line.visible)
		(button.get_node(^"Key") as TextureRect).texture = cell(keys, cells[at], 10, 5)
		var written := button.get_node(^"Word") as Label
		written.text = texts.label(word) if not word.is_empty() else ""
		_Look.follow_shadow(written)
		var faded := _keys_greyed[at]
		var cut := (button as TextureRect).texture as AtlasTexture
		if cut != null:
			# The reference's pressed button: its sheet's second row, a pixel
			# lower.
			cut.region.position.y = GREYED_ROW if faded else 0.0
		for part: CanvasItem in [button.get_node(^"Key"), written]:
			part.modulate.a = GREYED_FADE if faded else 1.0


## The bottom line and the choices' windows, above all else on `screen`.
func add_asking(screen: Control) -> void:
	add_line(screen)
	_choices = Panel.new()
	_choices.name = "Choices"
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.visible = false
	var frame := picture("team/select_button")
	if frame != null:
		_choices.add_theme_stylebox_override(&"panel", _Look.skin_box(frame, CHOICE_BUILDER))
	screen.add_child(_choices)
	_cursor = TextureRect.new()
	_cursor.name = "Cursor"
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.texture = _Look.picture(look, look.skins_folder, "cursor")
	_choices.add_child(_cursor)


## A click on key button `at`, as the reference's: pressed, it shows
## pressed; released on it, its key is pressed on the screen (on top: the
## registry takes the pointer from those beneath). A greyed button, or one
## with no action, takes none.
func _on_key_input(event: InputEvent, at: int) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _keys_greyed[at] or _key_actions[at].is_empty():
		return
	var button := _keys.get_node(NodePath("Key%d" % at)) as TextureRect
	var cut := button.texture as AtlasTexture
	if cut != null:
		cut.region.position.y = GREYED_ROW if click.pressed else 0.0
	if click.pressed or not Rect2(Vector2.ZERO, button.size).has_point(click.position):
		return
	var pressed := InputEventAction.new()
	pressed.action = _key_actions[at]
	pressed.pressed = true
	_keys_screen.services.screens.handle_input(pressed)


## The bottom line alone (`show_line()`), above all else on `screen`.
func add_line(screen: Control) -> void:
	_line = sprite(screen, "team/win_txt", Vector2(0, 217))
	_line.name = "Line"
	_line.visible = false
	label(_line, Vector2(5, 5), 238, HORIZONTAL_ALIGNMENT_LEFT, 9, "0", false, 15).name = "Text"


## The background's drift.
func advance(delta: float) -> void:
	_clock += delta
	_pace.advance(delta)
	if _background != null:
		_background.position = (
			Vector2(DRIFT, DRIFT) * (fposmod(_clock, DRIFT_SECONDS) / DRIFT_SECONDS)
			- Vector2(DRIFT, DRIFT)
		)


## Asks as the reference asks: `text` (its placeholders `values`, a value a
## label itself read in words) on the bottom line, the choices in button
## windows, placed by `place`, called with the windows' size; the one taken
## returned, `cancel` (the last without it) for the cancel key.
func ask(text: String, choices: Array, values: Dictionary, cancel: int, place: Callable) -> int:
	var shown := {}
	for key: Variant in values:
		shown[key] = texts.label(values[key]) if values[key] is String else values[key]
	show_line(texts.label(text, shown))
	_open(choices, shown, place)
	_cancel_answer = cancel if cancel >= 0 else choices.size() - 1
	_pace.start(CHOICE_WAIT)
	var picked: int = await chosen
	choice = -1
	_choices.visible = false
	show_line("")
	return picked


## A key while choosing: up and down go round, confirm takes (a greyed
## choice refused: `refused`), cancel answers as asked; none taken in the
## first `CHOICE_WAIT` seconds, and up and down resting `CHOICE_REST` after
## a move, held going again every `CHOICE_REST`, as the reference; a key
## that does nothing taken quietly by `screen`. False when not choosing.
func handle(event: InputEvent, dialogue: WgDialogueService, screen: WgScreen) -> bool:
	if choice < 0:
		return false
	if _pace.is_waiting():
		screen.take_quietly()
		return true
	var step := 0
	if dialogue.is_action(event, "up"):
		step = -1
	elif dialogue.is_action(event, "down"):
		step = 1
	if step != 0:
		if _pace.take_move(event.has_meta(&"repeat")):
			point(wrapi(choice + step, 0, _choice_count))
		else:
			screen.take_quietly()
	elif dialogue.is_action(event, "confirm"):
		if choice < _greyed.size() and _greyed[choice]:
			refused.emit()
		else:
			chosen.emit(choice)
	elif dialogue.is_action(event, "cancel"):
		chosen.emit(_cancel_answer)
	return true


## While choosing, up and down held go again, every `CHOICE_REST`
## (`repeat_pace()`); else as the screen says.
func repeats(key: String) -> bool:
	return choice >= 0 and key in ["up", "down"]


## Up and down held while choosing go again after `CHOICE_REST`, then every
## `CHOICE_REST`; zero otherwise (the dialogue config's pace).
func repeat_pace(key: String) -> Vector2:
	return _Pace.pace(key) if choice >= 0 else Vector2.ZERO


## The bottom line: `said`, or hidden when empty; the key buttons it covers
## hidden while it shows.
func show_line(said: String) -> void:
	if _line == null:
		return
	_line.visible = not said.is_empty()
	var written := _line.get_node(^"Text") as Label
	written.text = said
	_Look.follow_shadow(written)
	if _keys != null:
		for at in 3:
			var key := _keys.get_node_or_null(NodePath("Key%d" % at)) as CanvasItem
			if key != null:
				key.visible = said.is_empty() and not _keys_hidden[at]


func point(at: int) -> void:
	choice = at
	_cursor.position = Vector2(8, 3 + CHOICE_LINE * at)


func _open(choices: Array, values: Dictionary, place: Callable) -> void:
	for child: Node in _choices.get_children():
		if child != _cursor:
			_choices.remove_child(child)
			child.queue_free()
	var font := _Look.font(look, "0")
	var font_size := _Look.font_size(look, "0")
	var widest := 0.0
	_greyed.clear()
	for at in choices.size():
		var given: Variant = choices[at]
		var choice: Dictionary = given if given is Dictionary else {"text": str(given)}
		var shown := str(texts.label(str(choice.get("text", "")), values))
		_greyed.append(bool(choice.get("disabled", false)))
		var written := label(
			_choices,
			Vector2(24, 3 + CHOICE_LINE * at),
			0,
			HORIZONTAL_ALIGNMENT_LEFT,
			7 if choice.get("disabled", false) else 0,
			"0",
			false,
			CHOICE_LINE
		)
		written.name = "Choice%d" % at
		written.text = shown
		_Look.follow_shadow(written)
		if font != null:
			widest = maxf(
				widest, font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			)
	_choices.size = Vector2(ceilf(widest) + CHOICE_ROOM, CHOICE_LINE * choices.size() + 6)
	_choices.position = place.call(_choices.size)
	_choices.move_child(_cursor, -1)
	_choice_count = choices.size()
	_choices.visible = true
	point(0)


## A picture of the look's interface folder, as the reference finds it:
## `<name><language>` first, then `<name>en`, then `<name>`; null without
## any.
func picture(picture_name: String) -> Texture2D:
	return find_picture(look, picture_name, language)


## Picture `picture_name` of `look`'s interface folder in `language`, as the
## reference finds it; each tried read once for the look, then kept.
static func find_picture(
	look_config: WgStudioLookConfig, picture_name: String, in_language: String
) -> Texture2D:
	if picture_name.is_empty():
		return null
	for tried: String in [picture_name + in_language, picture_name + "en", picture_name]:
		var found := _Look.picture(look_config, look_config.interface_folder, tried)
		if found != null:
			return found
	return null


## A picture at `at` on `parent`, as large as it is.
func sprite(parent: Node, picture_name: String, at: Vector2) -> TextureRect:
	var made := TextureRect.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.stretch_mode = TextureRect.STRETCH_KEEP
	if not picture_name.is_empty():
		made.texture = picture(picture_name)
		if made.texture != null:
			made.size = made.texture.get_size()
	made.position = at
	parent.add_child(made)
	return made


## A text as Studio writes it: in its box at `at`, `height` high (0: a
## line of its font), `width` wide (0: as long as it is), in color `color`
## and its shadow, font `font`, wrapped if asked; its words placed in the
## box as the reference places them (`text_top`). Centred: by its ink, again
## whenever its shadow follows new words (`_Look.follow_shadow()`).
func label(
	parent: Node,
	at: Vector2,
	width: int,
	align: HorizontalAlignment,
	color: int,
	font := "0",
	wrap := false,
	height := 0
) -> Label:
	var made := Label.new()
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centred := align == HORIZONTAL_ALIGNMENT_CENTER
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if centred else align
	if width > 0:
		made.size.x = width
	var used := _Look.font(look, font)
	var font_size := _Look.font_size(look, font)
	if used != null:
		made.add_theme_font_override(&"font", used)
	made.add_theme_font_size_override(&"font_size", font_size)
	var box := height if height > 0 else _Look.line_height(look, font)
	var ascent := roundi(used.get_ascent(font_size)) if used != null else font_size
	if wrap and used != null:
		# A line every box's height, as the reference writes a long text.
		made.add_theme_constant_override(
			&"line_spacing",
			_Look.line_gap(box, used.get_ascent(font_size), used.get_descent(font_size))
		)
	made.position = Vector2(at.x, text_top(at.y, box, font_size, ascent))
	parent.add_child(made)
	_Look.add_shadow(made, look)
	if centred:
		made.set_meta(&"centred_in", Vector2(at.x, width))
	set_color(made, color)
	return made


## Takes `written`'s shadow away, as the reference's `draw_shadow = false`:
## its two copies and Godot's own.
static func unshadow(written: Label) -> void:
	for offset: Vector2i in _Look.SHADOW_COPIES:
		var copy := written.get_node_or_null(NodePath("Shadow%d%d" % [offset.x, offset.y]))
		if copy != null:
			written.remove_child(copy)
			copy.free()
	written.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)


## Writes `written` in Studio's color `id`, its shadow too.
func set_color(written: Label, id: int) -> void:
	var pair := color_pair(id)
	written.add_theme_color_override(&"font_color", pair[0])
	written.add_theme_color_override(&"font_shadow_color", pair[1])
	for child: Node in written.get_children():
		var material := (child as CanvasItem).material as ShaderMaterial
		if material != null:
			material.set_shader_parameter(&"shadow", pair[1])


## Studio's color `id`: its fill and its shadow, from the windowskins'
## `_colors.png` (row 1, row 2); the look's text colors without it.
func color_pair(id: int) -> Array[Color]:
	if _colors == null or id >= _colors.get_width() or _colors.get_height() < 3:
		return [look.text_color, look.shadow_color]
	return [_colors.get_pixel(id, 1), _colors.get_pixel(id, 2)]


## Where the reference puts the top of a text's line, for a box at `y`,
## `height` high, its font `size` with this `ascent`: 2 pixels up, the line
## centred in the box (rounded down) and its baseline `size` below; Godot
## draws the baseline `ascent` below the top.
static func text_top(y: float, height: int, size: int, ascent: int) -> float:
	return y - TEXT_RISE + (height - size) / 2 + size - ascent


## Keeps a text's shadow on its words, once written.
static func follow_shadow_of(written: Node) -> void:
	if written is Control:
		_Look.follow_shadow(written as Control)


## Cell `index` of a sheet of `columns` × `rows`; null without the sheet.
static func cell(sheet: Texture2D, index: int, columns: int, rows: int) -> Texture2D:
	if sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	var size := Vector2(sheet.get_width() / columns, sheet.get_height() / rows)
	cut.region = Rect2(Vector2(index % columns, index / columns) * size, size)
	return cut


## A number in the font's own figures, as the reference writes a count or a
## level.
static func figures(number: int) -> String:
	var shapes := "│┤╡╢╖╕╣║╗╝"
	var written := ""
	for digit in str(number):
		written += shapes[digit.to_int()]
	return written
