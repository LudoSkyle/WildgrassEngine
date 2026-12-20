## Choosing the move to forget drawn as Studio draws it (feature 29): the
## map blurred beneath, `skill_learn/skill_learn` at (3, 8); the Pokémon's
## front picture, name and gender; the move under the cursor's type,
## category, power, accuracy and description; the new move ("New Move!"
## blinking, which the reference left to do) and the four known, each its
## selector (green when marked to forget), type, name and PP, at the
## reference's places. Point `wildgrass/screens/move_teaching` to its scene.
class_name WgStudioMoveTeachingScreen
extends WgMoveTeachingScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _BlurShader := preload("res://addons/wildgrass/studio/look/studio_blur.gdshader")

const PICTURES: Array[String] = [
	"skill_learn/skill_learn",
	"skill_learn/move_selector",
	"skill_learn/new_move_selector",
	"skill_categories",
	"battlebar_gender"
]
## The four known moves' corners, as the reference's.
const CORNERS: Array[Vector2] = [
	Vector2(28, 156), Vector2(174, 156), Vector2(28, 188), Vector2(174, 188)
]
## A move marked to forget: its selector in this colour.
const FORGET_COLOR := Color8(0, 200, 0)
## The front picture's foot, and the new move's place.
const FOOT := Vector2(56, 125)
const NEW_AT := Vector2(35, 133)
## "New Move!" shows and hides this often.
const BLINK_SECONDS := 0.5

var look: WgStudioLookConfig

var _frame: _Frame
var _clock := 0.0
var _forget_selector: Texture2D


## Reads what the screen draws, at the game's start.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	WgStudioSummaryScreen.types_sheet(look_config, language)
	forget_selector(look_config, language)


## `skill_learn/move_selector` with every pixel `FORGET_COLOR`, as the
## reference tints a move marked to forget; made once for the look.
static func forget_selector(look_config: WgStudioLookConfig, language: String) -> Texture2D:
	var key := "forget selector " + look_config.interface_folder
	if not look_config.built.has(key):
		var plain := _Frame.find_picture(look_config, "skill_learn/move_selector", language)
		var made: Texture2D = null
		if plain != null:
			# A copy: the plain selector stays as it is.
			var image := plain.get_image().duplicate() as Image
			image.convert(Image.FORMAT_RGBA8)
			for y in image.get_height():
				for x in image.get_width():
					var alpha := image.get_pixel(x, y).a
					if alpha > 0.0:
						image.set_pixel(x, y, Color(FORGET_COLOR, alpha))
			made = ImageTexture.create_from_image(image)
		look_config.built[key] = made
	return look_config.built[key]


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	texts = services.texts
	_frame = _Frame.new(look, texts)
	_forget_selector = forget_selector(look, _frame.language)
	_build()
	super._on_open(args)


func _build() -> void:
	var blur := ColorRect.new()
	blur.name = "Blur"
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur_material := ShaderMaterial.new()
	blur_material.shader = _BlurShader
	blur.material = blur_material
	add_child(blur)
	_frame.sprite(self, "skill_learn/skill_learn", Vector2(3, 8)).name = "Frame"
	_frame.sprite(self, "", Vector2.ZERO).name = "Face"
	var named := _text("Name", Vector2(11, 13), 0, HORIZONTAL_ALIGNMENT_LEFT, 10, 13)
	pokemon_name = get_path_to(named)
	_frame.sprite(self, "", Vector2(0, 15)).name = "Gender"
	# The move under the cursor.
	var info_node := Control.new()
	info_node.name = "Info"
	info_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info_node)
	info = get_path_to(info_node)
	for word: Array in [
		["TypeWord", Vector2(114, 16), type_text],
		["CategoryWord", Vector2(114, 32), category_text],
		["PowerWord", Vector2(211, 16), power_text],
		["AccuracyWord", Vector2(211, 32), accuracy_text]
	]:
		_text(word[0], word[1], 95, HORIZONTAL_ALIGNMENT_LEFT, 0, 16, info_node).text = _label(
			word[2]
		)
	_text("Power", Vector2(211, 16), 95, HORIZONTAL_ALIGNMENT_RIGHT, 1, 16, info_node)
	_text("Accuracy", Vector2(211, 32), 95, HORIZONTAL_ALIGNMENT_RIGHT, 1, 16, info_node)
	var said := _frame.label(
		info_node, Vector2(114, 48), 195, HORIZONTAL_ALIGNMENT_LEFT, 1, "0", true, 16
	)
	said.name = "Description"
	_frame.sprite(info_node, "", Vector2(175, 17)).name = "Type"
	_frame.sprite(info_node, "", Vector2(175, 33)).name = "Category"
	# The new move.
	var fresh := Control.new()
	fresh.name = "New"
	fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fresh)
	new_move = get_path_to(fresh)
	var selector := _frame.sprite(fresh, "skill_learn/new_move_selector", NEW_AT + Vector2(61, -2))
	selector.name = "Selector"
	_hit_over(selector)
	_text("Label", NEW_AT + Vector2(6, 2), 0, HORIZONTAL_ALIGNMENT_LEFT, 10, 14, fresh)
	_text("Name", NEW_AT + Vector2(66, 3), 0, HORIZONTAL_ALIGNMENT_LEFT, 0, 14, fresh)
	_frame.sprite(fresh, "", NEW_AT + Vector2(155, 2)).name = "Type"
	_text("Pp", NEW_AT + Vector2(194, 3), 0, HORIZONTAL_ALIGNMENT_LEFT, 0, 14, fresh)
	_text("PpWord", NEW_AT + Vector2(234, 3), 0, HORIZONTAL_ALIGNMENT_LEFT, 0, 14, fresh)
	# The four known.
	var grid := Control.new()
	grid.name = "Known"
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)
	known = get_path_to(grid)
	for at in CORNERS.size():
		var corner := CORNERS[at]
		var row := Control.new()
		row.name = "Move%d" % at
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(row)
		var place := _frame.sprite(row, "skill_learn/move_selector", corner + Vector2(-8, 0))
		place.name = "Selector"
		_hit_over(place)
		_frame.sprite(row, "", corner + Vector2(0, 2)).name = "Type"
		_text("Name", corner + Vector2(34, 1), 0, HORIZONTAL_ALIGNMENT_LEFT, 0, 16, row)
		_text("Pp", corner + Vector2(34, 18), 0, HORIZONTAL_ALIGNMENT_LEFT, 1, 16, row)
		_text("PpWord", corner + Vector2(74, 18), 0, HORIZONTAL_ALIGNMENT_LEFT, 0, 16, row)


