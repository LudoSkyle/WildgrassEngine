## The credits, as the reference's credits scene, from the `credits`
## config: after `start_wait`, the music playing stops and the config's
## starts; the splash image zooms in from `splash_zoom` times its size and
## fades in, stays, then zooms and fades out; the chief's title and name
## show in the middle, then the leaders two by two; then the text scrolls
## up, a line every `line_height` pixels at `speed` pixels a second, until
## its last line has left the top. It closes by itself. A part the config
## leaves empty is left out; with nothing to show, it closes at once, the
## music left as it is. Confirm or a click closes it before the text
## scrolls, not after (the reference's: its keys are no longer read then);
## opened with `can_leave` true, confirm, cancel or a click closes it at any
## time.
## It never goes to the title by itself: the title's own choice opens it
## and comes back.
##
## The engine's scene draws the lines with the templates under it; a game
## points `wildgrass/screens/credits` to its own.
class_name WgCreditsScreen
extends WgScreen

## A line's kinds: a paragraph, then the three titles.
enum Kind { LINE, TITLE_1, TITLE_2, TITLE_3 }

const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")

## Splits a line in two columns.
const COLUMNS := " || "

## The steps, in seconds: before anything, the splash's fades and stay, a
## name's wait before and after showing, and its time shown; the wait when
## there are no leaders.
@export var start_wait := 0.25
@export var splash_fade := 0.25
@export var splash_stay := 1.5
@export var splash_zoom := 3.0
@export var name_before := 0.1
@export var name_shown := 2.0
@export var name_after := 0.15
@export var no_leaders_wait := 0.1
## The gap between a line's two columns and the middle, in pixels.
@export var column_gap := 10.0

@export_group("Nodes")
## The `TextureRect` of the splash.
@export var splash: NodePath = ^"Splash"
## Where the chief's and leaders' names go.
@export var names: NodePath = ^"Names"
## Where the lines go; it moves up as they scroll.
@export var scroll: NodePath = ^"Scroll"
## The hidden `Label`s copied for each line, by kind (`Kind`); the first
## title's for the chief's and leaders' titles, the paragraph's for their
## names.
@export var templates: Array[NodePath] = [^"Line", ^"Title1", ^"Title2", ^"Title3"]

var dialogue: _Dialogue
## Seconds in; -1 once ended or before it opens.
var clock := -1.0
## The config read as it opened.
var settings: WgCreditsConfig
## The lines that scroll, each `[kind, text]`, or `[Kind.LINE, left,
## right]` for two columns.
var lines: Array[Array] = []
## The chief's and each pair of leaders' names, each a `Control`, shown one
## after the other.
var groups: Array[Control] = []

## True: confirm, cancel or a click closes it while the text scrolls too.
var can_leave := false

var _has_splash := false
var _music_started := false


func _on_open(args: Dictionary) -> void:
	can_leave = bool(args.get("can_leave", false))
	dialogue = services.dialogue if services != null else null
	var found := (
		services.config.get_config(&"credits")
		if services != null and services.config != null
		else null
	)
	settings = found as WgCreditsConfig if found != null else WgCreditsConfig.new()
	lines = parse(_label(settings.text))
	_build()
	if shows_nothing():
		# A game without credits: closed at once, the music left as it is.
		close()
		return
	clock = 0.0
	_music_started = false
	draw_at(0.0)


func _process(delta: float) -> void:
	advance(delta)


func _on_input(event: InputEvent) -> bool:
	if clock >= 0.0 and (can_leave or clock < scroll_start()) and _skips(event):
		close()
	return true


## Moves it on by `delta` seconds: the music started, drawn, closed at the
## end.
func advance(delta: float) -> void:
	if clock < 0.0 or is_closed():
		return
	clock += delta
	if not _music_started and clock >= start_wait:
		_music_started = true
		_start_music()
	draw_at(clock)
	if clock >= length():
		clock = -1.0
		close()


## True if the config gives nothing to show: no splash, chief, leader
## or line.
func shows_nothing() -> bool:
	return not _has_splash and groups.is_empty() and lines.is_empty()


## When the splash starts; when its time ends.
func splash_length() -> float:
	return splash_fade * 2.0 + splash_stay if _has_splash else 0.0


