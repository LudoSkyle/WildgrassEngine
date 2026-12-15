## A message written in the battle screen's box (feature 33): at the
## player's message speed, holding at its pauses, going on at Confirm or by
## itself. Each takes the screen.
extends RefCounted

const _MessageTags := preload("res://addons/wildgrass/dialogue/message_tags.gd")
const _ScreenScript := preload("res://addons/wildgrass/battle/battle_screen_script.gd")


## Writes `text` in the box, as `WgBattleScreen.say()` says.
static func say(screen: WgBattleScreen, text: String, held := false) -> void:
	text = _ScreenScript.show_speaker(screen, text)
	var dialogue := screen.dialogue
	var split := _MessageTags.split(text, dialogue.tag_names() if dialogue != null else [], [])
	text = split["text"]
	screen.said.emit(text)
	screen._set_text(screen.message, text)
	screen._show_box(true)
	var shown := screen.get_node_or_null(screen.message) as Label
	screen._stops = pauses(split["tags"])
	screen._held = 0.0
	screen._node(screen.prompt).visible = false
	screen._node(screen.menu).visible = false
	screen._node(screen.moves_panel).visible = false
	if shown != null:
		shown.visible = true
	var total := shown.get_total_character_count() if shown != null else 0
	var rate: float = dialogue.letters_per_second if dialogue != null else 0.0
	var written := 0.0 if rate > 0.0 else float(total)
	var waited := 0.0
	var lasts := screen.battle.config.message_seconds if screen.battle != null else 2.0
	screen.phase = &"message"
	screen._confirmed = false
	while true:
		if shown != null:
			shown.visible_characters = -1 if written >= total else int(written)
		screen._node(screen.prompt).visible = held and written >= total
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
	screen.phase = &"playing"
	screen._node(screen.prompt).visible = false
	screen._node(screen.speaker).visible = false
	if screen._box_goes():
		screen._show_box(false)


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
