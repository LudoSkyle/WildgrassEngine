## The banner that tells over the map that a quest started, finished or
## failed (feature 7), as the reference's: each line its picture fading in
## (30 ticks), its words and the quest's name sliding in from the left until
## the name is centred (30), staying (90), all fading out (30). Lines shown
## while others still show stand below them; the sound plays for the first.
## Its look comes from the `quest_banner` config.
class_name WgQuestBanner
extends Control

const TICK := 1.0 / 60.0
const FADE_TICKS := 30
const SLIDE_TICKS := 30
const STAY_TICKS := 90
const END_TICKS := FADE_TICKS + SLIDE_TICKS + STAY_TICKS + FADE_TICKS

## The game's config registry, given as it is made.
var config: WgConfigService
## The audio service that plays its sound; none: silent.
var audio: WgAudioService

## Each line shown: {node, back, words, name, ticks, max_x, words_from,
## name_from}.
var _lines: Array[Dictionary] = []
var _time := 0.0
## The picture and the font, by path, read once.
var _read: Dictionary[String, Resource] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	advance(delta)


func settings() -> WgQuestBannerConfig:
	var found := config.get_config(&"quest_banner") if config != null else null
	return found as WgQuestBannerConfig if found != null else WgQuestBannerConfig.new()


## Shows a line: `words` in the colour of `state`, then `quest_name`.
func inform(words: String, quest_name: String, state: StringName) -> void:
	var look := settings()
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
	return not _lines.is_empty()


## Moves on by `delta` seconds, a tick at a time.
func advance(delta: float) -> void:
	if _lines.is_empty():
		_time = 0.0
		return
	_time += delta
	while _time >= TICK and not _lines.is_empty():
		_time -= TICK
		_tick()


func _tick() -> void:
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
		label.add_theme_constant_override(&"shadow_offset_x", 1)
		label.add_theme_constant_override(&"shadow_offset_y", 1)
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