## A name's whole time: its wait, shown, its wait after.
func name_length() -> float:
	return name_before + name_shown + name_after


## When the names start: after the splash.
func names_start() -> float:
	return start_wait + splash_length()


## When the text starts to scroll: after the names, and the wait when no
## leader shows.
func scroll_start() -> float:
	var leaders_wait := no_leaders_wait if settings == null or settings.leaders.is_empty() else 0.0
	return names_start() + groups.size() * name_length() + leaders_wait


## How far the text scrolls, in pixels: every line, then the screen's
## height, so that the last one leaves the top. None without lines.
func scroll_length() -> float:
	if lines.is_empty():
		return 0.0
	return lines.size() * settings.line_height + view_size().y


## The scroll's time, in seconds.
func scroll_seconds() -> float:
	return scroll_length() / settings.speed if settings != null else 0.0


## Its whole time, in seconds.
func length() -> float:
	return scroll_start() + scroll_seconds()


## Draws it `seconds` in: the splash, the name shown, the text's place.
func draw_at(seconds: float) -> void:
	var image := get_node_or_null(splash) as TextureRect
	if image != null:
		var look := splash_at(seconds - start_wait)
		image.visible = _has_splash and look.y > 0.0
		image.modulate.a = look.y
		image.pivot_offset = image.size / 2.0
		image.scale = Vector2.ONE * look.x
	for index in groups.size():
		var from := names_start() + index * name_length() + name_before
		groups[index].visible = seconds >= from and seconds < from + name_shown
	var moving := get_node_or_null(scroll) as Control
	if moving != null:
		moving.position.y = -scrolled_at(seconds - scroll_start())


## The splash `seconds` after it starts: its zoom and how much it shows, 0
## to 1.
func splash_at(seconds: float) -> Vector2:
	if not _has_splash or seconds < 0.0 or seconds >= splash_length():
		return Vector2(splash_zoom, 0.0)
	var shown := _ratio(seconds, splash_fade)
	var leaving := seconds - splash_fade - splash_stay
	if leaving > 0.0:
		shown = 1.0 - _ratio(leaving, splash_fade)
	return Vector2(lerpf(splash_zoom, 1.0, shown), shown)


## How far the text has scrolled `seconds` after it starts, in whole
## pixels (the reference's "discreet" move).
func scrolled_at(seconds: float) -> int:
	if seconds <= 0.0 or scroll_seconds() <= 0.0:
		return 0
	return int(scroll_length() * minf(seconds / scroll_seconds(), 1.0))


## The screen's size; the viewport's before it is laid out.
func view_size() -> Vector2:
	return size if size.x > 0.0 and size.y > 0.0 else get_viewport_rect().size


## `text`'s lines as the reference's credits read them, each `[kind,
## text]`: a line opening with `#` splits at its first spaces, the `#`
## before them counted (1 to 3) for a title, unless nothing follows them
## and no line break either (a paragraph then). A paragraph with ` || `
## gives `[Kind.LINE, left, right]`. Each text stripped.
static func parse(text: String) -> Array[Array]:
	var parsed: Array[Array] = []
	if text.is_empty():
		return parsed
	var rows := text.split("\n")
	for index in rows.size():
		var row := rows[index]
		var broken := index < rows.size() - 1
		if index == rows.size() - 1 and row.is_empty():
			break
		parsed.append(_parse_line(row, broken))
	return parsed


static func _parse_line(row: String, broken: bool) -> Array:
	if row.begins_with("#"):
		var cut := _first_space(row)
		if cut >= 0 or broken:
			var marks := row.substr(0, cut) if cut >= 0 else row
			var kind := clampi(marks.count("#"), 1, 3)
			var rest := row.substr(cut).strip_edges() if cut >= 0 else ""
			return [kind, rest]
	if row.contains(COLUMNS):
		var parts := row.strip_edges().split(COLUMNS)
		return [Kind.LINE, parts[0], parts[parts.size() - 1]]
	return [Kind.LINE, row.strip_edges()]


## The first space, tab or other blank of `row`; -1 if none.
static func _first_space(row: String) -> int:
	for index in row.length():
		if row[index] in [" ", "\t", "\r", "\f", "\v"]:
			return index
	return -1


