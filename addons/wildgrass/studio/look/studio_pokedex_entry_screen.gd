## Studio's Pokédex entry (feature 27): the engine's entry drawn as the
## reference draws it, on 320 × 240, every number read from the reference's
## code. The background drifts on from the list's; the frame
## (`pokedex/frameinfos`); the face panel; once caught, in
## `pokedex/wininfos`, the catch mark, the form's name, the genus, the types
## (`pokedex/types_<language>`), the weight and height with the language's
## decimal point, and below the description broken as the reference breaks
## it; seen only, the number, name and genus still. The key buttons at the
## bottom, a key that does nothing greyed. As
## the reference, it cries at the cry key only, its moves go round silent
## and the weight and height have two decimals. Its pictures come from the
## look's `interface_folder` (`WgStudioLookConfig`). Opened alone (by a
## script), it is the reference's single page: a screen of its own, mixed in
## and out over 16 ticks, its keys the cry and quit only.
class_name WgStudioPokedexEntryScreen
extends WgPokedexEntryScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The info panel; on it, what shows once caught.
const INFO_AT := Vector2(131, 35)
const CATCH_AT := Vector2(8, 4)
const FORM_AT := Vector2(29, 4)
const GENUS_AT := Vector2(9, 27)
const WEIGHT_AT := Vector2(9, 67)
const HEIGHT_AT := Vector2(9, 87)
const TYPE_AT: Array[Vector2] = [Vector2(25, 47), Vector2(112, 47)]
const INFO_WIDTH := 116
## A type's cell in the Pokédex's types' sheet.
const TYPE_CELL := Vector2(48, 16)
## The description's box, its lines 16 apart.
const DESCRIPTION_AT := Vector2(11, 151)
const DESCRIPTION_WIDTH := 298
## The form's name this far after the number's last pixel.
const NUMBER_GAP := 5

@export_group("Texts")
## The species' number on the info panel (`{number}`).
@export var number_word := "wg.pokedex.number"
## The key buttons' words: the habitat, the forms, the cry, back to the
## list.
@export var button_habitat_text := "wg.pokedex.button_habitat"
@export var button_forms_text := "wg.pokedex.button_forms"
@export var button_cry_text := "wg.pokedex.button_cry"
@export var button_back_text := "wg.pokedex.button_back"
## Quitting the page opened alone.
@export var button_quit_text := "wg.pokedex.button_quit"

var look: WgStudioLookConfig

var _frame: _Frame
var _face: Control
var _info: Control


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts and pictures; the entry's first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	_Parts.prepare(services)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_build()
	_frame.advance(float(args.get("drift", 0.0)))
	# Alone, a screen of its own; from the list, a page of it, at once.
	crossfade = _Look.CROSSFADE if args.has("species") else 0.0
	super._on_open(args)


