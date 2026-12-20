## The banner that tells over the map that a quest started, finished or
## failed (feature 7), as the reference's: each line its picture fading in
## (30 ticks), its words and the quest's name sliding in from the left until
## the name is centred (30), staying (90), all fading out (30). Lines shown
## while others still show stand below them; the sound plays for the first.
## Its look comes from the `quest_banner` config, whose `window` style shows
## instead a window per quest at the top: sliding down (30 ticks), staying
## (120), sliding up (30), below the place's banner while it shows, one
## window after another, the sound for each. The engine's window is a panel
## of Godot's theme; a game's draws its own in `_make_window()`.
class_name WgQuestBanner
extends Control

const TICK := 1.0 / 60.0
const FADE_TICKS := 30
const SLIDE_TICKS := 30
const STAY_TICKS := 90
const END_TICKS := FADE_TICKS + SLIDE_TICKS + STAY_TICKS + FADE_TICKS
const WINDOW_SLIDE_TICKS := 30
const WINDOW_STAY_TICKS := 120

## The words before the quest's name, by state: a line's, a window's.
const WORDS: Dictionary[StringName, String] = {
	&"started": "wg.quests.started",
	&"finished": "wg.quests.finished",
	&"failed": "wg.quests.failed",
}
const WINDOW_WORDS: Dictionary[StringName, String] = {
	&"started": "wg.quests.window_started",
	&"finished": "wg.quests.window_finished",
	&"failed": "wg.quests.window_failed",
}

@export_group("Window style")
## Where a window stops, from the top; its gap below the place's banner.
@export var window_top := 4.0
@export var window_gap := 2.0
## Its margins around its rows, a row's height, and its least width.
@export var window_padding := Vector2(16, 4)
@export var window_row := 16.0
@export var window_min_width := 160.0

## The game's config registry, given as it is made.
var config: WgConfigService
## The audio service that plays its sound; none: silent.
var audio: WgAudioService
## The message frame the player picked, for a game's window; may be none.
var dialogue: WgDialogueService
## The place's banner, which a window stands below; may be none.
var zones: WgZonesService

## Each line shown: {node, back, words, name, ticks, max_x, words_from,
## name_from}.
var _lines: Array[Dictionary] = []
var _time := 0.0
## The window style's: the window shown {node, ticks, rest}, and what waits
## for it to go, each {words, name, state}.
var _window: Dictionary = {}
var _waiting: Array[Dictionary] = []
## The picture and the font, by path, read once.
var _read: Dictionary[String, Resource] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	advance(delta)


func settings() -> WgQuestBannerConfig:
	var found := config.get_config(&"quest_banner") if config != null else null
	return found as WgQuestBannerConfig if found != null else WgQuestBannerConfig.new()


## The key of the words before a quest's name, in its style.
func words_key(state: StringName) -> String:
	return (WINDOW_WORDS if settings().style == "window" else WORDS).get(state, "")


## Shows a line: `words` in the colour of `state`, then `quest_name`; in the
## window style, a window once those before have gone.
func inform(words: String, quest_name: String, state: StringName) -> void:
	var look := settings()
	if look.style == "window":
		_waiting.append({"words": words, "name": quest_name, "state": state})
		if _window.is_empty():
			_next_window()
		return
	var line := Control.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(0, look.top + _lines.size() * look.spacing)
	add_child(line)
	var back := _background(look)
	back.modulate.a = 0.0
	line.add_child(back)
	var said := _label(
		look,
		words,
		str(look.colors.get(String(state), "#ffffff")),
		str(look.shadows.get(String(state), ""))
	)
	var named := _label(look, quest_name, look.name_color, look.name_shadow)
	line.add_child(said)
	line.add_child(named)
	var width := size.x if size.x > 0.0 else get_viewport_rect().size.x
	var max_x := (width - named.size.x) / 2.0
	var name_x := said.size.x + look.gap
	var entry := {
		"node": line,
		"back": back,
		"words": said,
		"name": named,
		"ticks": 0,
		"max_x": max_x,
		"words_from": -(max_x * 2.0 + name_x),
		"name_from": -(max_x * 2.0),
	}
	said.position.x = entry["words_from"]
	named.position.x = entry["name_from"]
	if _lines.is_empty() and audio != null and not look.sound.is_empty():
		audio.play(StringName(look.sound))
	_lines.append(entry)


func is_showing() -> bool:
	return not _lines.is_empty() or not _window.is_empty()


## Moves on by `delta` seconds, a tick at a time.
func advance(delta: float) -> void:
	if not is_showing():
		_time = 0.0
		return
	_time += delta
	while _time >= TICK and is_showing():
		_time -= TICK
		_tick()


func _tick() -> void:
	if not _window.is_empty():
		_tick_window()
	if _lines.is_empty():
		return
	for line in _lines:
		_tick_line(line)
	# The lines go together, once all are done: a new one stands below.
	if _lines.all(func(line: Dictionary) -> bool: return line["ticks"] > END_TICKS):
		for line in _lines:
			(line["node"] as Node).queue_free()
		_lines.clear()


