## Studio's PC details panel (feature 37), the reference's box summary,
## drawn as it draws it on `pc/resume`: the number, the species, the front
## picture, the name, the gender, the level, the types, shiny and Pokérus,
## and a last line turning every 2 seconds through the nature, the ability
## and the item. An egg shows its species, picture and name only. Hidden, it
## stands low, its top showing; shown, it slides up in 0.2 seconds, and
## back down.
class_name WgStudioBoxDetails
extends WgBoxDetails

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

const SIZE := Vector2(110, 205)
## Where it stands, hidden and shown, as the reference's.
const LOW := Vector2(210, 200)
const HIGH := Vector2(210, 10)
const SLIDE_SECONDS := 0.2
## Each line of the last one stays this long.
const TURN_SECONDS := 2.0
## A Pokémon's front stands on this point, centred, raised by its form's
## offset (an egg's by `EGG_OFFSET`).
const FRONT_FOOT := Vector2(55, 142)
const EGG_OFFSET := 33
## A type's cell in the types' sheet.
const TYPE_CELL := Vector2(32, 14)
## The Y key's cell in `pokedex/key_short`, as the frame's.
const KEY_DETAILS := 1
## Studio's text colour for every line.
const COLOR := 10

@export_group("Texts")
## Its last line's word without an item.
@export var no_item_text := "wg.summary.no_item"

## True once shown (sliding up or up).
var up := false
## The last line shown: 0 the nature, 1 the ability, 2 the item.
var turn := 0

var _frame: _Frame
var _look: WgStudioLookConfig
var _turn_clock := 0.0
var _slide := 1.0
var _from := LOW
var _lines: Array[Label] = []
var _no_egg: Array[CanvasItem] = []
var _gender_mark: TextureRect
var _type_marks: Array[TextureRect] = []
var _shiny: TextureRect
var _sick: TextureRect


## Builds its pictures with `frame`, the screen's; its texts come with
## `build_texts()`, or as it first shows a Pokémon.
func setup(frame: _Frame) -> void:
	_frame = frame
	_look = frame.look
	name = "Details"
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	position = LOW
	frame.sprite(self, "pc/resume", Vector2.ZERO).name = "Background"
	var keys := frame.picture("pokedex/key_short")
	for at: Vector2 in [Vector2(1, 0), Vector2(95, 15)]:
		frame.sprite(self, "", at).texture = _Frame.cell(keys, KEY_DETAILS, 10, 5)
	frame.sprite(self, "", Vector2.ZERO).name = "Picture"
	_gender_mark = _mark("Gender", "", Vector2(96, 146))
	_mark("LevelMark", "pc/lv_", Vector2(62, 161))
	for at: Vector2 in [Vector2(5, 172), Vector2(57, 172)]:
		_type_marks.append(_mark("Type%d" % _type_marks.size(), "", at))
	_shiny = _mark("Shiny", "shiny", Vector2(11, 52))
	_sick = _mark("Pokerus", "icon_pokerus_affected", Vector2(87, 51))
	for part: CanvasItem in _no_egg:
		part.visible = false
	marks = ^"None"
	types = ^"None"
	gender = ^"None"


