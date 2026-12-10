## Studio's battle screen (feature 33, step 9): the engine's battle screen
## drawn as the reference draws it, on 320 × 240, every number read from
## the reference's code. The message box is Studio's `message_box` window
## across the bottom, over the player's bar, gone between messages; the
## bars are Studio's, where the reference puts them; the player chooses on
## the four buttons of `battle/actions_` in the game's language, the others
## dimmed, the arrow swaying beside the chosen one, nothing said meanwhile
## ("What will {pokemon} do?" is not). Its pictures come from the look's
## `interface_folder` (`WgStudioLookConfig`). The moves, the targets, the
## ball, the banners and the trainers are still the engine's (step 9 goes
## on).
class_name WgStudioBattleScreen
extends WgBattleScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Bar := preload("res://addons/wildgrass/studio/look/studio_battle_bar.gd")

## The message window, the `message_box` skin cut by the reference's
## builder for it, across the bottom; its text 16 in and 10 down, two
## lines of 16, in colour 10.
const WINDOW := Rect2(0, 188, 320, 52)
const WINDOW_BUILDER: Array[int] = [16, 10, 288, 30, 16, 10, 16, 10]
const TEXT_AT := Vector2(16, 198)
const TEXT_WIDTH := 288
const TEXT_COLOR := 10
## Where a single battle's bars stand: the player's under the box, the
## foe's at the top right (a double's: `double_bars`, the reference's too).
const BARS: Array[Vector2] = [Vector2(2, 198), Vector2(184, 9)]
## The four buttons, FIGHT, BAG, POKÉMON, RUN, the cells of
## `battle/actions_`; all but the chosen one at 179 of 255.
const BUTTONS: Array[Vector2] = [
	Vector2(172, 172), Vector2(246, 182), Vector2(162, 201), Vector2(236, 211)
]
const DIMMED := 179.0 / 255.0
## The arrow, 10 to the left of the chosen button and 6 down: to a new one
## in 0.1 s, then 5 pixels to the left in 0.5 s and back, again and again.
const ARROW_SHIFT := Vector2(-10, 6)
const ARROW_MOVE := 0.1
const ARROW_SWAY := 5.0
const ARROW_SWAY_SECONDS := 0.5
## The buttons come in from the right edge in 0.1 s, a whole pixel at a
## time.
const SLIDE := 0.1

## The pictures the battle screen draws, read as the game starts.
const PICTURES: Array[String] = [
	"battle/actions_",
	"battle/arrow",
	"battle/battlebar_actor",
	"battle/battlebar_ally",
	"battle/battlebar_enemy",
	"battle/battlebar_",
	"battle/battlebar_exp",
	"battle/bars_hp",
	"battle/bars_exp",
	"battle/ball",
	"battlebar_gender",
	"statuts",
	"shiny",
]

var look: WgStudioLookConfig

