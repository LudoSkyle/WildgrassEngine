## Studio's PC (feature 37): the engine's box screen drawn as the reference
## draws it, on 320 × 240, every number read from the reference's code.
## Left, the box: its wallpaper `pc/f_<n>`, its name on `pc/t_<n>`, the
## arrows either side nudged as the box changes, the 30 places on
## `pc/slots`. Right, the party's places on `pc/party_pkmn` (items, battle),
## under "Party" or the battle box's name between L and R. On top, the
## view's band (`pc/win_modes`) and the view and way of choosing
## (`pc/modes`); the details panel (`WgStudioBoxDetails`) sliding up and
## down; the hand, coloured by the view (green while grouping), bobbing
## and gliding from place to place, hidden on the box's name. The key
## buttons at the bottom say what the keys do; a question on the bottom
## line, its choices by the bottom right, those that can't be taken
## greyed. Keys wait while the hand glides, an arrow is nudged or the panel
## slides, as the reference's. Its pictures come from the look's
## `interface_folder` (`WgStudioLookConfig`).
class_name WgStudioBoxesScreen
extends WgBoxesScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The first box place's corner and the party's places', as the reference.
const BOX_AT := Vector2(8, 54)
const PLACE_STEP := Vector2(32, 32)
const PARTY_AT: Array[Vector2] = [
	Vector2(224, 64),
	Vector2(272, 80),
	Vector2(224, 112),
	Vector2(272, 128),
	Vector2(224, 160),
	Vector2(272, 176),
]
## The hand: over the first box place, over each party place, on the name.
const HAND_BOX := Vector2(17, 42)
const HAND_PARTY: Array[Vector2] = [
	Vector2(233, 50),
	Vector2(281, 66),
	Vector2(233, 98),
	Vector2(281, 115),
	Vector2(233, 146),
	Vector2(281, 162),
]
const HAND_NAME := Vector2(67, 14)
## Its pictures by view, and while grouping.
const HANDS: Array[String] = ["pc/arrow_blue", "pc/arrow_yellow", "pc/arrow_red"]
const HAND_GROUPED := "pc/arrow_green"
## It bobs through these heights, a step each `BOB_SECONDS`, and glides to a
## new place in `GLIDE_SECONDS`.
const BOB: Array[int] = [0, -1, -2, -3, -4, -5, -5, -4, -3, -2, -1, 0]
const BOB_SECONDS := 0.1
const GLIDE_SECONDS := 0.05
## The box's arrows, nudged this far out and back, each way in this time.
const NUDGE := 2.0
const NUDGE_SECONDS := 0.05
## The band's rows (`pc/win_modes`, 3), the view's and the way's rows in
## `pc/modes` (7).
const VIEW_ROWS: Array[int] = [3, 4, 6]
const MODE_ROWS: Array[int] = [0, 1, 2]
## The keys' cells in `pokedex/key_short`: Studio's A, X, Y, B; L, R; the
## arrows.
const KEY_A := 2
const KEY_X := 21
const KEY_Y := 1
const KEY_B := 23
const KEY_L := 5
const KEY_R := 6
## The party's slots by view.
const SLOTS: Array[String] = ["pc/party_pkmn", "pc/party_items", "pc/party_battle"]
## The parts of the look built after the first opening, a frame each.
const FINISHING := 3
## The choices' windows: their right edge, and the bottom they stand on.
const CHOICES_RIGHT := 318.0
const CHOICES_BOTTOM := 216.0

## The pictures the PC draws, read as the game starts; and the wallpapers.
const PICTURES: Array[String] = [
	"team/fond",
	"team/win_txt",
	"team/select_button",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"pc/frame",
	"pc/frame_split",
	"pc/win_modes",
	"pc/modes",
	"pc/slots",
	"pc/select",
	"pc/name_frame",
	"pc/arrow_frame_l",
	"pc/arrow_frame_r",
	"pc/arrow_blue",
	"pc/arrow_yellow",
	"pc/arrow_red",
	"pc/arrow_green",
	"pc/resume",
	"pc/party_pkmn",
	"pc/party_items",
	"pc/party_battle",
	"pc/txt_party_",
	"pc/lv_",
	"battlebar_gender",
	"shiny",
	"icon_pokerus_affected",
	"icon_pokerus_cured",
]

@export_group("Texts")
## The key buttons' words, as the reference's.
@export var key_select_text := "wg.pc.key_select"
@export var key_quit_text := "wg.pc.key_quit"
@export var key_details_text := "wg.pc.key_details"
@export var key_swap_text := "wg.pc.key_swap"
@export var key_previous_text := "wg.pc.key_previous"
@export var key_next_text := "wg.pc.key_next"
@export var key_clear_text := "wg.pc.key_clear"
@export var key_options_text := "wg.pc.key_options"
@export var key_cancel_text := "wg.pc.key_cancel"
@export var key_move_text := "wg.pc.key_move"

