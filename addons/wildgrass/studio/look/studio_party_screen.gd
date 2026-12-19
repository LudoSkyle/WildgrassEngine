## Studio's party screen (feature 27): the engine's party screen drawn as the
## reference draws it, on 320 × 240, every number read from the reference's
## code. The background drifts; six places (`WgStudioPartyPlace`) in two
## columns, the right one 24 pixels lower; the header `team/frame` in the
## game's language;
## the cursor `team/cursors`, its two drawings a second each; while asking,
## the screen darkened but the place (`team/dark<n>`, 8 frames in and out),
## the question on the bottom line, the choices in button windows by the
## place; the key buttons at the bottom. Its pictures come from the look's
## `interface_folder` (`WgStudioLookConfig`).
class_name WgStudioPartyScreen
extends WgPartyScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The places' corners: two columns, the right one lower, as the reference.
const PLACES: Array[Vector2] = [
	Vector2(15, 7),
	Vector2(175, 31),
	Vector2(15, 71),
	Vector2(175, 95),
	Vector2(15, 135),
	Vector2(175, 159)
]
## The cursor's two drawings in `team/cursors.png`, by its place.
const CURSOR_CELLS: Array[Rect2] = [Rect2(0, 0, 132, 52), Rect2(0, 64, 132, 52)]
const CURSOR_AT := Vector2(3, 3)
const CURSOR_SECONDS := 1.0
## The choices' windows by the place: their corner, kept above the bottom
## bar and within the screen.
const CHOICES_AT := Vector2(53, 32)
const SCREEN := Vector2(320, 240)
const BAR_TOP := 214
## The darkening's fade, in frames, and its height (the key bar stays).
const DARK_FRAMES := 8
const DARK_HEIGHT := 214
const FRAME := 1.0 / 60.0

## The pictures the party draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"team/win_txt",
	"team/select_button",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"team/frame",
	"team/cursors",
	"team/but_party",
	"team/item",
	"team/hpbars",
	"team/but_object",
	"statuts",
	"battlebar_gender",
	"team/dark1",
	"team/dark2",
	"team/dark3",
	"team/dark4",
	"team/dark5",
	"team/dark6",
]

@export_group("Texts")
## The key buttons' words: summary, move a Pokémon, move an item, cancel;
## in the `team` mode, the last one confirms; cancel hidden when the screen
## can't be left (the reference shows it).
@export var key_info_text := "wg.party.key_info"
@export var key_move_text := "wg.party.key_move"
@export var key_move_item_text := "wg.party.key_move_item"
@export var key_cancel_text := "wg.party.key_cancel"
@export var key_confirm_text := "wg.party.key_confirm"

var look: WgStudioLookConfig
## The choice under the cursor while asking; -1 otherwise.
var choice: int:
	get:
		return _frame.choice if _frame != null else -1
## The darkening's opacity, 0 to 1.
var dark := 0.0

var _frame: _Frame
var _clock := 0.0
var _cursor_mark: TextureRect
var _dark: TextureRect
var _dark_target := 0.0


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures as the frame finds them, the cursor and the colours'
## palette; the party's first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	_Look.picture(look_config, look_config.skins_folder, "cursor")
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_build_look(StringName(args.get("mode", &"menu")), bool(args.get("leave", true)))
	place_scene = preload("res://addons/wildgrass/studio/look/studio_party_place.tscn")
	positions = PLACES
	super._on_open(args)
	if is_closed():
		return
	_show_cursor()


func _process(delta: float) -> void:
	_clock += delta
	_frame.advance(delta)
	if _cursor_mark != null and _cursor_mark.texture is AtlasTexture:
		(_cursor_mark.texture as AtlasTexture).region = CURSOR_CELLS[
			int(_clock / CURSOR_SECONDS) % 2
		]
	if dark != _dark_target:
		dark = move_toward(dark, _dark_target, delta / (DARK_FRAMES * FRAME))
		_dark.modulate.a = dark
		_dark.visible = dark > 0.0


