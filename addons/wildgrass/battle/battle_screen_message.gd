## A message written in the battle screen's box (feature 33): at the
## player's message speed, holding at its pauses, going on at Confirm or by
## itself. Each takes the screen.
extends RefCounted

const _MessageTags := preload("res://addons/wildgrass/dialogue/message_tags.gd")
const _ScreenScript := preload("res://addons/wildgrass/battle/battle_screen_script.gd")
const LINES_SHADER := preload("res://addons/wildgrass/battle/message_lines.gdshader")

## The lines the box shows. A message of more writes its next line as the
## reference's: the prompt shown, at Confirm the box goes up a line, the
## line before above it.
const LINES := 2


## Writes `text` in the box, as `WgBattleScreen.say()` says.
static func say(screen: WgBattleScreen, text: String, held := false) -> void:
	text = _ScreenScript.show_speaker(screen, text)
	var dialogue := screen.dialogue
	var split := _MessageTags.split(text, dialogue.tag_names() if dialogue != null else [], [])
	text = split["text"]
	screen.said.emit(text)
	screen._show_box(true)
	var shown := screen.get_node_or_null(screen.message) as Label
	screen._node(screen.prompt).visible = false
	screen._node(screen.menu).visible = false
	screen._node(screen.moves_panel).visible = false
	if shown != null:
		shown.visible = true
	var lines := text.split("\n")
	var stops := pauses(split["tags"])
	var count := mini(lines.size(), LINES)
	var page := "\n".join(lines.slice(0, count))
	# The letters of `text` before the page, and of the page already written.
	var before := 0
	var written := 0
	while true:
		var last := count >= lines.size()
		screen._stops = []
		for stop in stops:
			if stop[0] - before >= written:
				screen._stops.append([stop[0] - before, stop[1]])
		await _page(screen, page, written, held or not last)
		if screen._freed:
			return
		if last:
			break
		await _slide(screen, lines[count - 2], lines[count - 1], lines[count])
		if screen._freed:
			return
		before += lines[count - LINES].length() + 1
		written = lines[count - 1].length() + 1
		page = lines[count - 1] + "\n" + lines[count]
		count += 1
	screen.phase = &"playing"
	screen.waits_confirm = false
	screen._node(screen.prompt).visible = false
	screen._node(screen.speaker).visible = false
	if screen._box_goes():
		screen._show_box(false)


## The box goes up a line, as the reference's: `gone` leaves at the top of
## the text, `staying` takes its place, `next` still unwritten; at the
## dialogue's `scroll_speed`.
static func _slide(screen: WgBattleScreen, gone: String, staying: String, next: String) -> void:
	screen.waits_confirm = false
	screen._node(screen.prompt).visible = false
	var shown := screen.get_node_or_null(screen.message) as Label
	if shown == null:
		return
	var area := shown.get_global_rect()
	var from := shown.position.y
	var height := float(shown.get_line_height())
	var speed := screen.dialogue.config().scroll_speed if screen.dialogue != null else 60.0
	var before := shown.material
	var clip := ShaderMaterial.new()
	clip.shader = LINES_SHADER
	clip.set_shader_parameter(&"top", area.position.y)
	clip.set_shader_parameter(&"bottom", area.end.y)
	shown.material = clip
	var parts: Array[Node] = [shown]
	parts.append_array(shown.get_children())
	var used: Array[bool] = []
	for part in parts:
		var item := part as CanvasItem
		used.append(item != null and item.use_parent_material)
		if item != null and part != shown and part.name != &"Window":
			item.use_parent_material = true
	screen._set_text(screen.message, "\n".join([gone, staying, next]))
	shown.visible_characters = gone.length() + 1 + staying.length()
	await screen._animate(
		height / speed, func(t: float) -> void: shown.position.y = from - floorf(height * t)
	)
	if screen._freed:
		return
	shown.position.y = from
	shown.material = before
	for index in range(1, parts.size()):
		if parts[index] is CanvasItem:
			(parts[index] as CanvasItem).use_parent_material = used[index]


## Writes `page` in the box from its letter `written`; it goes on at
## Confirm, or by itself after the `battle` config's `message_seconds`
## unless `held` (a line to come, or held): only at Confirm, the prompt shown.
static func _page(screen: WgBattleScreen, page: String, written_at: int, held: bool) -> void:
	screen._set_text(screen.message, page)
	var shown := screen.get_node_or_null(screen.message) as Label
	screen._held = 0.0
	var total := shown.get_total_character_count() if shown != null else 0
	var dialogue := screen.dialogue
	var rate: float = dialogue.letters_per_second if dialogue != null else 0.0
	var written := float(written_at) if rate > 0.0 else float(total)
	var waited := 0.0
	var lasts := screen.battle.config.message_seconds if screen.battle != null else 2.0
	screen.phase = &"message"
	screen._confirmed = false
	while true:
		if shown != null:
			shown.visible_characters = -1 if written >= total else int(written)
		screen.waits_confirm = held and written >= total
		screen._node(screen.prompt).visible = screen.waits_confirm
		if written >= total and (screen._confirmed or (waited >= lasts and not held)):
			break
		var seconds: float = await screen._await(screen.ticked, 0.0)
		if screen._freed:
			return
		if written < total:
			written = (
				float(total) if screen._confirmed else _write(screen, written, seconds, rate, total)
			)
			screen._confirmed = false
		else:
			waited += seconds


## The pauses of `tags`, each `[letter, seconds]` (a label counts every
## character of its text).
static func pauses(tags: Array) -> Array[Array]:
	var found: Array[Array] = []
	for tag: Dictionary in tags:
		if tag["name"] == "pause":
			found.append([tag["index"], maxf(str(tag["value"]).to_float(), 0.0)])
	return found


## `written` letters, `seconds` later at `rate` a second: the writing holds
## at each pause it reaches, for its time.
static func _write(
	screen: WgBattleScreen, written: float, seconds: float, rate: float, total: int
) -> float:
	var left := seconds
	while left > 0.0 and written < total:
		if screen._held > 0.0:
			var used := minf(left, screen._held)
			screen._held -= used
			left -= used
		elif not screen._stops.is_empty() and written >= screen._stops[0][0]:
			screen._held = screen._stops.pop_front()[1]
		else:
			var stops := screen._stops
			var stop := minf(float(stops[0][0]) if not stops.is_empty() else float(total), total)
			if stop - written > left * rate:
				written += left * rate
				left = 0.0
			else:
				left -= (stop - written) / rate
				written = stop
	return written