var look: WgStudioLookConfig
## The choice under the cursor while asking; -1 otherwise.
var choice: int:
	get:
		return _frame.choice if _frame != null else -1
## Where the hand is going.
var hand_target := Vector2.ZERO

var _frame: _Frame
var _built := false
## The parts of the look built after the first opening (`_finish_look()`).
var _finished := 0
var _opened_frame := 0
var _clock := 0.0
var _hand: TextureRect
var _glide := 1.0
var _glide_from := Vector2.ZERO
var _arrows: Array[TextureRect] = []
var _arrow_rest: Array[Vector2] = []
var _nudge := -1.0
var _nudged := 0
var _wallpaper: TextureRect
var _name_back: TextureRect
var _name: Label
var _band: TextureRect
var _view_mark: TextureRect
var _mode_mark: TextureRect
var _party_title: TextureRect
var _battle_title: Label
var _battle_keys: Array[TextureRect] = []
var _slots: TextureRect
var _panel: WgStudioBoxDetails
## The key bar's words and cells shown, kept so a move writes them once.
var _keys_shown: Array = []
var _choosing := false


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts and pictures, the wallpapers too, so that no opening nor box shown
## reads one.
static func _prepare(services: WgServices) -> void:
	WgBoxesScreen._prepare(services)
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	var pictures := PICTURES.duplicate()
	var count := services.boxes.config().wallpapers if services.boxes != null else 16
	for number in range(1, count + 1):
		pictures.append_array(["pc/f_%d" % number, "pc/t_%d" % number])
	for picture: String in pictures:
		_Frame.find_picture(look_config, picture, language)
	WgStudioSummaryScreen.types_sheet(look_config, language)
	_Look.picture(look_config, look_config.skins_folder, "cursor")
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE
	place_scene = preload("res://addons/wildgrass/studio/look/studio_box_place.tscn")
	place_step = PLACE_STEP
	party_positions = PARTY_AT


func _on_open(args: Dictionary) -> void:
	if not _built:
		look = _Look.config_of(services.config)
		theme = _Look.text_theme(look)
		_frame = _Frame.new(look, services.texts)
		_frame.refused.connect(_buzz)
		_build_look()
		_built = true
		_opened_frame = Engine.get_process_frames()
	super._on_open(args)
	if is_closed():
		return
	_panel.snap()
	_glide = 1.0
	_place_hand()
	_hand.position = hand_target


func _process(delta: float) -> void:
	if _finished < FINISHING and Engine.get_process_frames() > _opened_frame:
		_finish_look(false)
	_clock += delta
	_frame.advance(delta)
	if _glide < 1.0:
		_glide = minf(_glide + delta / GLIDE_SECONDS, 1.0)
	var bob := BOB[int(_clock / BOB_SECONDS) % BOB.size()]
	_hand.position = _glide_from.lerp(hand_target, _glide).floor() + Vector2(0, bob)
	if _nudge >= 0.0:
		_nudge += delta
		var out := 1.0 - absf(_nudge / NUDGE_SECONDS - 1.0)
		if _nudge >= 2.0 * NUDGE_SECONDS:
			_nudge = -1.0
			out = 0.0
		_arrows[_nudged].position = (
			_arrow_rest[_nudged] + Vector2(NUDGE * out * (_nudged * 2 - 1), 0)
		)


## While choosing, up and down held go again every 0.15 s, as the
## reference's choices (`studio_frame.gd`); else as the engine's screen.
func _repeats(key: String) -> bool:
	return _frame.repeats(key) or super._repeats(key)


func _repeat_pace(key: String) -> Vector2:
	var paced := _frame.repeat_pace(key)
	return paced if paced != Vector2.ZERO else super._repeat_pace(key)


## A key while choosing goes to the choices; while the hand glides, an
## arrow is nudged or the panel slides, none is taken.
func _on_input(event: InputEvent) -> bool:
	if _frame.handle(event, dialogue, self):
		return true
	if is_moving():
		take_quietly()
		return true
	return super._on_input(event)


## `rect` as large as its picture: the pointer finds it by its size.
static func _fit(rect: TextureRect) -> void:
	rect.size = rect.texture.get_size() if rect.texture != null else Vector2.ZERO


## True while the hand glides, an arrow is nudged or the panel slides.
func is_moving() -> bool:
	return _glide < 1.0 or _nudge >= 0.0 or (_panel != null and _panel.is_sliding())


## The name's frame, the marks, the box's arrows and the battle box's keys
## take the pointer (feature 45).
func _pointer_parts() -> Dictionary:
	return {
		"name": get_node(^"NameFrame"),
		"view": _view_mark,
		"mode": _mode_mark,
		"box_before": _arrows[0],
		"box_after": _arrows[1],
		"battle_before": _battle_keys[0],
		"battle_after": _battle_keys[1],
	}