## `part` of `whole`, from 0 to 1; a step of no length is done.
static func _ratio(part: float, whole: float) -> float:
	return clampf(part / whole, 0.0, 1.0) if whole > 0.0 else 1.0


func _skips(event: InputEvent) -> bool:
	if dialogue != null and dialogue.is_action(event, "confirm"):
		return true
	if can_leave and dialogue != null and dialogue.is_action(event, "cancel"):
		return true
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT


func _start_music() -> void:
	var audio: WgAudioService = services.audio if services != null else null
	if audio == null:
		return
	audio.stop_music()
	if not settings.music.is_empty():
		audio.play_music(settings.music)


## The splash, the names and the lines, hidden until their time.
func _build() -> void:
	var image := get_node_or_null(splash) as TextureRect
	var texture: Texture2D = null
	var title: WgTitleService = services.title if services != null else null
	if not settings.splash.is_empty() and title != null:
		texture = title.load_image(settings.splash, "credits splash")
	_has_splash = texture != null
	if image != null:
		image.texture = texture
		image.size = texture.get_size() if texture != null else Vector2.ZERO
		image.position = ((view_size() - image.size) / 2.0).floor()
	_build_names()
	_build_lines()


func _build_names() -> void:
	var holder := get_node_or_null(names)
	for group: Control in groups:
		group.queue_free()
	groups.clear()
	if holder == null:
		return
	var middle := floorf(view_size().y / 2.0)
	var height := settings.line_height
	if not settings.chief_title.is_empty() or not settings.chief_name.is_empty():
		var chief := _group(holder)
		_add_name(chief, Kind.TITLE_1, settings.chief_title, middle - height)
		_add_name(chief, Kind.LINE, settings.chief_name, middle)
	var spacing := settings.leader_spacing
	for first in range(0, settings.leaders.size(), 2):
		var pair := _group(holder)
		for at in mini(2, settings.leaders.size() - first):
			var leader: Dictionary = settings.leaders[first + at]
			var below := middle - spacing if at == 0 else middle + spacing
			_add_name(pair, Kind.TITLE_1, str(leader.get("title", "")), below - height)
			_add_name(pair, Kind.LINE, str(leader.get("name", "")), below)


func _group(holder: Node) -> Control:
	var group := Control.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.visible = false
	holder.add_child(group)
	groups.append(group)
	return group


func _add_name(group: Control, kind: Kind, text: String, top: float) -> void:
	var label := _copy(kind)
	if label == null:
		return
	label.text = _label(text)
	label.position = Vector2(0.0, top)
	label.size = Vector2(view_size().x, settings.line_height)
	group.add_child(label)


func _build_lines() -> void:
	var holder := get_node_or_null(scroll) as Control
	if holder == null:
		return
	for child in holder.get_children():
		child.queue_free()
	holder.position = Vector2.ZERO
	var width := view_size().x
	for index in lines.size():
		var line := lines[index]
		var top := view_size().y + index * settings.line_height
		if line.size() == 3:
			var half := width / 2.0
			var left := Rect2(0.0, top, half - column_gap, 0.0)
			var right := Rect2(half + column_gap, top, half - column_gap, 0.0)
			_add_line(holder, line[1], left, HORIZONTAL_ALIGNMENT_RIGHT)
			_add_line(holder, line[2], right, HORIZONTAL_ALIGNMENT_LEFT)
		else:
			var whole := Rect2(0.0, top, width, 0.0)
			_add_line(holder, line[1], whole, HORIZONTAL_ALIGNMENT_CENTER, line[0] as Kind)


func _add_line(
	holder: Control, text: String, place: Rect2, align: HorizontalAlignment, kind := Kind.LINE
) -> void:
	var label := _copy(kind)
	if label == null:
		return
	label.text = text
	label.horizontal_alignment = align
	label.position = place.position
	label.size = Vector2(place.size.x, settings.line_height)
	holder.add_child(label)


## A copy of the template of `kind`, shown; null if the scene has none.
func _copy(kind: Kind) -> Label:
	var template := get_node_or_null(templates[kind]) as Label if kind < templates.size() else null
	if template == null:
		return null
	var label := template.duplicate() as Label
	label.visible = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _label(text: String) -> String:
	var texts: WgTextsService = services.texts if services != null else null
	return texts.translate(text) if texts != null else text
