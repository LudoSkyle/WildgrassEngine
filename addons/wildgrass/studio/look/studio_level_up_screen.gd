## The stats of a Pokémon that grew a level drawn as Studio draws them
## (feature 29): a window of the `message` windowskin, 140 × 180, 2 pixels
## from the right edge, on the bottom; the Pokémon's icon, moving as on the
## party screen, its name beside it, then each stat's words and "new
## (+gain)" in color 1, a row of 16 pixels each from below the icon, as the
## reference's window places them. Point `wildgrass/screens/level_up` to
## its scene.
class_name WgStudioLevelUpScreen
extends WgLevelUpScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The window, as the reference's: its size, and its place on the screen.
const WINDOW_SIZE := Vector2(140, 180)
const WINDOW_RIGHT_GAP := 2
## The windowskin it is drawn with.
const SKIN := "message"
## A row's height, under the icon.
const ROW := 16

var look: WgStudioLookConfig

var _frame: _Frame
var _sheet: Texture2D
var _drawings := 1
var _step := 0.0
var _clock := 0.0


## Reads what the window draws, at the game's start: the theme, the font,
## the windowskin.
static func _prepare(services: Object) -> void:
	var look_config := _Look.config_of(services.get(&"config"))
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	_Look.skin(look_config, SKIN)


func _on_open(args: Dictionary) -> void:
	var registry: Variant = _service(args, &"config")
	if registry == null:
		var talk: Variant = _service(args, &"dialogue")
		registry = talk.get(&"_config") if talk is Object and talk != null else null
	look = _Look.config_of(registry)
	theme = _Look.text_theme(look)
	texts = _service(args, &"texts")
	_frame = _Frame.new(look, texts)
	_build()
	super._on_open(args)


func _build() -> void:
	var window := Panel.new()
	window.name = "Panel"
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var screen := get_viewport_rect().size if is_inside_tree() else Vector2(320, 240)
	window.position = Vector2(screen.x - WINDOW_SIZE.x - WINDOW_RIGHT_GAP, screen.y - WINDOW_SIZE.y)
	window.size = WINDOW_SIZE
	var skin := _Look.skin(look, SKIN)
	var builder := _Look.builder_of(SKIN, look.builders)
	if skin != null:
		window.add_theme_stylebox_override(&"panel", _Look.skin_box(skin, builder))
	add_child(window)
	# The contents, inside the builder's margins.
	var inside := Vector2(int(builder[4]), int(builder[5]))
	var width: float = WINDOW_SIZE.x - int(builder[4]) - int(builder[6])
	var shown := _frame.sprite(window, "", inside)
	shown.name = "Icon"
	icon = get_path_to(shown)
	var named := _frame.label(window, inside + Vector2(34, 0), int(width) - 34, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", false, 32)
	named.name = "Name"
	pokemon_name = get_path_to(named)
	var rows := Control.new()
	rows.name = "Stats"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(rows)
	stats = get_path_to(rows)
	for at in stat_texts.size():
		var row := Control.new()
		row.name = "Row%d" % at
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_child(row)
		var top := inside + Vector2(0, 32 + (at + 1) * ROW)
		_frame.label(row, top, int(width), HORIZONTAL_ALIGNMENT_LEFT, 0).name = "Name"
		_frame.label(row, top, int(width), HORIZONTAL_ALIGNMENT_RIGHT, 1).name = "Value"


## The icon's drawings, moving as on the party screen.
func show_stats() -> void:
	super.show_stats()
	var form := pokemon.form_data()
	_sheet = form.picture(&"icon", pokemon.is_shiny(), pokemon.gender == WgPokemon.Gender.FEMALE) if form != null else null
	_drawings = maxi(_sheet.get_width() / _sheet.get_height(), 1) if _sheet != null and _sheet.get_height() > 0 else 1
	_step = WgPartyPlace.icon_step(pokemon)
	for row: Node in get_node(stats).get_children():
		for written: Node in row.get_children():
			_Frame.follow_shadow_of(written)
	_Frame.follow_shadow_of(get_node(pokemon_name))


func _process(delta: float) -> void:
	if _sheet == null or _drawings <= 1 or _step <= 0.0:
		return
	_clock += delta
	var drawing := int(_clock / _step) % _drawings
	var shown := get_node_or_null(icon) as TextureRect
	var cut := shown.texture as AtlasTexture if shown != null else null
	if cut != null:
		cut.region = Rect2(drawing * _sheet.get_height(), 0, _sheet.get_height(), _sheet.get_height())