## Its texts, once: about half a millisecond each, so the screen makes them
## the frame after it opens rather than as it opens.
func build_texts() -> void:
	if has_texts():
		return
	_text("Number", Vector2(2, 17), 0, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text("Species", Vector2(15, 25), 79, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text("Name", Vector2(15, 143), 79, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text("Level", Vector2(76, 162), 0, HORIZONTAL_ALIGNMENT_LEFT, true)
	for line: String in ["Nature", "Ability", "Item"]:
		_lines.append(_text(line, Vector2(8, 189), 0, HORIZONTAL_ALIGNMENT_LEFT, false))
	_show_turn()


func has_texts() -> bool:
	return not _lines.is_empty()


## Slides it up (`shown`) or down, from where it stands.
func show_panel(shown: bool) -> void:
	visible = true
	if shown == up:
		return
	up = shown
	_from = position
	_slide = 0.0
	_keep_processing()


## Stands where it should at once, no slide: as the screen opens.
func snap() -> void:
	_slide = 1.0
	position = HIGH if up else LOW
	_keep_processing()


## True while it slides.
func is_sliding() -> bool:
	return _slide < 1.0


func _process(delta: float) -> void:
	if pokemon != null and pokemon.is_fetching_picture(&"front"):
		_show_front()
	if _slide < 1.0:
		_slide = minf(_slide + delta / SLIDE_SECONDS, 1.0)
		# The reference moves it in whole pixels.
		position = _from.lerp(HIGH if up else LOW, _slide).floor()
	if _turns():
		_turn_clock += delta
		if _turn_clock >= TURN_SECONDS:
			_turn_clock -= TURN_SECONDS
			turn = (turn + 1) % _lines.size()
			_show_turn()
	_keep_processing()


func _show_details() -> void:
	if _frame == null:
		return
	build_texts()
	_show_front()
	var all := pokemon != null and not pokemon.is_egg()
	for part: CanvasItem in _no_egg:
		part.visible = all
	var found := pokemon.species_data() if pokemon != null else null
	_write("Number", "%03d" % found.number if all and found != null else "")
	_write("Species", _label(_species_name()) if pokemon != null else "")
	_write("Name", _label(pokemon.display_name()) if pokemon != null else "")
	_write("Level", str(pokemon.level) if all else "")
	_gender_mark.visible = all and not _gender().is_empty()
	if _gender_mark.visible:
		var cell := 1 if pokemon.gender == WgPokemon.Gender.MALE else 2
		_gender_mark.texture = _Frame.cell(_frame.picture("battlebar_gender"), cell, 3, 1)
	var form := pokemon.form_data() if all else null
	for at in _type_marks.size():
		var type_id: Variant = form.types[at] if form != null and at < form.types.size() else null
		_type_marks[at].texture = _type_cell(type_id) if type_id != null else null
	_shiny.visible = all and pokemon.is_shiny()
	_sick.visible = all and pokemon.pokerus > 0
	if _sick.visible:
		_sick.texture = _frame.picture(
			"icon_pokerus_affected" if pokemon.pokerus & 0x0F > 0 else "icon_pokerus_cured"
		)
	var found_nature := pokemon.nature_data() if all else null
	_lines[0].text = _label(found_nature.name) if found_nature != null else ""
	var found_ability := _ability() if all else null
	_lines[1].text = _label(found_ability.name) if found_ability != null else ""
	var held := _item() if all else null
	_lines[2].text = _label(held.name if held != null else no_item_text) if all else ""
	for line: Label in _lines:
		_Frame.follow_shadow_of(line)
	_show_turn()
	_keep_processing()


## Its front, standing on `FRONT_FOOT` as the reference's.
func _show_front() -> void:
	super._show_front()
	var shown := get_node_or_null(picture) as TextureRect
	if shown == null or shown.texture == null:
		return
	var drawn := shown.texture.get_size()
	shown.size = drawn
	var form := pokemon.form_data()
	var offset := EGG_OFFSET if pokemon.is_egg() else (form.front_offset_y if form != null else 0)
	shown.position = Vector2(FRONT_FOOT.x - int(drawn.x) / 2, FRONT_FOOT.y - drawn.y - offset)


## The last line turns while shown on a Pokémon, not an egg.
func _turns() -> bool:
	return up and pokemon != null and not pokemon.is_egg() and has_texts()


func _keep_processing() -> void:
	set_process(
		_slide < 1.0 or _turns() or (pokemon != null and pokemon.is_fetching_picture(&"front"))
	)


func _show_turn() -> void:
	for at in _lines.size():
		_lines[at].visible = at == turn and pokemon != null and not pokemon.is_egg()


func _type_cell(id: Variant) -> Texture2D:
	var row := int(_look.type_rows.get(str(id), 0))
	var sheet := WgStudioSummaryScreen.types_sheet(_look, _frame.language)
	if row <= 0 or sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(Vector2(0, row * TYPE_CELL.y), TYPE_CELL)
	return cut


func _text(
	node_name: String, at: Vector2, width: int, align: HorizontalAlignment, no_egg: bool
) -> Label:
	var made := _frame.label(self, at, width, align, COLOR, "0", false, 15)
	made.name = node_name
	if no_egg:
		_no_egg.append(made)
	return made


func _mark(node_name: String, picture_name: String, at: Vector2) -> TextureRect:
	var made := _frame.sprite(self, picture_name, at)
	made.name = node_name
	_no_egg.append(made)
	return made


func _write(node_name: String, text: String) -> void:
	var written := get_node(NodePath(node_name)) as Label
	written.text = text
	_Frame.follow_shadow_of(written)