## While choosing, up and down held go again every 0.15 s, as the
## reference's choices (`studio_frame.gd`); else as the engine's screen.
func _repeats(key: String) -> bool:
	return _frame.repeats(key) or super._repeats(key)


func _repeat_pace(key: String) -> Vector2:
	var paced := _frame.repeat_pace(key)
	return paced if paced != Vector2.ZERO else super._repeat_pace(key)


func _on_input(event: InputEvent) -> bool:
	return _frame.handle(event, dialogue, self) or super._on_input(event)


func _made(place: WgPartyPlace) -> void:
	if place is WgStudioPartyPlace:
		(place as WgStudioPartyPlace).setup(_frame)


## As the reference asks: the screen darkened but the place, the question on
## the bottom line, the choices in button windows by the place.
func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	_dark.texture = _frame.picture("team/dark%d" % (index + 1))
	if _dark.texture != null:
		var cut := AtlasTexture.new()
		cut.atlas = _dark.texture
		cut.region = Rect2(0, 0, _dark.texture.get_width(), DARK_HEIGHT)
		_dark.texture = cut
		_dark.size = cut.region.size
	_dark_target = 1.0
	var picked := await _frame.ask(text, choices, values, cancel, _choices_place)
	_dark_target = 0.0
	# Back to what the mode asks.
	_ask_nothing()
	return picked


## By the place, its corner at +53, +32; past the bottom bar, moved up all
## its rows but one, as the reference, and no higher than the screen's top;
## moved left to stay on the screen (the reference lets the right column's
## go past the edge).
func _choices_place(size: Vector2) -> Vector2:
	var corner := PLACES[index] + CHOICES_AT if index < PLACES.size() else CHOICES_AT
	var rows := int((size.y - 6) / _Frame.CHOICE_LINE)
	if corner.y + size.y > BAR_TOP:
		corner.y = maxf(corner.y - (rows - 1) * _Frame.CHOICE_LINE, 0.0)
	corner.x = minf(corner.x, SCREEN.x - size.x)
	return corner


func _show_cursor() -> void:
	if _cursor_mark == null or index >= _places.size():
		return
	_cursor_mark.position = _places[index].position + CURSOR_AT


## The mode's question on the bottom line, the key buttons it covers hidden.
func _ask(text: String) -> void:
	if _frame != null:
		_frame.show_line(texts.label(text))


func _ask_nothing() -> void:
	if mode != &"menu":
		super._ask_nothing()
		return
	if _frame != null:
		_frame.show_line("")


func _build_look(shown_mode: StringName, can_leave: bool) -> void:
	_frame.add_background(self)
	var holder := Control.new()
	holder.name = "Places"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	places = get_path_to(holder)
	_dark = _frame.sprite(self, "", Vector2.ZERO)
	_dark.name = "Dark"
	_dark.visible = false
	_dark.modulate.a = 0.0
	# The reference's `FrameFR` in French, `FrameEN` else; `frameen` for a
	# language it has none of (the reference's shows nothing).
	var header := _frame.sprite(self, "team/frame", Vector2.ZERO)
	header.name = "Header"
	_cursor_mark = _frame.sprite(self, "", Vector2.ZERO)
	_cursor_mark.name = "Mark"
	var sheet := _frame.picture("team/cursors")
	if sheet != null:
		var cut := AtlasTexture.new()
		cut.atlas = sheet
		cut.region = CURSOR_CELLS[0]
		_cursor_mark.texture = cut
		_cursor_mark.size = CURSOR_CELLS[0].size
	var team := shown_mode == &"team"
	_frame.add_keys(
		self,
		[
			key_info_text,
			key_move_text,
			key_move_item_text,
			key_confirm_text if team else key_cancel_text if can_leave else null
		]
	)
	_frame.add_asking(self)
	# The engine's own nodes: none here.
	cursor = ^"None"
	prompt = ^"None"
	keys = ^"None"
