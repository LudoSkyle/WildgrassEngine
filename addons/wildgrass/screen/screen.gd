# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## What a scene does to the screen (feature 21, step 2), as the reference
## does, in RPG Maker's ticks (60 a second): the tone of the map, a flash, a
## shake, the view scrolled away from the player, pictures over the map, the
## screen held still then shown again through a transition; an animated
## picture plays on the reference's clock (step 4). The state only:
## its view (`screen_view.gd`) draws it. Kept by the save.
class_name WgScreenService
extends RefCounted

enum Origin { TOP_LEFT, CENTER }
enum Blend { NORMAL, ADD, SUBTRACT }

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

## One of RPG Maker's frames.
const TICK := 1.0 / 60.0
## The pictures' numbers: 1 to this.
const PICTURES := 50
## A transition with no picture lasts this many ticks, one through a
## picture this many, as the reference's.
const DISSOLVE_TICKS := 20
const PICTURE_TRANSITION_TICKS := 60
## The reference holds a frozen screen this many ticks at most, then shows
## it again by itself through a dissolve of `LATE_TRANSITION_TICKS`.
const FREEZE_TICKS := 10
const LATE_TRANSITION_TICKS := 8
## A tick on the animated pictures' clock, in thousandths of a second: the
## reference's figure, a hair under 1000 / 60.
const ANIMATION_TICK_MS := 16.666666666666666

@warning_ignore("shadowed_global_identifier") var log: _Log
## Red, green, blue added (-255 to 255), gray (0 to 255): the map's tone.
var tone := Vector4.ZERO
## How much of the day's tint shows (feature 16): 0 while a tone is set,
## back to 1 as it goes neutral.
var day_share := 1.0
## The day's tone, under the scene's (feature 16), as much as shows: set by
## the engine each frame, not saved.
var day_tone := Vector4.ZERO
## The flash shown; its alpha goes down to 0.
var flash_color := Color(0, 0, 0, 0)
## The shake's sideways offset, in game pixels.
var shake := 0.0
## How far the view is scrolled from the player, in game pixels.
var scroll_offset := Vector2.ZERO
## Set by the view: the scroll offset it can show (within the map), given one.
var clamp_scroll := Callable()
## The screen held still (`freeze()`), until a transition ends.
var frozen := false
## The transition under way: its picture (null: a dissolve), and how far it
## is, 0 to 1.
var transition_texture: Texture2D
var transition_progress := 0.0

## Takes the picture of the map as it shows, in game pixels, the screens
## over it left out, drawn off screen (set by its view, a coroutine): an
## Image, or null where none can be read (headless).
var take_picture := Callable()
## True while the map stands still (a battle played, given by the engine):
## its tone, flash, shake, scroll and pictures wait.
var paused: Callable = func() -> bool: return false

var _config: _ConfigRegistry
var _time := 0.0
var _tone_target := Vector4.ZERO
var _day_target := 1.0
var _tone_ticks := 0
var _flash_ticks := 0
var _shake_power := 0
var _shake_speed := 0
var _shake_ticks := 0
var _shake_direction := 1
var _scroll_direction := Vector2i.ZERO
var _scroll_rest := 0.0
var _scroll_speed := 4
var _transition_ticks := 0
var _transition_total := 0
var _freeze_left := 0
var _pictures: Dictionary[int, Dictionary] = {}
## The numbers whose animation stays on its last frame.
var _held: Dictionary[int, bool] = {}


func _init(logger: _Log, config_registry: _ConfigRegistry) -> void:
	log = logger
	_config = config_registry


## The map as it shows now, in game pixels, without the screens over it
## (the message box, the menus), `scale` times as large, each pixel a
## square (below 1: 1); a coroutine. Null where nothing can be read
## (headless, no view): a game's photo of the map, Studio's
## `take_screenshot`.
func picture_of_map(scale := 1) -> Image:
	if not take_picture.is_valid():
		return null
	var image: Image = await take_picture.call()
	if image == null or image.is_empty():
		return null
	if scale > 1:
		image.resize(
			image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST
		)
	return image


## Tones the map toward `target` over `seconds`; zero: back to the day's
## tint, which a tone replaces while it lasts.
func tone_to(target: Vector4, seconds := 0.0) -> void:
	_tone_target = Vector4(
		clampf(target.x, -255, 255),
		clampf(target.y, -255, 255),
		clampf(target.z, -255, 255),
		clampf(target.w, 0, 255)
	)
	_day_target = 1.0 if _tone_target == Vector4.ZERO else 0.0
	_tone_ticks = _ticks(seconds)
	if _tone_ticks == 0:
		tone = _tone_target
		day_share = _day_target


## Flashes `color` over the map and pictures, fading over `seconds`.
func flash(color: Color, seconds := 0.0) -> void:
	flash_color = color
	_flash_ticks = _ticks(seconds)


