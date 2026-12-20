## The quests' banner in Studio's look (feature 7, design 43): in the
## `quest_banner` config's `window` style, each quest in a window of the
## message frame the player picked (the look's first while none is), centred
## at the top, its words in colour 13 for a quest started or finished, 12 for
## one failed, the quest's name below in colour 0, each centred in Studio's
## font. In the `lines` style, the reference's banner. Point
## `wildgrass/screens/quest_banner` to its scene.
class_name WgStudioQuestBanner
extends WgQuestBanner

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The words' colour by state, and the name's, in Studio's palette.
const COLORS: Dictionary[StringName, int] = {&"started": 13, &"finished": 13, &"failed": 12}
const NAME_COLOR := 0

var look: WgStudioLookConfig

var _frame: _Frame


## The skin of its windows: the message frame the player picked, else the
## look's first.
func skin_name() -> String:
	_build()
	if dialogue != null and not dialogue.style.is_empty():
		return dialogue.style
	var first: Variant = look.frames[0] if not look.frames.is_empty() else {}
	return str((first as Dictionary).get("skin", "message")) if first is Dictionary else "message"


func _make_window(
	_settings: WgQuestBannerConfig, words: String, quest_name: String, state: StringName
) -> Control:
	_build()
	var panel := Panel.new()
	panel.name = "Window"
	var box := _Look.window(look, skin_name())
	if box != null:
		panel.add_theme_stylebox_override(&"panel", box)
	var used := _Look.font(look, "0")
	var font_size := _Look.font_size(look, "0")
	var widest := maxi(
		_Text.ink_width(used, font_size, words), _Text.ink_width(used, font_size, quest_name)
	)
	var width := int(maxf(window_min_width, widest + window_padding.x * 2.0))
	panel.size = Vector2(width, window_padding.y * 2.0 + window_row * 2.0)
	var rows := [
		["Words", words, COLORS.get(state, COLORS[&"started"])], ["Name", quest_name, NAME_COLOR]
	]
	for index in rows.size():
		var row: Array = rows[index]
		var line := _frame.label(
			panel,
			Vector2(0, window_padding.y + window_row * index),
			width,
			HORIZONTAL_ALIGNMENT_CENTER,
			row[2],
			"0",
			false,
			int(window_row)
		)
		line.name = row[0]
		line.text = row[1]
		_Look.follow_shadow(line)
	return panel


## Its look and Studio's text, once.
func _build() -> void:
	if _frame != null:
		return
	look = _Look.config_of(config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, null)
