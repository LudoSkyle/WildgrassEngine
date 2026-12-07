## Studio's summary screen (feature 27): the engine's summary screen drawn
## as the reference draws it, on 320 × 240, every number read from the
## reference's code. The background drifts; the page's picture
## (`summary/memo`, `stats`, `moves`, `contest`, `ribbons`) over it, its
## texts on the
## reference's grid; on top, the Pokémon's name, gender, ball, marks,
## status and front picture; the key buttons at the bottom, as the page and
## the moves' picking say. Its pictures come from the look's
## `interface_folder` (`WgStudioLookConfig`). What it shows and does stays
## the engine's: it only replaces how a page is drawn.
class_name WgStudioSummaryScreen
extends WgSummaryScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Contest := preload("res://addons/wildgrass/studio/look/studio_summary_contest.gd")

## The page's picture, over the background.
const PAGE_PICTURES: Dictionary[StringName, String] = {
	&"memo": "summary/memo",
	&"stats": "summary/stats",
	&"moves": "summary/moves",
	&"contest": "summary/contest",
	&"ribbons": "summary/ribbons",
}
## Where the four moves are, as the reference.
const MOVE_CORNERS: Array[Vector2] = [
	Vector2(28, 138), Vector2(174, 138), Vector2(28, 170), Vector2(174, 170)
]
## The held move's selector: its every pixel this colour.
const HELD_COLOR := Color8(0, 200, 0)
## The nature's arrows stand a pixel off (up, down) for this part of every
## second.
const ARROW_OFF: Array[float] = [0.55, 0.95]
## An egg's front picture stands this much lower than a Pokémon's.
const EGG_OFFSET := 33
## A type's cell in the types' sheet, a category's in `skill_categories`.
const TYPE_CELL := Vector2(32, 14)

## The pictures the summary draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"summary/memo",
	"summary/stats",
	"summary/moves",
	"summary/contest",
	"summary/ribbons",
	"summary/ribbon_selector",
	"summary/title_ribbon_selector",
	"contest/star",
	"contest/hearts",
	"summary/move_selector",
	"summary/arrow_up",
	"summary/arrow_down",
	"exp_bar",
	"bar_exp",
	"menu_pokemon_hp",
	"team/hpbars",
	"skill_categories",
	"shiny",
	"icon_pokerus_affected",
	"icon_pokerus_cured",
	"battlebar_gender",
	"statuts",
]

@export_group("Texts")
## The key buttons' words, as Studio's (a key's picture beside each).
@export var button_next_text := "wg.summary.button_next"
@export var button_memo_text := "wg.summary.button_memo"
@export var button_stats_text := "wg.summary.button_stats"
@export var button_moves_text := "wg.summary.button_moves"
@export var button_quit_text := "wg.summary.button_quit"
@export var button_select_text := "wg.summary.button_select"
@export var button_switch_text := "wg.summary.button_switch"
@export var button_confirm_text := "wg.summary.button_confirm"
@export var button_cancel_text := "wg.summary.button_cancel"
@export var button_contest_text := "wg.summary.button_contest"
@export var button_ribbons_text := "wg.summary.button_ribbons"
@export var button_title_text := "wg.summary.button_title"

var look: WgStudioLookConfig
## The nature's arrows: how far they stand from their place now (-1, 0, 1).
var arrow_shift := 0

