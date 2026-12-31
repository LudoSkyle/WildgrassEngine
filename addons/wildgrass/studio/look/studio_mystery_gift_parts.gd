## What Studio's mystery gift screens share: their pictures, their drifting
## background, the frame with the title over it, and their key buttons.
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

const BACKGROUND := "mystery_gift/background"
## The frame and the title, in the game's language.
const OVERLAY := "mystery_gift/overlay_"
const LINE := "mystery_gift/win_main"
const LINE_CURSOR := "mystery_gift/cursor_main"
const CODE := "mystery_gift/win_code"
const RESULT := "mystery_gift/win_result"
const RESULT_BAR := "mystery_gift/scroll_result"
const LIST_BAR := "mystery_gift/scroll_list"
const THUMB := "mystery_gift/button_scroll"
const ARROW := "mystery_gift/arrow"
const CONTENT := "mystery_gift/win_content"
const BORDER := "mystery_gift/win_border"
const GIFT := "mystery_gift/anim_gift"
const GROUND := "mystery_gift/anim_ground"
const PICTURES: Array[String] = [
	BACKGROUND,
	OVERLAY,
	LINE,
	LINE_CURSOR,
	CODE,
	RESULT,
	RESULT_BAR,
	LIST_BAR,
	THUMB,
	ARROW,
	CONTENT,
	BORDER,
	GIFT,
	GROUND,
	"mystery_gift/win_gift",
]
const SELECT_KEY := "wg.gift.key_select"
const QUIT_KEY := "wg.gift.key_quit"
const CANCEL_KEY := "wg.gift.key_cancel"
## Seconds the arrow takes to go two pixels aside, then back.
const ARROW_SECONDS := 0.25
const ARROW_SWING := 2.0
## A scroll bar's thumb, from its bar's corner.
const THUMB_AT := Vector2(-1, 4)


## Reads the font, the pictures and the colours' palette, at the game's start.
static func prepare(services: WgServices) -> void:
	var look := _Look.config_of(services.config)
	_Look.text_theme(look)
	_Look.font(look, "0")
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture_name in PICTURES:
		_Frame.find_picture(look, picture_name, language)
	_Look.image(look, look.skins_folder, "_colors")


## The background drifting under `screen`.
static func add_background(frame: _Frame, screen: Control) -> void:
	frame.add_background(screen)
	var behind := screen.get_node(^"Background") as TextureRect
	behind.texture = frame.picture(BACKGROUND)
	if behind.texture != null:
		behind.size = behind.texture.get_size()


static func add_overlay(frame: _Frame, screen: Control) -> TextureRect:
	var made := frame.sprite(screen, OVERLAY, Vector2.ZERO)
	made.name = "Overlay"
	return made


## A text in `box` of `parent`, in Studio's colour `color`.
static func words(
	frame: _Frame, parent: Node, box: Rect2i, color: int, align := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	return frame.label(parent, box.position, box.size.x, align, color, "0", false, box.size.y)


## A scroll bar at `at`, its thumb `Thumb`.
static func add_bar(frame: _Frame, parent: Node, picture_name: String, at: Vector2) -> TextureRect:
	var bar := frame.sprite(parent, picture_name, at)
	bar.name = "Bar"
	frame.sprite(bar, THUMB, THUMB_AT).name = "Thumb"
	return bar


## The thumb of `bar` for the line `at` of `count`, down `length` in all.
static func set_bar(bar: Control, at: float, count: int, length: int) -> void:
	(bar.get_node(^"Thumb") as Control).position.y = (
		THUMB_AT.y + floorf(length * at / maxi(count - 1, 1))
	)


## How far aside the arrow is, `seconds` in: 0 to 1, then back.
static func swing(seconds: float) -> float:
	return roundf(pingpong(seconds / ARROW_SECONDS, 1.0) * ARROW_SWING)