## Where the pointer finds a move: its selector's place, though the
## selector shows only under the cursor.
func _hit_over(selector: TextureRect) -> void:
	var hit := Control.new()
	hit.name = "Hit"
	hit.position = selector.position
	hit.size = selector.size
	selector.get_parent().add_child(hit)


func _pointer_row(at: int) -> Control:
	var path := String(new_move) if at == NEW else String(known) + "/Move%d" % at
	return get_node(path + "/Hit") as Control


func _text(
	text_name: String,
	at: Vector2,
	width: int,
	align: HorizontalAlignment,
	color: int,
	height: int,
	parent: Node = self
) -> Label:
	var made := _frame.label(parent, at, width, align, color, "0", false, height)
	made.name = text_name
	return made


## The picture, the gender, the moves as Studio writes them: "PP" apart,
## "pp / most".
func refresh() -> void:
	super.refresh()
	if _frame == null:
		return
	var form := pokemon.form_data()
	var face := get_node("Face") as TextureRect
	face.texture = pokemon.picture(&"front")
	if face.texture != null:
		var drawn := face.texture.get_size()
		face.size = drawn
		face.position = Vector2(
			FOOT.x - int(drawn.x) / 2,
			FOOT.y - drawn.y - (form.front_offset_y if form != null else 0)
		)
	var gender_mark := get_node("Gender") as TextureRect
	var name_text := get_node(pokemon_name) as Label
	gender_mark.visible = (
		pokemon.gender != WgPokemon.Gender.NONE
		and not pokemon.species in [&"nidoran_f", &"nidoran_m", &"nidoranf", &"nidoranm"]
	)
	gender_mark.texture = _Frame.cell(
		_frame.picture("battlebar_gender"),
		1 if pokemon.gender == WgPokemon.Gender.MALE else 2,
		3,
		1
	)
	gender_mark.position.x = name_text.position.x + name_text.get_minimum_size().x + 2
	var fresh: WgMove = maker.move_of(move)
	_write(String(new_move) + "/Pp", "%d / %d" % [fresh.pp, fresh.pp])
	_write(String(new_move) + "/PpWord", _label(pp_text))
	(get_node(String(new_move) + "/Type") as TextureRect).texture = _type_cell(fresh.type)
	for at in WgPokemon.MOVES:
		var slot: WgMoveSlot = pokemon.moves[at] if at < pokemon.moves.size() else null
		var found: WgMove = maker.move_of(slot.move) if slot != null else null
		var row := get_node(String(known) + "/Move%d" % at) as CanvasItem
		row.visible = found != null
		if found == null:
			continue
		_write(String(known) + "/Move%d/Pp" % at, "%d / %d" % [slot.pp, slot.max_pp])
		_write(String(known) + "/Move%d/PpWord" % at, _label(pp_text))
		(get_node(String(known) + "/Move%d/Type" % at) as TextureRect).texture = _type_cell(
			found.type
		)
	var shown: WgMove = maker.move_of(move if cursor == NEW else pokemon.moves[cursor].move)
	if shown != null:
		_write(String(info) + "/Power", str(shown.power) if shown.power > 0 else _label(none_text))
		_write(
			String(info) + "/Accuracy",
			str(shown.accuracy) if shown.accuracy > 0 else _label(none_text)
		)
		(get_node(String(info) + "/Type") as TextureRect).texture = _type_cell(shown.type)
		(get_node(String(info) + "/Category") as TextureRect).texture = _Frame.cell(
			_frame.picture("skill_categories"), shown.category, 1, 3
		)
	for written: Node in find_children("*", "Label", true, false):
		_Frame.follow_shadow_of(written)


## The selectors: the cursor's, the marked one's in green.
func _show_cursor() -> void:
	if _frame == null:
		super._show_cursor()
		return
	(get_node(String(new_move) + "/Selector") as CanvasItem).visible = cursor == NEW
	for at in CORNERS.size():
		var selector := get_node(String(known) + "/Move%d/Selector" % at) as TextureRect
		selector.visible = at == cursor or at == marked
		selector.texture = (
			_forget_selector if at == marked else _frame.picture("skill_learn/move_selector")
		)


func _process(delta: float) -> void:
	_clock += delta
	var shown := int(_clock / BLINK_SECONDS) % 2 == 0
	var word := get_node_or_null(String(new_move) + "/Label") as CanvasItem
	if word != null:
		word.visible = shown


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


func _write(path: String, text: String) -> void:
	var found := get_node_or_null(path) as Label
	if found != null:
		found.text = text
