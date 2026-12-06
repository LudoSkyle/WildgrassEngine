## The naming screen (feature 24), as the reference's: the map behind,
## blurred; a window with the character named (the first cell of its
## sheet), a phrase, the name so far in as many slots as it may have
## letters, the next one blinking; a hint below. Typed on a keyboard: a
## letter adds itself, Backspace erases the last, Ctrl+V pastes, Enter
## confirms: the name typed, or the one it started with if none is. No
## cancel, as the reference's. The engine's scene uses Godot's default
## theme; a game points `wildgrass/screens/naming` to its own.
##
## Arguments: `name` (the name it starts with), `max` (its letters, 12),
## `character` (a sheet, or none), `icon` (a Pokémon's, shown whole when
## no `character` is given: a nickname, feature 33), `phrase` (else the engine's word
## `wg.naming.phrase`, its `{name}` the name it starts with), `texts`.
## `result` once closed.
class_name WgNamingScreen
extends WgScreen

## A slot with no letter.
const NO_CHAR := "_"
## The next slot shows this many ticks, then hides as long.
const BLINK_TICKS := 30
const TICK := 1.0 / 60.0

@export_group("Nodes")
@export var character: NodePath = ^"Window/Character"
@export var phrase: NodePath = ^"Window/Phrase"
## Holds a Label per letter, made at opening, `slot_width` apart.
@export var slots: NodePath = ^"Window/Slots"
@export var hint: NodePath = ^"Hint/Text"
@export var slot_width := 8.0

## The name confirmed; until then, the one it started with.
var result := ""
## The letters typed so far.
var chars: Array[String] = []
var max_length := 12
## Gives the clipboard's text, for Ctrl+V; a test gives its own.
var clipboard := func() -> String: return DisplayServer.clipboard_get()

var _labels: Array[Label] = []
var _counter := 0
var _time := 0.0


func _on_open(args: Dictionary) -> void:
	max_length = maxi(int(args.get("max", 12)), 1)
	var given := str(args.get("name", "")).left(max_length)
	result = given
	chars.clear()
	for letter in given:
		chars.append(letter)
	var texts := services.texts
	var said := str(args.get("phrase", ""))
	if said.is_empty():
		said = (
			str(texts.label("wg.naming.phrase", {"name": given}))
			if texts != null
			else tr("wg.naming.phrase").replace("{name}", given)
		)
	var phrase_node := get_node_or_null(phrase) as Label
	if phrase_node != null:
		phrase_node.text = said
	var hint_node := get_node_or_null(hint) as Label
	if hint_node != null:
		hint_node.text = (
			str(texts.label("wg.naming.hint")) if texts != null else tr("wg.naming.hint")
		)
	_show_character(args.get("character") as Texture2D)
	if args.get("character") == null:
		_show_icon(args.get("icon") as Texture2D)
	var holder := get_node_or_null(slots) as Control
	if holder != null:
		for index in max_length:
			var label := Label.new()
			label.name = "Slot%d" % index
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.position = Vector2(index * slot_width, 0.0)
			label.size = Vector2(slot_width, holder.size.y)
			holder.add_child(label)
			_labels.append(label)
	_refresh()


## Adds `letter`, if there is room.
func add_char(letter: String) -> void:
	if chars.size() >= max_length:
		return
	chars.append(letter)
	_refresh()


## Erases the last letter.
func remove_char() -> void:
	chars.pop_back()
	_refresh()


## The name typed, or the one it started with if none is; closes.
func confirm() -> void:
	if not chars.is_empty():
		result = "".join(chars)
	close()


func _on_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null:
		# Nothing else acts while it shows.
		return event is InputEventAction or event is InputEventJoypadButton
	if not key.pressed:
		return true
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] and not key.echo:
		confirm()
	elif key.keycode == KEY_BACKSPACE:
		remove_char()
	elif key.keycode == KEY_V and (key.ctrl_pressed or key.meta_pressed) and not key.echo:
		# Pasted, a line's end confirms nothing, as the reference's.
		for letter in str(clipboard.call()):
			if letter.unicode_at(0) >= 32:
				add_char(letter)
	elif key.unicode >= 32:
		add_char(char(key.unicode))
	return true


func _process(delta: float) -> void:
	_time += delta
	while _time >= TICK * 0.999:
		_time -= TICK
		_tick()


## A tick of the next slot's blink, as the reference's.
func _tick() -> void:
	_counter += 1
	if _counter == BLINK_TICKS:
		if chars.size() < _labels.size():
			_labels[chars.size()].visible = false
	elif _counter == BLINK_TICKS * 2:
		if chars.size() < _labels.size():
			_labels[chars.size()].visible = true
		_counter = 0


func _refresh() -> void:
	for index in _labels.size():
		_labels[index].text = chars[index] if index < chars.size() else NO_CHAR
		_labels[index].visible = true
	_counter = 0


## A Pokémon's icon (a nickname, feature 33) in the character's place,
## whole, its foot where the character's is.
func _show_icon(icon: Texture2D) -> void:
	var shown := get_node_or_null(character) as TextureRect
	if shown == null or icon == null:
		return
	shown.visible = true
	shown.texture = icon
	var whole := icon.get_size()
	shown.position = shown.position - Vector2(whole.x / 2.0, whole.y)
	shown.size = whole


## The first cell of `sheet` (a 4 × 4 character sheet), or nothing.
func _show_character(sheet: Texture2D) -> void:
	var shown := get_node_or_null(character) as TextureRect
	if shown == null:
		return
	shown.visible = sheet != null
	if sheet == null:
		return
	var cell := AtlasTexture.new()
	cell.atlas = sheet
	cell.region = Rect2(0, 0, floorf(sheet.get_width() / 4.0), floorf(sheet.get_height() / 4.0))
	shown.texture = cell
	# Its foot where the reference puts it.
	shown.position = shown.position - Vector2(cell.region.size.x / 2.0, cell.region.size.y)
	shown.size = cell.region.size