## Shakes the map sideways: `power` and `speed` 1 to 9, for `seconds`.
func shake_screen(power: int, speed: int, seconds: float) -> void:
	_shake_power = power
	_shake_speed = speed
	_shake_ticks = _ticks(seconds)


## Scrolls the view `cells` cells toward `direction` at RPG Maker's `speed`
## (1 to 6: `2^speed / 128` cells a tick), held within the map.
func scroll(direction: Vector2i, cells: int, speed: int) -> void:
	_scroll_direction = direction
	_scroll_rest = maxf(cells, 0) * _cell()
	_scroll_speed = clampi(speed, 1, 6)


## Moves the view `pixels` at once, held within the map as a scroll is.
func scroll_by(pixels: Vector2) -> void:
	var wanted := scroll_offset + pixels
	scroll_offset = clamp_scroll.call(wanted) if clamp_scroll.is_valid() else wanted


func is_scrolling() -> bool:
	return _scroll_rest > 0.0


## Shows `picture`, a `Texture2D` or a `WgAnimatedPicture` played from its
## first frame, as picture `number` (1 to 50). Options: `origin` (`Origin`),
## `position` (game pixels from the screen's top-left), `zoom` (`Vector2`,
## percent), `opacity` (0 to 255), `blend` (`Blend`).
func show_picture(number: int, picture_shown: Resource, options := {}) -> void:
	if not _valid(number):
		return
	var animation := picture_shown as WgAnimatedPicture
	var shown := {
		"texture": picture_shown as Texture2D,
		"animation": animation if animation != null and animation.frame_count() > 0 else null,
		"frame": 0,
		"counter": 0.0,
		"origin": int(options.get("origin", Origin.TOP_LEFT)),
		"position": Vector2(options.get("position", Vector2.ZERO)),
		"zoom": Vector2(options.get("zoom", Vector2(100, 100))),
		"opacity": float(options.get("opacity", 255.0)),
		"blend": int(options.get("blend", Blend.NORMAL)),
		"tone": Vector4.ZERO,
		"angle": 0.0,
		"rotate_speed": 0.0,
	}
	shown.merge(
		{
			"to_position": shown["position"],
			"to_zoom": shown["zoom"],
			"to_opacity": shown["opacity"],
			"ticks": 0,
			"to_tone": Vector4.ZERO,
			"tone_ticks": 0
		}
	)
	_pictures[number] = shown
	if shown["texture"] == null and shown["animation"] == null:
		log.warn(&"screen", "picture %d shows nothing: no texture, no frame" % number)


## Moves picture `number` toward the options given (as `show_picture`'s;
## those not given stay) over `seconds`.
func move_picture(number: int, seconds: float, options := {}) -> void:
	var shown: Dictionary = _pictures.get(number, {})
	if shown.is_empty():
		return
	shown["origin"] = int(options.get("origin", shown["origin"]))
	shown["blend"] = int(options.get("blend", shown["blend"]))
	shown["to_position"] = Vector2(options.get("position", shown["to_position"]))
	shown["to_zoom"] = Vector2(options.get("zoom", shown["to_zoom"]))
	shown["to_opacity"] = float(options.get("opacity", shown["to_opacity"]))
	shown["ticks"] = _ticks(seconds)
	if shown["ticks"] == 0:
		_land(shown)


## Turns picture `number` by `speed / 2` degrees a tick (0: stops).
func rotate_picture(number: int, speed: float) -> void:
	if _pictures.has(number):
		_pictures[number]["rotate_speed"] = speed


## Tones picture `number` toward `target` over `seconds`.
func tone_picture(number: int, target: Vector4, seconds := 0.0) -> void:
	var shown: Dictionary = _pictures.get(number, {})
	if shown.is_empty():
		return
	shown["to_tone"] = target
	shown["tone_ticks"] = _ticks(seconds)
	if shown["tone_ticks"] == 0:
		shown["tone"] = target


func erase_picture(number: int) -> void:
	_pictures.erase(number)


## Picture `number` as it shows now (`texture` or `animation` and its
## `frame`, `origin`, `position`, `zoom`, `opacity`, `blend`, `tone`,
## `angle`); empty if none.
func picture(number: int) -> Dictionary:
	return _pictures.get(number, {})


## True on the last frame of picture `number`'s animation; true for a still
## picture or none, as the reference.
func picture_done(number: int) -> bool:
	if not _valid(number):
		return true
	var shown: Dictionary = _pictures.get(number, {})
	var animation: WgAnimatedPicture = shown.get("animation")
	return animation == null or int(shown["frame"]) + 1 >= animation.frame_count()