## Nor while the hand glides, an arrow is nudged or the panel slides.
func _pointer_waits() -> bool:
	return super._pointer_waits() or is_moving()


func _build() -> void:
	super._build()
	var fetch := services.boxes.fetch if services.boxes != null else Callable()
	for place: WgBoxPlace in _box_places + _party_places:
		(place as WgStudioBoxPlace).setup(_frame, items, fetch)


func _fill() -> void:
	super._fill()
	_name.text = boxes.name(box)
	_Frame.follow_shadow_of(_name)
	_battle_title.text = boxes.battle_name(battle)
	_Frame.follow_shadow_of(_battle_title)
	var battle_shown := view == View.BATTLE
	_battle_title.visible = battle_shown
	for key: CanvasItem in _battle_keys:
		key.visible = battle_shown
	_party_title.visible = not battle_shown
	_slots.texture = _frame.picture(SLOTS[view])


func _show_wallpaper(number: int) -> void:
	_wallpaper.texture = _frame.picture("pc/f_%d" % number)
	_name_back.texture = _frame.picture("pc/t_%d" % number)


## Shows box `shown`; from the box's name, its arrow nudged out and back.
func _show_box(shown: int) -> void:
	if zone == Zone.NAME and shown != box:
		_nudged = 1 if shown > box else 0
		_nudge = 0.0
	super._show_box(shown)


func _show_cursor() -> void:
	super._show_cursor()
	if _hand == null:
		return
	var was := hand_target
	_place_hand()
	if hand_target != was:
		_glide_from = _hand.position - Vector2(0, BOB[int(_clock / BOB_SECONDS) % BOB.size()])
		_glide = 0.0
	_show_keys()


func _show_modes() -> void:
	super._show_modes()
	if _band == null:
		return
	_band.texture = _Frame.cell(_frame.picture("pc/win_modes"), view, 1, 3)
	_view_mark.texture = _Frame.cell(_frame.picture("pc/modes"), VIEW_ROWS[view], 1, 7)
	_mode_mark.texture = _Frame.cell(_frame.picture("pc/modes"), MODE_ROWS[mode], 1, 7)
	_fit(_view_mark)
	_fit(_mode_mark)
	_place_hand()


## The key buttons as the reference's: on the box's name, its options and
## the boxes either side; in the battle view, the battle boxes either side;
## quick, swap once one is lifted; grouped, move the marked. Cancel says
## clear while something is lifted or marked, else quit; while choosing,
## cancel alone.
func _show_keys() -> void:
	if _finished == 0:
		return
	var words: Array = [key_select_text, null, key_details_text, key_quit_text]
	var cells: Array[int] = [KEY_A, KEY_X, KEY_Y, KEY_B]
	if _choosing:
		words = [null, null, null, key_cancel_text]
	elif zone == Zone.NAME:
		words = [key_options_text, key_previous_text, key_next_text, key_quit_text]
		cells = [KEY_A, _Frame.KEY_LEFT, _Frame.KEY_RIGHT, KEY_B]
	elif mode == Mode.ONE and view == View.BATTLE:
		words = [key_select_text, key_previous_text, key_next_text, key_quit_text]
		cells = [KEY_A, KEY_L, KEY_R, KEY_B]
	elif mode == Mode.QUICK and not _selection.is_empty():
		words[0] = key_swap_text
	elif mode == Mode.GROUPED:
		words[1] = key_move_text
	if not _selection.is_empty() and not _choosing:
		words[3] = key_clear_text
	if [words, cells] == _keys_shown:
		return
	_keys_shown = [words, cells]
	_frame.set_keys(words, cells)


## As the reference asks: the question on the bottom line, the choices by
## the bottom right, cancel alone on the key bar.
func _choose(text: String, choices: Array, values: Dictionary, cancel: int) -> int:
	_finish_look()
	_choosing = true
	_show_keys()
	var picked := await _frame.ask(text, choices, values, cancel, _choices_place)
	_choosing = false
	_show_keys()
	return picked


## No or yes, as the reference asks: cancel says no.
func _agree(text: String, values: Dictionary) -> bool:
	return await _choose(text, ["wg.no", "wg.yes"], values, 0) == 1


## The question on the bottom line; none when a Pokémon is lifted the quick
## way, as the reference.
func _ask(text: String, values := {}) -> void:
	if mode == Mode.QUICK and view != View.ITEM:
		return
	_finish_look()
	_frame.show_line(texts.label(text, values))


func _reset() -> void:
	super._reset()
	if _frame != null:
		_frame.show_line("")


