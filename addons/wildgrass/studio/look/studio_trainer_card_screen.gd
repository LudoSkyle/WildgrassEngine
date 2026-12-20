## Studio's trainer card (feature 35): the engine's card drawn as the
## reference draws it, on 320 × 240, every number read from the reference's
## code. The background drifts; the card's dark panels over it; the
## player's picture in its frame, the badges won in their panels, the
## texts in colour 9; the quit key alone at the bottom, which a click
## takes too. Its pictures come from the look's `interface_folder`
## (`WgStudioLookConfig`).
class_name WgStudioTrainerCardScreen
extends WgTrainerCardScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The player's picture: centred in a surface this large at this corner,
## its origin `(size − surface) / 2`, rounded down.
const PLAYER_AT := Vector2i(222, 49)
const PLAYER_SURFACE := Vector2i(80, 73)
## The first badge's corner, the step to the next column and row, a
## badge's cell in `tcard/badges` (2 columns, 4 rows), and how many show.
const BADGE_AT := Vector2i(14, 30)
const BADGE_STEP := Vector2i(48, 49)
const BADGE_SIZE := Vector2i(32, 32)
const BADGES_SHOWN := 8
## Each text's box: x, y, width (0: as long as it is), all 16 high.
const STARTED_AT := Vector3i(4, 4, 0)
const MONEY_AT := Vector3i(225, 4, 88)
const NAME_AT := Vector3i(217, 26, 96)
const ID_AT := Vector3i(217, 128, 96)
const BADGES_AT := Vector3i(122, 156, 190)
const TIME_AT := Vector3i(122, 190, 190)
## Studio's colour of the card's texts.
const TEXT_COLOR := 9

## The pictures the screen draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"tcard/background",
	"tcard/badges",
]

@export_group("Studio texts")
## The words before the start date, the id, the badges and the play time;
## the play time's separator; the quit key's word.
@export var started_word_text := "wg.card.started_word"
@export var id_word_text := "wg.card.id_word"
@export var badges_word_text := "wg.slots.badges"
@export var time_word_text := "wg.slots.time"
@export var time_separator_text := "wg.card.time_separator"
@export var key_quit_text := "wg.card.key_quit"

var look: WgStudioLookConfig

var _frame: _Frame
var _labels: Dictionary[StringName, Label] = {}
var _player: TextureRect
var _badges: Array[TextureRect] = []


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures and the colours' palette; the first opening then
## reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in ["0", "20"]:
		_Look.font(look_config, id)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture_name: String in PICTURES:
		_Frame.find_picture(look_config, picture_name, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_build()
	super._on_open(args)


func _process(delta: float) -> void:
	_frame.advance(delta)


## Cancel closes without a sound, as the reference's.
func _on_input(event: InputEvent) -> bool:
	if services.dialogue.is_action(event, "cancel"):
		take_quietly()
	return super._on_input(event)


## The text of `which` (`started`, `money`, `name`, `id`, `badges`, `time`).
func text_node(which: StringName) -> Label:
	return _labels.get(which)


## The player's picture.
func player_node() -> TextureRect:
	return _player


## Badge `index`'s sprite (0 to 7).
func badge_node(index: int) -> TextureRect:
	return _badges[index] if index < _badges.size() else null


func _show() -> void:
	var shown := card()
	var started: Dictionary = shown["started"]
	_put(
		&"started",
		(
			(
				"%s %02d/%02d/%04d"
				% [_word(started_word_text), started["day"], started["month"], started["year"]]
			)
			if not started.is_empty()
			else ""
		)
	)
	_put(&"money", "%d$" % int(shown["money"]))
	_put(&"name", str(shown["name"]))
	_put(&"id", "%s %05d" % [_word(id_word_text), int(shown["id"])])
	_put(&"badges", "%s %d" % [_word(badges_word_text), int(shown["badges"])])
	var seconds := int(shown["seconds"])
	_put(
		&"time",
		(
			"%s %02d %s %02d"
			% [
				_word(time_word_text),
				seconds / 3600,
				_word(time_separator_text),
				(seconds / 60) % 60
			]
		)
	)
	_show_player(shown["picture"])
	var won: Dictionary = shown["won"]
	var ids: Array = won.keys()
	for index in _badges.size():
		_badges[index].visible = index < ids.size() and bool(won[ids[index]])


func _word(key: String) -> String:
	return services.texts.label(key)


func _put(which: StringName, text: String) -> void:
	var written := _labels[which]
	written.text = text
	if which == &"money":
		written.position.x = MONEY_AT.x + MONEY_AT.z - _Text.width_of(look, text)
	_Look.follow_shadow(written)


## The player's picture centred in its surface, as the reference sets its
## origin: `(size − surface) / 2`, rounded down.
func _show_player(given: Variant) -> void:
	var drawn := given as Texture2D
	_player.texture = drawn
	_player.visible = drawn != null
	if drawn == null:
		return
	var size := Vector2i(drawn.get_size())
	_player.size = Vector2(size)
	var origin := Vector2i(
		floori((size.x - PLAYER_SURFACE.x) / 2.0), floori((size.y - PLAYER_SURFACE.y) / 2.0)
	)
	_player.position = Vector2(PLAYER_AT - origin)


func _build() -> void:
	_frame.add_background(self)
	_frame.sprite(self, "tcard/background", Vector2.ZERO).name = "Panels"
	_player = _frame.sprite(self, "", Vector2(PLAYER_AT))
	_player.name = "Player"
	var sheet := _frame.picture("tcard/badges")
	for index in BADGES_SHOWN:
		var at := Vector2i(index % 2, index / 2)
		var badge := _frame.sprite(self, "", Vector2(BADGE_AT + at * BADGE_STEP))
		badge.name = "Badge%d" % index
		if sheet != null:
			var cut := AtlasTexture.new()
			cut.atlas = sheet
			cut.region = Rect2(Vector2(at * BADGE_SIZE), Vector2(BADGE_SIZE))
			badge.texture = cut
			badge.size = Vector2(BADGE_SIZE)
		_badges.append(badge)
	var boxes := {
		&"started": [STARTED_AT, HORIZONTAL_ALIGNMENT_LEFT],
		&"money": [MONEY_AT, HORIZONTAL_ALIGNMENT_LEFT],
		&"name": [NAME_AT, HORIZONTAL_ALIGNMENT_CENTER],
		&"id": [ID_AT, HORIZONTAL_ALIGNMENT_LEFT],
		&"badges": [BADGES_AT, HORIZONTAL_ALIGNMENT_LEFT],
		&"time": [TIME_AT, HORIZONTAL_ALIGNMENT_LEFT],
	}
	for which: StringName in boxes:
		var box: Vector3i = boxes[which][0]
		var made := _frame.label(
			self, Vector2(box.x, box.y), box.z, boxes[which][1], TEXT_COLOR, "0", false, 16
		)
		made.name = String(which).capitalize()
		_labels[which] = made
	# Its own click on quit, as the reference tests that one alone.
	_frame.add_keys(self, [null, null, null, key_quit_text], _Frame.KEY_CELLS, false)
	var quit := get_node(^"Keys/Key3") as Control
	quit.mouse_filter = Control.MOUSE_FILTER_STOP
	quit.gui_input.connect(_on_quit_input)


## A click released on the quit key closes the card, as the reference's.
func _on_quit_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var quit := get_node(^"Keys/Key3") as Control
	if (
		click != null
		and not click.pressed
		and click.button_index == MOUSE_BUTTON_LEFT
		and Rect2(Vector2.ZERO, quit.size).has_point(click.position)
	):
		close()