var _frame: _Frame
var _font: Font
var _font_size := 13
## The arrows' clock, from the Pokémon shown.
var _arrow_clock := 0.0
## Every node drawn, by its path under the screen.
var _pages: Dictionary[StringName, Control] = {}
var _top: Control
var _arrows: Array[TextureRect] = []
var _arrow_rows: Array[float] = [0.0, 0.0]


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures as the frame finds them, the types' sheet of the
## language, the held move's selector, the colours' palette; the summary's
## first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	types_sheet(look_config, language)
	_Contest.conditions_sheet(look_config, language)
	held_selector(look_config, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


## The types' sheet as the reference finds it: `types_<language>`, else
## `types`; read once for the look.
static func types_sheet(look_config: WgStudioLookConfig, language: String) -> Texture2D:
	var found := _Look.picture(look_config, look_config.interface_folder, "types_" + language)
	return (
		found
		if found != null
		else _Look.picture(look_config, look_config.interface_folder, "types")
	)


## `summary/move_selector` with every pixel `HELD_COLOR`, as the reference
## tints the held move's; made once for the look.
static func held_selector(look_config: WgStudioLookConfig, language: String) -> Texture2D:
	var key := "summary held selector " + look_config.interface_folder
	if not look_config.built.has(key):
		var plain := _Frame.find_picture(look_config, "summary/move_selector", language)
		var made: Texture2D = null
		if plain != null:
			# A copy: the plain selector stays as it is.
			var image := plain.get_image().duplicate() as Image
			image.convert(Image.FORMAT_RGBA8)
			for y in image.get_height():
				for x in image.get_width():
					var alpha := image.get_pixel(x, y).a
					if alpha > 0.0:
						image.set_pixel(x, y, Color(HELD_COLOR, alpha))
			made = ImageTexture.create_from_image(image)
		look_config.built[key] = made
	return look_config.built[key]


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	# The words written once, at the build: the engine's screen sets its
	# services again as it opens.
	texts = services.texts
	_frame = _Frame.new(look, texts)
	_font = _Look.font(look, "0")
	_font_size = _Look.font_size(look, "0")
	_build(not str(args.get("choose_move", "")).is_empty())
	super._on_open(args)


func _process(delta: float) -> void:
	if _frame == null:
		return
	_frame.advance(delta)
	_arrow_clock += delta
	var phase := fposmod(_arrow_clock, 1.0)
	var off := ARROW_OFF[0] <= phase and phase < ARROW_OFF[1]
	for at in _arrows.size():
		_arrows[at].position.y = _arrow_rows[at] + ((-1 if at == 0 else 1) if off else 0)
	arrow_shift = 1 if off else 0


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## How wide the reference makes `text`: from its first letter's ink to its
## last letter's (a space at either end counts whole); Godot counts every
## letter's whole advance.
func width_of(text: String, font_id := "0") -> int:
	var used := _font if font_id == "0" else _Look.font(look, font_id) as Font
	if used == null or text.is_empty():
		return 0
	var size := _Look.font_size(look, font_id)
	var whole := int(used.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var server := TextServerManager.get_primary_interface()
	var font_rid: RID = used.get_rids()[0]
	# A glyph is cached a pixel wider on each side than its ink. A letter
	# the font lacks (drawn by a fallback font) keeps Godot's width.
	if (
		not text.right(1).strip_edges().is_empty()
		and server.font_has_char(font_rid, text.unicode_at(text.length() - 1))
	):
		var last := server.font_get_glyph_index(
			font_rid, size, text.unicode_at(text.length() - 1), 0
		)
		var ink_end := (
			int(
				(
					server.font_get_glyph_offset(font_rid, Vector2i(size, 0), last).x
					+ server.font_get_glyph_size(font_rid, Vector2i(size, 0), last).x
				)
			)
			- 1
		)
		whole += ink_end - int(server.font_get_glyph_advance(font_rid, size, last).x)
	if (
		not text.left(1).strip_edges().is_empty()
		and server.font_has_char(font_rid, text.unicode_at(0))
	):
		var first := server.font_get_glyph_index(font_rid, size, text.unicode_at(0), 0)
		whole -= int(server.font_get_glyph_offset(font_rid, Vector2i(size, 0), first).x) + 1
	return whole


## `text` broken into lines as the reference breaks a long text in `width`:
## a word goes to the next line when it would pass the width, each space a
## pixel wider than the font's; a line break kept. Here the reference
## measures a word, and the space, a pixel wider than `width_of()` does.
## Without its font, the text as it is.
func wrapped(text: String, width: int) -> String:
	if _font == null:
		return text
	var space := width_of(" ") + 2
	var lines: Array[String] = []
	for paragraph: String in text.split("\n"):
		var line := ""
		var x := 0
		for word: String in paragraph.split(" ", false):
			var wide := width_of(word) + 1
			if x + wide > width and not line.is_empty():
				lines.append(line.strip_edges(false, true))
				line = ""
				x = 0
			line += word + " "
			x += wide + space
		lines.append(line.strip_edges(false, true))
	return "\n".join(lines)


func _show_pokemon() -> void:
	if _frame == null:
		return
	_arrow_clock = 0.0
	var egg := pokemon.is_egg()
	var form := pokemon.form_data()
	var face := part("Top/Picture") as TextureRect
	face.texture = pokemon.picture(&"front")
	if face.texture != null:
		var drawn := face.texture.get_size()
		face.size = drawn
		face.position = Vector2(
			55 - int(drawn.x) / 2,
			119 - drawn.y - (EGG_OFFSET if egg else (form.front_offset_y if form != null else 0))
		)
	var name_text := _write("Top/Name", _label(pokemon.display_name()))
	var gender_mark := part("Top/Gender") as TextureRect
	gender_mark.visible = not egg and not String(pokemon.species) in _config().gender_in_name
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
	gender_mark.position.x = 13 + width_of(name_text)
	var ball := _item(pokemon.ball)
	_icon("Top/Ball", ball.icon if ball != null else null)
	var held := _item(pokemon.held_item) if not egg else null
	_icon("Top/Held", held.icon if held != null else null)
	(part("Top/Shiny") as CanvasItem).visible = pokemon.is_shiny() and not egg
	var sick := part("Top/Pokerus") as TextureRect
	sick.visible = pokemon.pokerus > 0 and not egg
	sick.texture = _frame.picture(
		"icon_pokerus_affected" if pokemon.pokerus & 0x0F > 0 else "icon_pokerus_cured"
	)
	var status_mark := part("Top/Status") as TextureRect
	status_mark.texture = _Frame.cell(
		_frame.picture("statuts"), WgStudioPartyPlace.STATUS_ROWS.get(pokemon.status, 0), 1, 10
	)
	status_mark.visible = not egg and WgStudioPartyPlace.STATUS_ROWS.has(pokemon.status)
	_show_page()


func _show_page() -> void:
	if _frame == null:
		return
	for id: StringName in _pages:
		_pages[id].visible = id == page_shown
	var shown := _pages.get(page_shown) as Control
	if shown != null and not shown.has_meta(&"built"):
		# A page's nodes made the first time it shows, then kept.
		shown.set_meta(&"built", true)
		match page_shown:
			&"memo":
				_build_memo(shown)
			&"stats":
				_build_stats(shown)
			&"moves":
				_build_moves(shown)
			&"contest":
				_Contest.build_contest(self, shown)
			&"ribbons":
				_Contest.build_ribbons(self, shown)
	match page_shown:
		&"memo":
			_fill_memo()
		&"stats":
			_fill_stats()
		&"moves":
			_fill_moves()
		&"contest":
			_Contest.fill_contest(self)
		&"ribbons":
			_Contest.fill_ribbons(self)
	_show_keys()


## The key buttons as the reference's for the page and the picking: the
## down key `next`, left and right the pages they lead to, X `quit`; on
## Moves, Contest and Ribbons, C `select`; picking moves, `switch`
## (`confirm` with a move held) and `cancel`; picking a ribbon, `title` and
## `cancel`; choosing a move for an item, its question on the bottom line
## and `cancel`. A key that does nothing has no button.
func _show_keys() -> void:
	if _frame == null:
		return
	var cells: Array[int] = [_Frame.KEY_DOWN, _Frame.KEY_LEFT, _Frame.KEY_RIGHT, _Frame.KEY_CANCEL]
	if choosing_move:
		_frame.set_keys([null, null, null, button_cancel_text], cells)
		_frame.show_line(_label(move_question))
		return
	if picking:
		cells[0] = _Frame.KEY_CONFIRM
		_frame.set_keys(
			[
				button_confirm_text if move_held >= 0 else button_switch_text,
				null,
				null,
				button_cancel_text
			],
			cells
		)
		return
	if picking_ribbon:
		var ribbon := picked_ribbon()
		cells[0] = _Frame.KEY_CONFIRM
		_frame.set_keys(
			[
				button_title_text if ribbon != null and ribbon.gives_title() else null,
				null,
				null,
				button_cancel_text
			],
			cells
		)
		return
	var words: Array = [button_next_text if list.size() > 1 else null, null, null, button_quit_text]
	if page_shown in [&"moves", &"contest", &"ribbons"]:
		cells[0] = _Frame.KEY_CONFIRM
		words[0] = button_select_text if can_select() else null
	if not pokemon.is_egg() and pages.size() > 1:
		words[1] = _page_word(neighbour_page(-1))
		words[2] = _page_word(neighbour_page(1))
	_frame.set_keys(words, cells)


func _page_word(id: StringName) -> String:
	return (
		{
			&"memo": button_memo_text,
			&"stats": button_stats_text,
			&"moves": button_moves_text,
			&"contest": button_contest_text,
			&"ribbons": button_ribbons_text,
		}
		. get(id, "")
	)


func _fill_memo() -> void:
	var egg := pokemon.is_egg()
	for path: String in [
		"Dex",
		"DexNumber",
		"Level",
		"LevelNumber",
		"Type",
		"Type1",
		"Type2",
		"Trainer",
		"TrainerName",
		"Id",
		"IdNumber",
		"Experience",
		"ExperienceNumber",
		"ToNext",
		"ToNextNumber",
		"Item",
		"ItemName",
		"Exp",
		"ExpBar"
	]:
		(part("Memo/" + path) as CanvasItem).visible = not egg
	_write("Memo/Species", _label(_species_name()), true)
	if egg:
		_write("Memo/Text", wrapped(_egg_text(), 320))
		return
	var dex := _write("Memo/DexNumber", "%03d" % dex_number(), true)
	_frame.set_color(part("Memo/DexNumber") as Label, 2 if pokemon.is_shiny() else 1)
	_Frame.follow_shadow_of(part("Memo/DexNumber"))
	var level_text := _write("Memo/LevelNumber", str(pokemon.level), true)
	(part("Memo/Level") as Label).position.x = (
		COLUMNS[1]
		+ COLUMN_WIDTH
		- width_of(level_text)
		- width_of((part("Memo/Level") as Label).text)
		- 2
	)
	var types: Array = pokemon.form_data().types if pokemon.form_data() != null else []
	for at in 2:
		var shown := part("Memo/Type%d" % (at + 1)) as TextureRect
		shown.texture = _type_cell(types[at]) if at < types.size() else null
		shown.visible = shown.texture != null
	_write("Memo/TrainerName", pokemon.trainer_name, true)
	_write("Memo/IdNumber", "%05d" % (pokemon.trainer_id % 100000), true)
	_write("Memo/ExperienceNumber", str(pokemon.experience), true)
	_write("Memo/ToNextNumber", str(to_next_level()), true)
	var item := _item(pokemon.held_item) if not pokemon.held_item.is_empty() else null
	_write("Memo/ItemName", _label(item.name) if item != null else _word("no_item"), true)
	_cut_bar(
		part("Memo/ExpBar/Back/Fill") as TextureRect,
		_frame.picture("bar_exp"),
		level_progress(),
		73,
		2,
		1
	)
	_write("Memo/Text", wrapped(memo(), 320))


func _fill_stats() -> void:
	var nature: WgNature = pokemon.nature_data()
	_write(
		"Stats/Nature",
		_label(texts_used["nature"], {"nature": _label(nature.name) if nature != null else ""})
	)
	_write("Stats/HpNumber", "%d / %d" % [pokemon.hp, pokemon.max_hp()], true)
	var widest := 0
	for stat: StringName in STATS:
		widest = maxi(widest, width_of((part("Stats/" + String(stat)) as Label).text))
	for arrow: TextureRect in _arrows:
		arrow.visible = false
	for at in STATS.size():
		var stat := STATS[at]
		var factor := nature.factor(stat) if nature != null else 100
		var name_shown := part("Stats/" + String(stat)) as Label
		_frame.set_color(name_shown, 0 if factor == 100 else (3 if factor > 100 else 2))
		_Frame.follow_shadow_of(name_shown)
		_write("Stats/%sNumber" % stat, str(pokemon.stat(stat)), true)
		if factor != 100:
			var up := factor > 100
			var arrow := _arrows[0 if up else 1]
			arrow.visible = true
			arrow.position.x = COLUMNS[0] + widest + 2
			_arrow_rows[0 if up else 1] = FIRST_LINE + (at + 2) * LINE + (4 if up else 3)
			arrow.position.y = _arrow_rows[0 if up else 1]
	for at in WgPokemon.STATS.size():
		var stat: StringName = WgPokemon.STATS[at]
		var line := 1 if stat == &"hp" else STATS.find(stat) + 2
		_write("Stats/Ev%d" % line, _label(texts_used["evs"], {"value": pokemon.evs.get(stat, 0)}))
		_write("Stats/Iv%d" % line, _label(texts_used["ivs"], {"value": pokemon.ivs.get(stat, 0)}))
	var rate := clampf(float(pokemon.hp) / maxi(pokemon.max_hp(), 1), 0.0, 1.0)
	_cut_bar(part("Stats/HpBar/Fill") as TextureRect, _frame.picture("team/hpbars"), rate, 52, 4, 3)
	var ability: WgAbility = (
		abilities.find(pokemon.ability)
		if abilities != null and not pokemon.ability.is_empty()
		else null
	)
	var said := _write("Stats/Ability", _word("ability") + ": ")
	(part("Stats/AbilityName") as Label).position.x = 13 + width_of(said)
	_write("Stats/AbilityName", _label(ability.name) if ability != null else "")
	_write(
		"Stats/AbilityText", wrapped(_label(ability.description) if ability != null else "", 294)
	)


func _fill_moves() -> void:
	var count := pokemon.moves.size()
	var cursor := clampi(move_cursor, 0, maxi(count - 1, 0))
	for at in MOVE_CORNERS.size():
		var slot := part("Moves/Move%d" % at) as Control
		slot.visible = at < count
		if at >= count:
			continue
		var move: WgMove = _move(pokemon.moves[at].move)
		var selector := slot.get_node(^"Selector") as TextureRect
		selector.visible = at == cursor or at == move_held
		selector.texture = (
			held_selector(look, _frame.language)
			if at == move_held
			else _frame.picture("summary/move_selector")
		)
		(slot.get_node(^"Type") as TextureRect).texture = (
			_type_cell(move.type) if move != null else null
		)
		_write(
			"Moves/Move%d/Name" % at,
			_label(move.name) if move != null else String(pokemon.moves[at].move)
		)
		_write("Moves/Move%d/Pp" % at, "%d / %d" % [pokemon.moves[at].pp, pokemon.moves[at].max_pp])
	var shown: WgMove = _move(pokemon.moves[cursor].move) if count > 0 else null
	for path: String in ["Power", "Accuracy", "Description", "MoveType", "Category"]:
		(part("Moves/" + path) as CanvasItem).visible = shown != null
	if shown == null:
		return
	_write("Moves/Power", str(shown.power) if shown.power > 0 else _word("none"), true)
	_write("Moves/Accuracy", str(shown.accuracy) if shown.accuracy > 0 else _word("none"), true)
	_write("Moves/Description", wrapped(_label(shown.description), 195))
	(part("Moves/MoveType") as TextureRect).texture = _type_cell(shown.type)
	(part("Moves/Category") as TextureRect).texture = _Frame.cell(
		_frame.picture("skill_categories"), shown.category, 1, 3
	)


## Writes `text` in the label at `path`, its shadow too; right-aligned in
## its box as the reference (the box's right edge less the text's width),
## or centred if made so (half the room left, rounded down). Returns the
## text.
func _write(path: String, text: String, right := false) -> String:
	var written := part(path) as Label
	written.text = text
	var box: Vector2 = written.get_meta(&"box")
	if right:
		written.position.x = box.x + box.y - width_of(text)
	elif written.get_meta(&"centred", false):
		written.position.x = box.x + floori((box.y - width_of(text)) / 2.0)
	_Look.follow_shadow(written)
	return text


func _icon(path: String, texture: Texture2D) -> void:
	var shown := part(path) as TextureRect
	shown.texture = texture
	shown.visible = texture != null
	if texture != null:
		shown.size = texture.get_size()


## Type `id`'s cell of the types' sheet; null for a type without a row.
func _type_cell(id: Variant) -> Texture2D:
	var row := int(look.type_rows.get(str(id), 0))
	var sheet := types_sheet(look, _frame.language)
	if row <= 0 or sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(Vector2(0, row * TYPE_CELL.y), TYPE_CELL)
	return cut


## A bar as the reference's: `fill` cut from `sheet` below its background
## (`height` a row, `states` rows), `width` × the rate rounded up, a pixel
## at least; the row of the rate's third when there are three.
func _cut_bar(
	fill: TextureRect, sheet: Texture2D, rate: float, width: int, height: int, states: int
) -> void:
	var back := fill.get_parent() as TextureRect
	if sheet == null:
		return
	var top := sheet.get_height() - states * height
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(0, 0, sheet.get_width(), top)
	back.texture = cut
	back.size = cut.region.size
	var shown := maxi(ceili(width * rate), 1) if rate > 0.0 else 0
	var state := WgPartyPlace.bar_state(rate) if states == 3 else 0
	var part_cut := AtlasTexture.new()
	part_cut.atlas = sheet
	part_cut.region = Rect2(0, top + height * state, shown, height)
	fill.texture = part_cut
	fill.size = Vector2(shown, height)
	fill.visible = shown > 0


## A text in its box: at (`x`, `y`), `width` wide, `height` high, in
## `color`, font `font`; `name` under `parent`. Right-aligned and centred
## texts are placed by `_write`.
func _box_text(
	parent: Node,
	text_name: String,
	x: int,
	y: int,
	width: int,
	color: int,
	font := "0",
	height := 16,
	wrap := false,
	align := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var made := _frame.label(
		parent, Vector2(x, y), width, HORIZONTAL_ALIGNMENT_LEFT, color, font, wrap, height
	)
	made.name = text_name
	made.set_meta(&"box", Vector2(x, width))
	made.set_meta(&"centred", align == HORIZONTAL_ALIGNMENT_CENTER)
	if wrap:
		# Broken into lines by `wrapped`, as the reference breaks them.
		made.autowrap_mode = TextServer.AUTOWRAP_OFF
		for copy: Node in made.get_children():
			(copy as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	return made


## A grid line's text: line `line`, column `column` (`dx`), as the
## reference's `add_line`.
func _grid(
	parent: Node, text_name: String, line: int, column: int, color: int, words := ""
) -> Label:
	var made := _box_text(
		parent, text_name, COLUMNS[column], FIRST_LINE + line * LINE, COLUMN_WIDTH, color
	)
	if not words.is_empty():
		made.text = _word(words)
		_Look.follow_shadow(made)
	return made


## The nodes every page shares; choosing a move, the bottom line too.
func _build(choosing: bool) -> void:
	_frame.add_background(self)
	for id: StringName in PAGE_PICTURES:
		var holder := Control.new()
		holder.name = String(id).capitalize()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.visible = false
		add_child(holder)
		_frame.sprite(holder, PAGE_PICTURES[id], Vector2.ZERO).name = "Picture"
		_pages[id] = holder
	_build_top()
	_frame.add_keys(self, [null, null, null, null])
	if choosing:
		_frame.add_line(self)
	# The engine's own nodes: none here.
	picture = ^"None"
	name_label = ^"None"
	gender = ^"None"
	marks = ^"None"
	page = ^"None"
	keys = ^"None"


func _build_top() -> void:
	_top = Control.new()
	_top.name = "Top"
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_frame.sprite(_top, "", Vector2.ZERO).name = "Picture"
	_box_text(_top, "Name", 11, 8, 100, 9)
	_frame.sprite(_top, "", Vector2(0, 10)).name = "Gender"
	_frame.sprite(_top, "", Vector2(78, 90)).name = "Held"
	_frame.sprite(_top, "", Vector2(81, 0)).name = "Ball"
	_frame.sprite(_top, "shiny", Vector2(11, 27)).name = "Shiny"
	_frame.sprite(_top, "icon_pokerus_affected", Vector2(90, 27)).name = "Pokerus"
	_frame.sprite(_top, "", Vector2(10, 108)).name = "Status"


func _build_memo(memo_page: Control) -> void:
	_grid(memo_page, "Name", 0, 0, 0, "name")
	_grid(memo_page, "Dex", 1, 0, 0, "dex_number")
	_grid(memo_page, "Level", 1, 1, 0, "level")
	_grid(memo_page, "Type", 2, 0, 0, "type")
	_grid(memo_page, "Trainer", 3, 0, 0, "trainer")
	_grid(memo_page, "Id", 3, 1, 0, "trainer_id")
	_grid(memo_page, "Experience", 4, 0, 0, "experience")
	_grid(memo_page, "ToNext", 5, 0, 0, "to_next")
	_grid(memo_page, "Item", 6, 0, 0, "item")
	_box_text(memo_page, "Exp", 11, 125, 56, 20, "20", 13).text = "EXP"
	_Look.follow_shadow(memo_page.get_node(^"Exp"))
	_grid(memo_page, "Species", 0, 1, 1)
	_grid(memo_page, "DexNumber", 1, 0, 1)
	_grid(memo_page, "LevelNumber", 1, 1, 1)
	_grid(memo_page, "IdNumber", 3, 1, 1)
	_grid(memo_page, "ExperienceNumber", 4, 1, 1)
	_grid(memo_page, "ToNextNumber", 5, 1, 1)
	_grid(memo_page, "ItemName", 6, 1, 1)
	_box_text(memo_page, "TrainerName", COLUMNS[0], FIRST_LINE + 3 * LINE, 92, 1)
	_frame.sprite(memo_page, "", Vector2(241, FIRST_LINE + 34)).name = "Type1"
	_frame.sprite(memo_page, "", Vector2(275, FIRST_LINE + 34)).name = "Type2"
	_box_text(memo_page, "Text", 13, 138, 320, 0, "0", 16, true)
	var bar := _frame.sprite(memo_page, "exp_bar", Vector2(30, 129))
	bar.name = "ExpBar"
	# The bar's background and its fill, `bar_exp`, a pixel in.
	var back := _frame.sprite(bar, "", Vector2(1, 1))
	back.name = "Back"
	_frame.sprite(back, "", Vector2.ZERO).name = "Fill"


func _build_stats(stats_page: Control) -> void:
	_grid(stats_page, "Nature", 0, 0, 0)
	_grid(stats_page, "Hp", 1, 0, 0, "hp")
	for at in STATS.size():
		_grid(stats_page, String(STATS[at]), at + 2, 0, 0, String(STATS[at]))
	_grid(stats_page, "HpNumber", 1, 0, 1)
	for at in STATS.size():
		_grid(stats_page, "%sNumber" % STATS[at], at + 2, 0, 1)
	for line in range(1, 7):
		_box_text(stats_page, "Ev%d" % line, 216, FIRST_LINE + line * LINE, COLUMN_WIDTH, 0)
		_box_text(stats_page, "Iv%d" % line, 260, FIRST_LINE + line * LINE, COLUMN_WIDTH, 0)
	var hp_frame := _frame.sprite(stats_page, "", Vector2(11, 128))
	hp_frame.name = "HpFrame"
	var hp_sheet := _frame.picture("menu_pokemon_hp")
	if hp_sheet != null:
		var cut := AtlasTexture.new()
		cut.atlas = hp_sheet
		cut.region = Rect2(0, 0, 67, 6)
		hp_frame.texture = cut
		hp_frame.size = cut.region.size
	var hp_bar := _frame.sprite(stats_page, "", Vector2(25, 129))
	hp_bar.name = "HpBar"
	_frame.sprite(hp_bar, "", Vector2.ZERO).name = "Fill"
	_box_text(stats_page, "Ability", 13, 138, 100, 0)
	_box_text(stats_page, "AbilityName", 13, 138, 294, 1)
	_box_text(stats_page, "AbilityText", 13, 154, 294, 0, "0", 16, true)
	_arrows.clear()
	for picture: String in ["summary/arrow_up", "summary/arrow_down"]:
		var arrow := _frame.sprite(stats_page, picture, Vector2.ZERO)
		arrow.name = "ArrowUp" if picture.ends_with("up") else "ArrowDown"
		arrow.visible = false
		_arrows.append(arrow)


func _build_moves(moves_page: Control) -> void:
	_grid(moves_page, "TypeWord", 0, 0, 0, "type")
	_grid(moves_page, "CategoryWord", 1, 0, 0, "category")
	_grid(moves_page, "PowerWord", 0, 1, 0, "power")
	_grid(moves_page, "AccuracyWord", 1, 1, 0, "accuracy")
	_grid(moves_page, "Power", 0, 1, 1)
	_grid(moves_page, "Accuracy", 1, 1, 1)
	_box_text(moves_page, "Description", COLUMNS[0], FIRST_LINE + 2 * LINE, 195, 1, "0", 16, true)
	_frame.sprite(moves_page, "", Vector2(175, 21)).name = "MoveType"
	_frame.sprite(moves_page, "", Vector2(175, 37)).name = "Category"
	for at in MOVE_CORNERS.size():
		var slot := Control.new()
		slot.name = "Move%d" % at
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = MOVE_CORNERS[at]
		moves_page.add_child(slot)
		var selector := _frame.sprite(slot, "summary/move_selector", Vector2(-8, 0))
		selector.name = "Selector"
		_frame.sprite(slot, "", Vector2(0, 2)).name = "Type"
		_box_text(slot, "Name", 34, 0, 110, 0)
		_box_text(slot, "PpWord", 34, 16, 110, 0).text = _word("pp")
		_Look.follow_shadow(slot.get_node(^"PpWord"))
		_box_text(slot, "Pp", 34, 16, 100, 1, "0", 16, false, HORIZONTAL_ALIGNMENT_CENTER)