func _choices_place(size: Vector2) -> Vector2:
	return Vector2(CHOICES_RIGHT - size.x, CHOICES_BOTTOM - size.y)


## Where the hand goes and how it looks: over the place, hidden on the
## box's name.
func _place_hand() -> void:
	if _hand == null:
		return
	match zone:
		Zone.BOX:
			hand_target = HAND_BOX + Vector2(index % columns, index / columns) * PLACE_STEP
		Zone.NAME:
			hand_target = HAND_NAME
		_:
			hand_target = HAND_PARTY[index] if index < HAND_PARTY.size() else HAND_PARTY[0]
	_hand.visible = zone != Zone.NAME
	_hand.texture = _frame.picture(HAND_GROUPED if mode == Mode.GROUPED else HANDS[view])
	if _hand.texture != null:
		_hand.size = _hand.texture.get_size()


## What the first opening leaves for the frames after, a part a frame
## (`all`: every part now, as one is needed): the key bar, the panel's
## texts with the bottom line and the choices, then the places' item icons;
## about 4, 7 and 2 ms.
func _finish_look(all := true) -> void:
	while _finished < FINISHING:
		if _finished == 0:
			_frame.add_keys(self, [null, null, null, null], [KEY_A, KEY_X, KEY_Y, KEY_B])
		elif _finished == 1:
			_panel.build_texts()
			_frame.add_asking(self)
		else:
			for place: WgBoxPlace in _box_places + _party_places:
				(place as WgStudioBoxPlace).make_item_icon()
		_finished += 1
		if _finished == 1:
			_show_keys()
		if not all:
			return


func _build_look() -> void:
	_frame.add_background(self)
	_wallpaper = _frame.sprite(self, "", Vector2.ZERO)
	_wallpaper.name = "Wallpaper"
	_frame.sprite(self, "pc/name_frame", Vector2(15, 22)).name = "NameFrame"
	_name_back = _frame.sprite(self, "", Vector2(20, 27))
	_name_back.name = "NameBack"
	_name = _frame.label(self, Vector2(20, 27), 108, HORIZONTAL_ALIGNMENT_CENTER, 9, "0", false, 17)
	_name.name = "BoxName"
	for at: Array in [["pc/arrow_frame_l", Vector2(6, 29)], ["pc/arrow_frame_r", Vector2(134, 29)]]:
		var arrow := _frame.sprite(self, at[0], at[1])
		arrow.name = "Arrow%d" % _arrows.size()
		_arrows.append(arrow)
		_arrow_rest.append(at[1])
	_frame.sprite(self, "pc/slots", Vector2(10, 56)).name = "Slots"
	_party_title = _frame.sprite(self, "pc/txt_party_", Vector2(234, 37))
	_party_title.name = "PartyTitle"
	_battle_title = _frame.label(
		self, Vector2(226, 37), 75, HORIZONTAL_ALIGNMENT_CENTER, 10, "0", false, 16
	)
	_battle_title.name = "BattleTitle"
	var key_sheet := _frame.picture("pokedex/key_short")
	for at: Array in [[KEY_L, Vector2(214, 38)], [KEY_R, Vector2(301, 38)]]:
		var key := _frame.sprite(self, "", at[1])
		key.texture = _Frame.cell(key_sheet, at[0], 10, 5)
		key.name = "BattleKey%d" % _battle_keys.size()
		_battle_keys.append(key)
	_slots = _frame.sprite(self, "", Vector2(221, 61))
	_slots.name = "PartySlots"
	for holder_name: String in ["Places", "Party"]:
		var holder := Control.new()
		holder.name = holder_name
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.position = BOX_AT if holder_name == "Places" else Vector2.ZERO
		add_child(holder)
	box_places = ^"Places"
	party_places = ^"Party"
	_panel = WgStudioBoxDetails.new()
	add_child(_panel)
	_panel.setup(_frame)
	details = ^"Details"
	_band = _frame.sprite(self, "", Vector2.ZERO)
	_band.name = "Band"
	_view_mark = _frame.sprite(self, "", Vector2(84, 5))
	_view_mark.name = "View"
	_mode_mark = _frame.sprite(self, "", Vector2(25, 5))
	_mode_mark.name = "Mode"
	_hand = _frame.sprite(self, "", Vector2.ZERO)
	_hand.name = "Hand"
	_frame.sprite(self, "pc/frame", Vector2.ZERO).name = "Frame"
	_frame.sprite(self, "pc/frame_split", Vector2(207, 25)).name = "FrameSplit"
	# The engine's own nodes: none here.
	box_name = ^"None"
	wallpaper = ^"None"
	battle_name = ^"None"
	cursor = ^"None"
	prompt = ^"None"
	keys = ^"None"
	view_label = ^"None"
	mode_label = ^"None"
