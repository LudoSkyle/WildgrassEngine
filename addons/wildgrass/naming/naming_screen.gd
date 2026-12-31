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
## `character` (a sheet, or none), `pokemon` (a Pokémon named, when no
## `character` is given: a nickname, feature 33; its icon's drawings move
## as on the party screen, feature 25), `icon` (a Pokémon's icon, without
## the Pokémon: its first drawing, still), `phrase` (else the engine's
## word `wg.naming.phrase`, its `{name}` the name it starts with),
## `texts`. `result` once closed.
class_name WgNamingScreen
extends WgScreen

## A slot with no letter.
const NO_CHAR := "_"
## The next slot shows this many ticks, then hides as long.
const BLINK_TICKS := 30
const TICK := 1.0 / 60.0
## Slots wider than this narrow, down to it, for a long name to fit `slots`.
const LEAST_WIDTH := 8.0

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
## The icon's drawings, the seconds each stays (0: still), its clock.
var _icon_drawings := 1
var _icon_step := 0.0
var _icon_clock := 0.0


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
		var pokemon := args.get("pokemon") as WgPokemon
		if pokemon != null:
			_show_icon(pokemon.picture(&"icon"), WgPartyPlace.icon_step(pokemon))
		else:
			_show_icon(args.get("icon") as Texture2D, 0.0)
	var holder := get_node_or_null(slots) as Control
	if holder != null:
		var fitting := maxf(holder.size.x / max_length, LEAST_WIDTH)
		if slot_width > fitting:
			slot_width = fitting
		for index in max_length:
			var label := _make_slot(index, holder)
			label.name = "Slot%d" % index
			_labels.append(label)
	_refresh()


## A slot's Label, on `holder`, `slot_width` from the last; a game's scene
## may draw its own.
func _make_slot(index: int, holder: Control) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(index * slot_width, 0.0)
	label.size = Vector2(slot_width, holder.size.y)
	holder.add_child(label)
	return label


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
		# A joypad cannot type: its confirm accepts the name shown.
		if event is InputEventJoypadButton and _confirms(event):
			confirm()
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


func _confirms(event: InputEvent) -> bool:
	return services.dialogue != null and services.dialogue.is_action(event, "confirm")


func _process(delta: float) -> void:
	if _icon_step > 0.0 and _icon_drawings > 1:
		_icon_clock += delta
		_show_drawing(int(_icon_clock / _icon_step) % _icon_drawings)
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


## A Pokémon's icon (a nickname, feature 33) in the character's place: a
## drawing of its sheet (as many as it is wide by its height), its foot
## where the character's is; the next drawing every `step` seconds (0:
## still), as the reference's.
func _show_icon(icon: Texture2D, step: float) -> void:
	var shown := get_node_or_null(character) as TextureRect
	if shown == null or icon == null:
		return
	shown.visible = true
	_icon_drawings = maxi(icon.get_width() / maxi(icon.get_height(), 1), 1)
	_icon_step = step
	var cut := AtlasTexture.new()
	cut.atlas = icon
	cut.region = Rect2(0, 0, floorf(float(icon.get_width()) / _icon_drawings), icon.get_height())
	shown.texture = cut
	shown.position = shown.position - Vector2(floorf(cut.region.size.x / 2.0), cut.region.size.y)
	shown.size = cut.region.size


func _show_drawing(drawing: int) -> void:
	var cut := (get_node_or_null(character) as TextureRect).texture as AtlasTexture
	cut.region.position.x = drawing * cut.region.size.x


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