func _process(delta: float) -> void:
	if _frame != null:
		_frame.advance(delta)


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## Every node, in the reference's order: the background, the frame, the
## face panel, the info panel, the description, the keys.
func _build() -> void:
	_frame.add_background(self)
	_frame.sprite(self, "pokedex/frameinfos", Vector2.ZERO).name = "Frame"
	_face = _Parts.add_face(_frame, self)
	_info = _frame.sprite(self, "pokedex/wininfos", INFO_AT)
	_info.name = "Info"
	_frame.sprite(_info, "pokedex/catch", CATCH_AT).name = "Catch"
	for pair: Array in [
		["Number", FORM_AT, _Parts.WORDS_COLOR],
		["Form", FORM_AT, _Parts.WORDS_COLOR],
		["Genus", GENUS_AT, 0],
		["Weight", WEIGHT_AT, 0],
		["Height", HEIGHT_AT, 0]
	]:
		var written := _frame.label(
			_info, pair[1], INFO_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, pair[2], "0", false, _Frame.LINE
		)
		written.name = pair[0]
	for at in TYPE_AT.size():
		_frame.sprite(_info, "", TYPE_AT[at]).name = "Type%d" % (at + 1)
	var shown_text := _frame.label(
		self,
		DESCRIPTION_AT,
		DESCRIPTION_WIDTH,
		HORIZONTAL_ALIGNMENT_LEFT,
		_Parts.WORDS_COLOR,
		"0",
		true,
		_Frame.LINE
	)
	shown_text.name = "Description"
	# Broken into lines by `wrapped`, as the reference breaks them.
	shown_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	for copy: Node in shown_text.get_children():
		(copy as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	var player := AudioStreamPlayer.new()
	player.name = "Cry"
	add_child(player)
	_frame.add_keys(self, [])
	# The engine's nodes it draws its own way; the reference's ways.
	picture = ^"None"
	title = ^"None"
	genus = ^"None"
	type_names = ^"None"
	weight_label = ^"None"
	height_label = ^"None"
	description = ^"None"
	cry_on_open = false
	wraps = true
	quiet_moves = true
	size_decimals = 2


func _show_entry(shown: Dictionary) -> void:
	if _frame == null:
		super._show_entry(shown)
		return
	var found := species.find(shown["species"])
	var form := species.form(shown["species"], shown["form"])
	var female: bool = shown.get("female", false)
	_Parts.show_face(_face, found, form, female, texts, look)
	var caught: bool = shown.get("caught", false) and form != null
	var seen := found != null and form != null
	for path: String in ["Number", "Form", "Genus"]:
		(_info.get_node(NodePath(path)) as CanvasItem).visible = seen
	for path: String in ["Catch", "Weight", "Height", "Type1", "Type2"]:
		(_info.get_node(NodePath(path)) as CanvasItem).visible = caught
	if seen:
		var number := texts.label(number_word, {"number": WgPokedexScreen.number_text(shown)})
		_put("Info/Number", number)
		var named := texts.label(form.name if not form.name.is_empty() else found.name)
		_put("Info/Form", named.to_upper())
		(part("Info/Form") as Control).position.x = (
			FORM_AT.x + _Text.width_of(look, number) + NUMBER_GAP
		)
		_put("Info/Genus", texts.label(found.genus))
	if caught:
		_put("Info/Weight", weight_words(form))
		_put("Info/Height", height_words(form))
		for at in TYPE_AT.size():
			var cell := part("Info/Type%d" % (at + 1)) as TextureRect
			cell.texture = _type_cell(form.types[at] if at < form.types.size() else &"")
			cell.size = TYPE_CELL
	var text := form.description if form != null and not form.description.is_empty() else ""
	if text.is_empty() and found != null:
		text = found.description
	_put("Description", _Text.wrapped(look, texts.label(text), DESCRIPTION_WIDTH) if caught else "")
	_show_keys(form)


## The key buttons as the reference's: the habitat, the forms, the cry,
## back; greyed, the forms with a single one to show, the cry for a form
## without one. Alone, the cry and quit, none greyed.
func _show_keys(form: WgSpeciesForm) -> void:
	if alone:
		var words := [null, null, button_cry_text, button_quit_text]
		_frame.set_keys(words, _Frame.KEY_CELLS)
		return
	var greyed: Array[bool] = [
		false, forms.size() < 2, form == null or not form.has_picture(&"cry"), false
	]
	_frame.set_keys(
		[button_habitat_text, button_forms_text, button_cry_text, button_back_text],
		_Frame.KEY_CELLS,
		greyed
	)


func _put(path: String, text: String) -> void:
	var written := part(path) as Label
	written.text = text
	_Frame.follow_shadow_of(written)


## Type `id`'s cell of the Pokédex's types' sheet; null for a type without
## a row.
func _type_cell(id: StringName) -> Texture2D:
	var row := int(look.type_rows.get(str(id), 0))
	var sheet := _Parts.types_sheet(look, _frame.language)
	if row <= 0 or sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(Vector2(0, row * TYPE_CELL.y), TYPE_CELL)
	return cut