var _frame: _Frame
var _buttons: Array[TextureRect] = []
var _cursor: TextureRect
var _cursor_from := Vector2.ZERO
var _cursor_to := Vector2.ZERO
## Seconds since the arrow went for its button.
var _cursor_time := 0.0
## Seconds since the buttons began to come in; -1: not yet.
var _slide_time := -1.0
var _menu_was_shown := false


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures, its window and the colours' palette; the battle's
## first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for font_id: String in ["0", "20"]:
		_Look.font(look_config, font_id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture_name: String in PICTURES:
		_Frame.find_picture(look_config, picture_name, language)
	_Look.skin(look_config, "message_box")
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_build()
	super._on_open(args)
	# Nothing said yet: no window.
	_show_box(false)


## The screen's clock moves the arrow and the buttons too; one starting
## in this tick starts from its beginning.
func advance(delta: float) -> void:
	var seconds := delta * speed()
	if _slide_time >= 0.0:
		_slide_time += seconds
	_cursor_time += seconds
	super.advance(delta)
	_Frame.follow_shadow_of(get_node_or_null(message))
	var shown := _node(menu).visible
	if shown and not _menu_was_shown:
		_slide_time = 0.0
	_menu_was_shown = shown
	_place_menu()
	_place_cursor()


## Studio's box goes between every two messages, the player's bar under it
## seen.
func _box_goes() -> bool:
	return battle != null


## The menu's arrow goes to the chosen button, the others dimmed.
func _show_cursor(cursor: NodePath, labels: Array[NodePath], at: int) -> void:
	if cursor != menu_cursor:
		super._show_cursor(cursor, labels, at)
		return
	for index in _buttons.size():
		_buttons[index].modulate.a = 1.0 if index == at else DIMMED
	var target := BUTTONS[at] + ARROW_SHIFT - (get_node(box) as Control).position
	_cursor_from = _cursor.position if _cursor_to != Vector2.ZERO else target
	_cursor_to = target
	_cursor_time = 0.0
	_cursor.position = _cursor_from


## Builds Studio's box, buttons and bars in place of the engine's, under
## the same names.
func _build() -> void:
	var shown_box := get_node(box) as Control
	shown_box.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	for engine_node: NodePath in [message, prompt, menu]:
		_drop(engine_node)
	var written := _frame.label(
		shown_box,
		TEXT_AT - shown_box.position,
		TEXT_WIDTH,
		HORIZONTAL_ALIGNMENT_LEFT,
		TEXT_COLOR,
		"0",
		true,
		16
	)
	written.name = String(message).get_file()
	_add_window(written)
	var shown_menu := Control.new()
	shown_menu.name = String(menu).get_file()
	shown_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown_box.add_child(shown_menu)
	_buttons.clear()
	var sheet := _frame.picture("battle/actions_")
	for index in BUTTONS.size():
		var button := _frame.sprite(shown_menu, "", BUTTONS[index] - shown_box.position)
		button.texture = _Frame.cell(sheet, index, 4, 1)
		button.name = String(menu_labels[index]).get_file()
		_buttons.append(button)
	_cursor = _frame.sprite(shown_menu, "battle/arrow", Vector2.ZERO)
	_cursor.name = String(menu_cursor).get_file()
	for slot in bars.size():
		var at := get_node(bars[slot]).get_index()
		_drop(bars[slot])
		var made := _Bar.new()
		made.name = String(bars[slot]).get_file()
		made.position = BARS[slot % 2]
		made.setup(_frame, services.pokedex)
		add_child(made)
		move_child(made, at)


## The message window behind `written`, over the bottom of the screen.
func _add_window(written: Label) -> void:
	var window := Panel.new()
	window.name = "Window"
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.show_behind_parent = true
	var skin := _Look.skin(look, "message_box")
	if skin != null:
		window.add_theme_stylebox_override(&"panel", _Look.skin_box(skin, WINDOW_BUILDER))
	else:
		window.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	written.add_child(window)
	written.move_child(window, 0)
	window.position = (
		WINDOW.position - (written.get_parent() as Control).position - written.position
	)
	window.size = WINDOW.size


## Takes the engine's node at `path` away, if the scene has it.
func _drop(path: NodePath) -> void:
	var found := get_node_or_null(path)
	if found != null:
		found.get_parent().remove_child(found)
		found.free()


## The buttons slide in from the right edge, a pixel at a time.
func _place_menu() -> void:
	if _slide_time < 0.0:
		return
	var shown_menu := get_node(menu) as Control
	# As the reference's discreet move: the pixel cut down.
	shown_menu.position.x = int(size.x * (1.0 - minf(_slide_time / SLIDE, 1.0)))


## The arrow on its way to its button, then swaying.
func _place_cursor() -> void:
	var at := _cursor_to
	if _cursor_time < ARROW_MOVE:
		at = _cursor_from.lerp(_cursor_to, _cursor_time / ARROW_MOVE)
	else:
		var swayed := fposmod(_cursor_time - ARROW_MOVE, ARROW_SWAY_SECONDS * 2.0)
		var share := swayed / ARROW_SWAY_SECONDS
		at.x -= ARROW_SWAY * (share if share <= 1.0 else 2.0 - share)
	_cursor.position = at.round()
