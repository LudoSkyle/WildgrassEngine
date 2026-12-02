## One Pokémon's place on Studio's party screen (feature 27): drawn as the
## reference draws it, 131 × 52, every number read from the reference's
## code. Its background a cell of `team/but_partyen` (normal, picked,
## fainted, egg, each picked or not), the icon's drawings, the name, the
## gender's mark, the held item's mark, the level in the font's own
## figures, the status's mark, the HP bar of `team/hpbars` and the HP; the
## held item's name, or a note, in the frame of `team/but_object`.
class_name WgStudioPartyPlace
extends WgPartyPlace

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

const SIZE := Vector2(131, 52)
## The background's cells, 56 high: normal, picked, fainted, picked,
## egg, picked.
const CELL_HEIGHT := 56
## Each status's row in `statuts<language>.png`, as Studio numbers them.
const STATUS_ROWS: Dictionary[StringName, int] = {
	&"poison": 1, &"paralysis": 2, &"burn": 3, &"sleep": 4, &"freeze": 5, &"toxic": 8,
}
const BAR_WIDTH := 53
## A note's color by kind: able and a rank 1, unable and banned 2.
const NOTE_COLORS: Dictionary[StringName, int] = {&"able": 1, &"rank": 1, &"unable": 2, &"banned": 2, &"none": 0}

var _frame: _Frame
var _language := "en"
var _background: TextureRect
var _gender: TextureRect
var _status: TextureRect
var _bar: TextureRect
var _fill: TextureRect
var _item_frame: TextureRect
var _note_kind: StringName = &""


## Builds its pictures and texts with `frame`, the screen's, in `language`.
func setup(frame: _Frame, language: String) -> void:
	_frame = frame
	_language = language
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background = frame.sprite(self, "", Vector2.ZERO)
	_background.name = "Background"
	var shown_icon := frame.sprite(self, "", Vector2(1, 1))
	shown_icon.name = "Icon"
	shown_icon.size = Vector2(32, 32)
	frame.label(self, Vector2(35, 10), 79, HORIZONTAL_ALIGNMENT_LEFT, 9).name = "Name"
	_gender = frame.sprite(self, "", Vector2(117, 13))
	_gender.name = "Gender"
	frame.sprite(self, "team/item", Vector2(108, 24)).name = "Held"
	frame.label(self, Vector2(23, 31), 61, HORIZONTAL_ALIGNMENT_LEFT, 9).name = "Level"
	_status = frame.sprite(self, "", Vector2(104, 39))
	_status.name = "Status"
	_bar = frame.sprite(self, "", Vector2(49, 27))
	_bar.name = "Bar"
	_fill = frame.sprite(_bar, "", Vector2.ZERO)
	_fill.name = "Fill"
	frame.label(self, Vector2(47, 32), 56, HORIZONTAL_ALIGNMENT_CENTER, 9, "20").name = "Hp"
	_item_frame = frame.sprite(self, "", Vector2(9, 32))
	_item_frame.name = "ItemFrame"
	_item_frame.visible = false
	var held_name := frame.label(self, Vector2(12, 33), 113, HORIZONTAL_ALIGNMENT_LEFT, 0)
	held_name.name = "Item"
	held_name.visible = false
	# The engine's nodes it draws its own way.
	gender = ^"None"
	status = ^"None"
	bar = ^"None"
	level = ^"None"
	hp = ^"None"


func refresh() -> void:
	super.refresh()
	if _frame == null or pokemon == null:
		return
	var egg := pokemon.is_egg()
	var gender_cell := 1 if pokemon.gender == WgPokemon.Gender.MALE else (2 if pokemon.gender == WgPokemon.Gender.FEMALE else 0)
	_gender.texture = _Frame.cell(_frame.picture("battlebar_gender"), gender_cell, 3, 1)
	_gender.visible = not egg
	var statuses := _frame.picture("statuts%s" % _language)
	if statuses == null:
		statuses = _frame.picture("statutsen")
	_status.texture = _Frame.cell(statuses, STATUS_ROWS.get(pokemon.status, 0), 1, 10)
	_status.visible = not egg and STATUS_ROWS.has(pokemon.status)
	var most := maxi(pokemon.max_hp(), 1)
	var rate := clampf(float(pokemon.hp) / most, 0.0, 1.0)
	var bars := _frame.picture("team/hpbars")
	_bar.texture = _cut(bars, Rect2(0, 0, BAR_WIDTH, 4))
	_bar.visible = not egg
	# As the reference: its row cut to the HP left, a pixel at least.
	var width := maxi(ceili(BAR_WIDTH * rate), 1)
	_fill.texture = _cut(bars, Rect2(0, 4 + 4 * bar_state(rate), width, 4))
	_fill.size = Vector2(width, 4)
	_fill.visible = rate > 0.0
	var shown_level := get_node(^"Level") as Label
	shown_level.text = "" if egg else _Frame.figures(pokemon.level)
	shown_level.visible = not egg
	var shown_hp := get_node(^"Hp") as Label
	shown_hp.text = "" if egg else "%d / %d" % [pokemon.hp, most]
	shown_hp.visible = not egg
	for written: NodePath in [^"Name", ^"Level", ^"Hp", ^"Item"]:
		_Frame.follow_shadow_of(get_node(written))


func show_item(shown: bool) -> void:
	super.show_item(shown)
	_note_kind = &""
	_show_item_frame()


func show_note(note: String, kind: StringName = &"none") -> void:
	super.show_note(note, kind)
	_note_kind = kind
	_show_item_frame()


## The item's frame under its name or a note; its text in the note's color,
## white on a picked place.
func _show_item_frame() -> void:
	if _frame == null:
		return
	var held_name := get_node(^"Item") as Label
	_item_frame.visible = held_name.visible
	_item_frame.texture = _Frame.cell(_frame.picture("team/but_object"), 1 if picked else 0, 1, 2)
	if _item_frame.texture != null:
		_item_frame.size = _item_frame.texture.get_size()
	_frame.set_color(held_name, 9 if picked else NOTE_COLORS.get(_note_kind, 0))
	_Frame.follow_shadow_of(held_name)


func _paint() -> void:
	if _frame == null or pokemon == null:
		return
	var cell := 4 if pokemon.is_egg() else (2 if not pokemon.is_alive() else 0)
	if picked:
		cell += 1
	var sheet := _frame.picture("team/but_party" if _language == "fr" else "team/but_partyen")
	if sheet == null:
		sheet = _frame.picture("team/but_partyen")
	_background.texture = _cut(sheet, Rect2(0, CELL_HEIGHT * cell, sheet.get_width() if sheet != null else 0, CELL_HEIGHT))
	_show_item_frame()


static func _cut(sheet: Texture2D, region: Rect2) -> Texture2D:
	if sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = region
	return cut
