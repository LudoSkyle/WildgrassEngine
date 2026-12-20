## Studio's slot machine: the engine's slot machine drawn as the reference
## draws its casino's, on 320 × 240. `casino/base` over the screen, the
## key buttons' bar at the bottom with the quit button alone, clickable
## while a bet may be paid; the coins on seven digits at (114, 188) and the
## bet or the win on three at (174, 188), each digit its picture
## `casino/n0` to `n9`; the three reels from (104, 64), 40 apart, each its
## three symbols seen, `casino/v1` to `v7`, a little see-through. What it
## shows and does stays the engine's. Point `wildgrass/screens/slot_machine`
## to its scene.
class_name WgStudioSlotMachineScreen
extends WgSlotMachineScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## The pictures the machine draws, read as the game starts.
const PICTURES: Array[String] = [
	"casino/base",
	"casino/n0",
	"casino/n1",
	"casino/n2",
	"casino/n3",
	"casino/n4",
	"casino/n5",
	"casino/n6",
	"casino/n7",
	"casino/n8",
	"casino/n9",
	"casino/v1",
	"casino/v2",
	"casino/v3",
	"casino/v4",
	"casino/v5",
	"casino/v6",
	"casino/v7",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
]
## The first reel's corner, and the next ones' step right.
const REELS_AT := Vector2(104, 64)
const REEL_STEP := 40
## A symbol's width; the reels' opacity, as the reference's 224 of 255.
const REEL_WIDTH := 28
const REEL_OPACITY := 224.0 / 255.0
## The coins' and the bet's corners, and their digits.
const COINS_AT := Vector2(114, 188)
const COINS_DIGITS := 7
const BET_AT := Vector2(174, 188)
const BET_DIGITS := 3
## A key button pressed: its picture's row in `pokedex/buttons`.
const PRESSED_ROW := 20.0

var look: WgStudioLookConfig

var _studio: _Frame
var _built := false


## Builds Studio's look as the game starts (foundation: Screens): its font
## and its pictures as the frame finds them; an opening then reads none.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "20")
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_studio = _Frame.new(look, services.texts)
	super._on_open(args)


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


func _show_reels() -> void:
	_build()
	for reel in REELS:
		var band := part("reels/%d/band" % reel) as Control
		band.position.y = -turns[reel]
		# Seven symbols, then the first three again: a reel seen at its end
		# goes round to its start, as the reference's.
		for at in SYMBOLS + ROWS:
			var shown := band.get_child(at) as TextureRect
			shown.texture = _studio.picture("casino/v%d" % (reels[reel][at % SYMBOLS] + 1))


func _show_numbers() -> void:
	_build()
	_digits("coins", coins_shown)
	_digits("bet", number_shown)


## The quit button: the key buttons' fourth, alone.
func _build_quit() -> void:
	_build()


## No Godot theme: the pictures are nodes.
func _draw() -> void:
	pass


func _build() -> void:
	if _built:
		return
	_built = true
	_studio.sprite(self, "casino/base", Vector2.ZERO).name = "background"
	# Its own click on quit, as the reference tests that one alone.
	_studio.add_keys(self, [null, null, null, quit_text], _Frame.KEY_CELLS, false)
	var quit := part("Keys/Key3") as Control
	quit.mouse_filter = Control.MOUSE_FILTER_STOP
	quit.gui_input.connect(_on_quit_input)
	_number("coins", COINS_AT, COINS_DIGITS)
	_number("bet", BET_AT, BET_DIGITS)
	var all := _holder(self, "reels", Vector2.ZERO)
	for reel in REELS:
		var seen := _holder(all, str(reel), REELS_AT + Vector2(REEL_STEP * reel, 0))
		seen.size = Vector2(REEL_WIDTH, CELL * ROWS)
		seen.clip_contents = true
		seen.modulate.a = REEL_OPACITY
		var band := _holder(seen, "band", Vector2.ZERO)
		for at in SYMBOLS + ROWS:
			_studio.sprite(band, "", Vector2(0, CELL * at)).name = str(at)


func _holder(parent: Node, holder_name: String, at: Vector2) -> Control:
	var made := Control.new()
	made.name = holder_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.position = at
	parent.add_child(made)
	return made


## Number `number_name`'s digits, its units the rightmost, each as wide as
## `casino/n0`.
func _number(number_name: String, at: Vector2, digits: int) -> void:
	var holder := _holder(self, number_name, at)
	var zero := _studio.picture("casino/n0")
	var width := zero.get_width() if zero != null else 0
	for digit in digits:
		_studio.sprite(holder, "", Vector2((digits - digit - 1) * width, 0)).name = str(digit)


## Shows `value` on number `number_name`, every digit drawn, zeros too.
func _digits(number_name: String, value: int) -> void:
	var holder := part(number_name)
	var left := value
	for digit in holder.get_child_count():
		var shown := holder.get_node(str(digit)) as TextureRect
		shown.texture = _studio.picture("casino/n%d" % (left % 10))
		@warning_ignore("integer_division")
		left = left / 10


## A click on the quit button, as the reference's: while a bet may be paid,
## pressed it shows pressed; released on it, the machine is left.
func _on_quit_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or stage != Stage.BETTING:
		return
	var key := part("Keys/Key3") as TextureRect
	var cut := key.texture as AtlasTexture
	if cut != null:
		cut.region.position.y = PRESSED_ROW if click.pressed else 0.0
	if click.pressed or not Rect2(Vector2.ZERO, key.size).has_point(click.position):
		return
	click_quit()