func _tick_line(line: Dictionary) -> void:
	var ticks: int = line["ticks"]
	var back := line["back"] as CanvasItem
	var said := line["words"] as Control
	var named := line["name"] as Control
	if ticks < FADE_TICKS:
		back.modulate.a = (ticks + 1) / float(FADE_TICKS)
	elif ticks < FADE_TICKS + SLIDE_TICKS:
		var moved: float = (ticks - FADE_TICKS + 1) * line["max_x"] * 3.0 / SLIDE_TICKS
		said.position.x = moved + line["words_from"]
		named.position.x = moved + line["name_from"]
	elif ticks >= END_TICKS - FADE_TICKS and ticks <= END_TICKS:
		var left := (END_TICKS - ticks) / float(FADE_TICKS)
		back.modulate.a = left
		said.modulate.a = left
		named.modulate.a = left
	line["ticks"] = ticks + 1


## The next window that waits, sliding down from above the screen.
func _next_window() -> void:
	_window = {}
	if _waiting.is_empty():
		return
	var told: Dictionary = _waiting.pop_front()
	var look := settings()
	var made := _make_window(look, told["words"], told["name"], told["state"])
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	var width := size.x if size.x > 0.0 else get_viewport_rect().size.x
	made.position = Vector2(roundf((width - made.size.x) / 2.0), -made.size.y)
	_window = {"node": made, "ticks": 0, "rest": _rest_top()}
	if audio != null and not look.sound.is_empty():
		audio.play(StringName(look.sound))


func _tick_window() -> void:
	var ticks: int = _window["ticks"] + 1
	_window["ticks"] = ticks
	var made := _window["node"] as Control
	var hidden := -made.size.y
	var rest: float = _window["rest"]
	if ticks <= WINDOW_SLIDE_TICKS:
		made.position.y = roundf(lerpf(hidden, rest, ticks / float(WINDOW_SLIDE_TICKS)))
	elif ticks > WINDOW_SLIDE_TICKS + WINDOW_STAY_TICKS:
		var up := ticks - WINDOW_SLIDE_TICKS - WINDOW_STAY_TICKS
		made.position.y = roundf(lerpf(rest, hidden, up / float(WINDOW_SLIDE_TICKS)))
		if up >= WINDOW_SLIDE_TICKS:
			remove_child(made)
			made.queue_free()
			_next_window()


## Where a window stops: below the place's banner while it shows, else at
## `window_top`.
func _rest_top() -> float:
	var place := zones.banner if zones != null else null
	if place != null and is_instance_valid(place) and place.is_showing():
		return place.rest_bottom() + window_gap
	return window_top


## The window of the window style: a panel of Godot's theme, `words` in the
## colour of `state` then `quest_name`, each centred on its row. A game's
## screen may draw its own; the banner places it and moves it.
func _make_window(
	look: WgQuestBannerConfig, words: String, quest_name: String, state: StringName
) -> Control:
	var panel := Panel.new()
	panel.name = "Window"
	var said := _label(
		look,
		words,
		str(look.colors.get(String(state), "#ffffff")),
		str(look.shadows.get(String(state), ""))
	)
	said.name = "Words"
	var named := _label(look, quest_name, look.name_color, look.name_shadow)
	named.name = "Name"
	panel.add_child(said)
	panel.add_child(named)
	var width := maxf(window_min_width, maxf(said.size.x, named.size.x) + window_padding.x * 2.0)
	panel.size = Vector2(width, window_padding.y * 2.0 + window_row * 2.0)
	for index in 2:
		var row: Label = [said, named][index]
		row.position = Vector2(
			roundf((width - row.size.x) / 2.0),
			window_padding.y + window_row * index + look.text_top
		)
	return panel


func _background(look: WgQuestBannerConfig) -> Control:
	var texture := _picture(look.background)
	if texture != null:
		var picture := TextureRect.new()
		picture.texture = texture
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return picture
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = Vector2(size.x if size.x > 0.0 else 320.0, look.spacing - 2)
	return panel


func _label(look: WgQuestBannerConfig, text: String, color: String, shadow: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", Color(color))
	if not shadow.is_empty():
		label.add_theme_color_override(&"font_shadow_color", Color(shadow))
	var font := _font(look)
	if font != null:
		label.add_theme_font_override(&"font", font)
	if look.font_size > 0:
		label.add_theme_font_size_override(&"font_size", look.font_size)
	label.position.y = look.text_top
	label.reset_size()
	label.size = label.get_minimum_size()
	return label


## The picture at `path`, imported or a file; null if none.
func _picture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _read.has(path):
		var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
		if texture == null and FileAccess.file_exists(path):
			var image := Image.load_from_file(path)
			texture = ImageTexture.create_from_image(image) if image != null else null
		_read[path] = texture
	return _read[path] as Texture2D


## The config's font: a resource, or read from its file; null if none.
func _font(look: WgQuestBannerConfig) -> Font:
	var path := look.font
	if path.is_empty():
		return null
	var key := "%s %d %s" % [path, look.font_size, look.pixel_font]
	if not _read.has(key):
		var made: Font = null
		if path.get_extension().to_lower() in ["ttf", "otf", "woff", "woff2"]:
			var file := FontFile.new()
			if FileAccess.file_exists(path) and file.load_dynamic_font(path) == OK:
				if look.pixel_font:
					file.antialiasing = TextServer.FONT_ANTIALIASING_NONE
					file.hinting = TextServer.HINTING_NONE
					file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
					file.fixed_size = look.font_size
					file.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
				made = file
		elif ResourceLoader.exists(path):
			made = load(path) as Font
		_read[key] = made
	return _read[key] as Font