## False: picture `number`'s animation, once on its last frame, stays there;
## kept for that number, whatever it shows, until changed.
func set_picture_looping(number: int, looping: bool) -> void:
	if not _valid(number):
		return
	if looping:
		_held.erase(number)
	else:
		_held[number] = true


func is_picture_looping(number: int) -> bool:
	return not _held.has(number)


## Moves picture `number`'s animation one tick at once.
func step_picture(number: int) -> void:
	if _valid(number) and _pictures.has(number):
		_step(number, _pictures[number])


## The numbers of the pictures shown, in order.
func picture_numbers() -> Array[int]:
	var numbers: Array[int] = []
	numbers.assign(_pictures.keys())
	numbers.sort()
	return numbers


## Holds what shows still, until `transition()`; after `FREEZE_TICKS`
## ticks without one, it comes back by itself, as the reference's.
func freeze() -> void:
	frozen = true
	transition_progress = 0.0
	_transition_ticks = 0
	_freeze_left = FREEZE_TICKS


## Shows the screen again: a dissolve of 20 ticks, or through `texture` (its
## dark parts first) in 60 ticks; `seconds` above 0 sets the length.
func transition(texture: Texture2D = null, seconds := 0.0) -> void:
	if not frozen:
		return
	transition_texture = texture
	_transition_total = (
		_ticks(seconds)
		if seconds > 0.0
		else (PICTURE_TRANSITION_TICKS if texture != null else DISSOLVE_TICKS)
	)
	_transition_ticks = _transition_total
	transition_progress = 0.0
	if _transition_total == 0:
		_end_transition()


func is_transitioning() -> bool:
	return frozen and _transition_ticks > 0


## Moves everything on by `delta` seconds, tick by tick.
func advance(delta: float) -> void:
	if paused.call():
		return
	_time += delta
	while _time >= TICK * 0.999:
		_time -= TICK
		_tick()


## The view scrolled away from a player on another map comes back.
func reset_scroll() -> void:
	scroll_offset = Vector2.ZERO
	_scroll_rest = 0.0


## The `screen` part of a saved game: the tone, the scroll and the pictures.
func state() -> Dictionary:
	var shown := {}
	for number: int in _pictures:
		var picture_state := {}
		for key: String in _pictures[number]:
			var value: Variant = _pictures[number][key]
			picture_state[key] = (
				(value as Resource).resource_path if value is Resource else var_to_str(value)
			)
		shown[str(number)] = picture_state
	return {
		"tone": var_to_str(tone),
		"tone_target": var_to_str(_tone_target),
		"tone_ticks": _tone_ticks,
		"day_share": day_share,
		"day_target": _day_target,
		"scroll": var_to_str(scroll_offset),
		"pictures": shown,
		"held": _held.keys(),
	}


func restore(saved: Dictionary) -> void:
	reset()
	tone = _vector4(saved.get("tone"))
	_tone_target = _vector4(saved.get("tone_target"))
	_tone_ticks = int(saved.get("tone_ticks", 0))
	day_share = float(saved.get("day_share", 1.0))
	_day_target = float(saved.get("day_target", 1.0))
	var offset: Variant = str_to_var(str(saved.get("scroll", "")))
	scroll_offset = offset if offset is Vector2 else Vector2.ZERO
	var shown: Variant = saved.get("pictures", {})
	for key: Variant in shown as Dictionary if shown is Dictionary else {}:
		var number := str(key).to_int()
		var picture_state: Variant = shown[key]
		if not _valid(number) or not picture_state is Dictionary:
			continue
		var restored := {}
		for field: String in picture_state:
			var value: Variant = picture_state[field]
			if field == "texture" or field == "animation":
				restored[field] = load(str(value)) if ResourceLoader.exists(str(value)) else null
			else:
				restored[field] = str_to_var(str(value))
		_pictures[number] = _restored_picture(restored)
	var held: Variant = saved.get("held", [])
	for number: Variant in held as Array if held is Array else []:
		if _valid(int(number)):
			_held[int(number)] = true


## A new game: no tone, no flash, no shake, no scroll, no picture.
func reset() -> void:
	tone = Vector4.ZERO
	_tone_target = Vector4.ZERO
	_tone_ticks = 0
	day_share = 1.0
	_day_target = 1.0
	flash_color = Color(0, 0, 0, 0)
	_flash_ticks = 0
	shake = 0.0
	_shake_ticks = 0
	_shake_power = 0
	reset_scroll()
	_pictures.clear()
	_held.clear()
	frozen = false
	_transition_ticks = 0
	transition_progress = 0.0


func _tick() -> void:
	if _tone_ticks >= 1:
		var d := float(_tone_ticks)
		tone = (tone * (d - 1) + _tone_target) / d
		day_share = (day_share * (d - 1) + _day_target) / d
		_tone_ticks -= 1
	if _flash_ticks >= 1:
		flash_color.a = flash_color.a * (_flash_ticks - 1) / _flash_ticks
		_flash_ticks -= 1
	if _shake_ticks >= 1 or shake != 0.0:
		var change := (_shake_power * _shake_speed * _shake_direction) / 10.0
		if _shake_ticks <= 1 and shake * (shake + change) < 0:
			shake = 0.0
		else:
			shake += change
		if shake > _shake_power * 2:
			_shake_direction = -1
		if shake < -_shake_power * 2:
			_shake_direction = 1
		if _shake_ticks >= 1:
			_shake_ticks -= 1
	if _scroll_rest > 0.0:
		var distance := minf(pow(2.0, _scroll_speed) / 128.0 * _cell(), _scroll_rest)
		var wanted := scroll_offset + Vector2(_scroll_direction) * distance
		scroll_offset = clamp_scroll.call(wanted) if clamp_scroll.is_valid() else wanted
		_scroll_rest -= distance
	for number: int in _pictures:
		_tick_picture(_pictures[number])
		_step(number, _pictures[number])
	if frozen and _transition_ticks == 0:
		_freeze_left -= 1
		if _freeze_left <= 0:
			transition(null, LATE_TRANSITION_TICKS * TICK)
	elif is_transitioning():
		_transition_ticks -= 1
		transition_progress = 1.0 - float(_transition_ticks) / _transition_total
		if _transition_ticks == 0:
			_end_transition()


## A picture's share of the way left, as the reference's.
func _tick_picture(shown: Dictionary) -> void:
	if shown["ticks"] >= 1:
		var d := float(shown["ticks"])
		shown["position"] = (shown["position"] * (d - 1) + shown["to_position"]) / d
		shown["zoom"] = (shown["zoom"] * (d - 1) + shown["to_zoom"]) / d
		shown["opacity"] = (shown["opacity"] * (d - 1) + shown["to_opacity"]) / d
		shown["ticks"] -= 1
	if shown["tone_ticks"] >= 1:
		var d := float(shown["tone_ticks"])
		shown["tone"] = (shown["tone"] * (d - 1) + shown["to_tone"]) / d
		shown["tone_ticks"] -= 1
	if shown["rotate_speed"] != 0.0:
		shown["angle"] = fposmod(shown["angle"] + shown["rotate_speed"] / 2.0, 360.0)


## The reference's clock, one tick: the first frame shows at once; a frame
## is left once its time is counted, the rest kept, one frame a tick at most;
## after the last, the first, unless held.
func _step(number: int, shown: Dictionary) -> void:
	var animation: WgAnimatedPicture = shown["animation"]
	if animation == null or (_held.has(number) and picture_done(number)):
		return
	var frame: int = shown["frame"]
	var counter: float = shown["counter"]
	if animation.milliseconds(frame) <= counter and (frame != 0 or counter != 0.0):
		shown["counter"] = counter - animation.milliseconds(frame)
		shown["frame"] = (frame + 1) % animation.frame_count()
	shown["counter"] += ANIMATION_TICK_MS


func _land(shown: Dictionary) -> void:
	shown["position"] = shown["to_position"]
	shown["zoom"] = shown["to_zoom"]
	shown["opacity"] = shown["to_opacity"]


func _end_transition() -> void:
	frozen = false
	_transition_ticks = 0
	transition_progress = 1.0
	transition_texture = null


func _valid(number: int) -> bool:
	if number >= 1 and number <= PICTURES:
		return true
	log.warn(&"screen", "no picture numbered %d: 1 to %d" % [number, PICTURES])
	return false


func _cell() -> float:
	var config := _config.get_config(&"map") as WgMapConfig if _config != null else null
	return float(config.tile_size) if config != null else 16.0


## A picture read from a save, as it now stands: one saved before pictures
## played has no animation; a frame past the animation's, its first.
static func _restored_picture(restored: Dictionary) -> Dictionary:
	var animation := restored.get("animation") as WgAnimatedPicture
	restored["texture"] = restored.get("texture") as Texture2D
	restored["animation"] = animation if animation != null and animation.frame_count() > 0 else null
	var frame: Variant = restored.get("frame")
	var counter: Variant = restored.get("counter")
	restored["frame"] = frame if frame is int else 0
	restored["counter"] = float(counter) if counter is float or counter is int else 0.0
	if (
		restored["animation"] == null
		or restored["frame"] < 0
		or restored["frame"] >= animation.frame_count()
	):
		restored["frame"] = 0
	return restored


static func _ticks(seconds: float) -> int:
	return maxi(roundi(seconds / TICK), 0)


static func _vector4(saved: Variant) -> Vector4:
	var value: Variant = str_to_var(str(saved)) if saved != null else null
	return value if value is Vector4 else Vector4.ZERO
