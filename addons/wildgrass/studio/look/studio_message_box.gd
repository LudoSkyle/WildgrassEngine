## Studio's message box (feature 27): the engine's, drawn with Studio's
## font, windowskins and arrow, placed as Studio places it. Its look comes
## from the `look` config (`WgStudioLookConfig`).
class_name WgStudioMessageBox
extends WgMessageBox

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Arrow := preload("res://addons/wildgrass/studio/look/studio_pause_arrow.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Pace := preload("res://addons/wildgrass/studio/look/studio_choice_pace.gd")
## Studio's arrow: its top left this far from the frame's bottom right.
const ARROW_FROM_CORNER := Vector2(13, 16)
## The cursor's alpha pulses over this many frames of 60.
const PULSE_FRAMES := 128.0
## A disabled choice's color: Studio's color 7.
const DISABLED_COLOR := Color("606060")

var look: WgStudioLookConfig
var _pulse := 0.0
var _pace := _Pace.new()


## Builds Studio's look as the game starts (foundation: Screens): the box's
## theme, fonts and frames, its arrow and its cursor.
static func _prepare(services: WgServices) -> void:
	var look := _Look.config_of(services.config)
	_Look.message_theme(look)
	_Look.skin(look, "pause2")
	_Look.skin(look, "cursor")


## Dressed once the dialogue opens it: its look is the dialogue's config's.
func _on_open(args: Dictionary) -> void:
	super._on_open(args)
	look = _Look.config_of(services.config)
	theme = _Look.message_theme(look)
	margin = look.border
	beside_gap = look.border
	var first := _first_skin()
	var builder := _Look.builder_of(first, look.builders)
	if _frame != null:
		_frame_height = builder[5] + builder[7] + _Look.line_height(look, "0") * look.message_lines
		_frame.custom_minimum_size.y = _frame_height
	var arrow := get_node_or_null(waiting) as _Arrow
	if arrow != null:
		arrow.show_sheet(_Look.skin(look, "pause2"))
	var cursor := get_node_or_null(choice_cursor) as TextureRect
	if cursor != null:
		cursor.texture = _Look.skin(look, "cursor")
	_place_lines()
	# Studio's shadow on the message and the speaker's name.
	for written: Control in [_text, _speaker_name]:
		if written != null and written.get_node_or_null(^"Shadow10") == null:
			_Look.add_shadow(written, look)


func _process(delta: float) -> void:
	super._process(delta)
	for written: Control in [_text, _speaker_name]:
		if written != null:
			_Look.follow_shadow(written)
	var cursor := get_node_or_null(choice_cursor) as CanvasItem
	if cursor != null and cursor.visible:
		_pulse = fmod(_pulse + delta * 60.0, PULSE_FRAMES)
		cursor.modulate.a = cursor_alpha(_pulse) / 255.0


## As the engine's; the choices' rest goes by too.
func advance(delta: float) -> void:
	super.advance(delta)
	_pace.advance(delta)


## The message's lines where the reference writes them: a line's text placed
## in its box as any of its texts (step 4), lower than Godot's line by the
## difference; the text keeps its height, so the lines that fit stay two.
func _place_lines() -> void:
	var margins := _text.get_parent() as MarginContainer if _text != null else null
	var used := _Look.font(look, "0")
	if margins == null or used == null:
		return
	var size := _Look.font_size(look, "0")
	var rise := int(
		_Frame.text_top(0, _Look.line_height(look, "0"), size, roundi(used.get_ascent(size)))
	)
	margins.add_theme_constant_override(&"margin_top", rise)
	margins.add_theme_constant_override(&"margin_bottom", -rise)


## The cursor's alpha `frames` into its pulse: 255 to 127 and back.
static func cursor_alpha(frames: float) -> float:
	var v := int(frames) % int(PULSE_FRAMES)
	return 255.0 - 2.0 * v if v <= 64 else 128.0 + 2.0 * (v - 64)


## As the engine's, then the speaker's window against the frame's left
## corner and the arrow where Studio draws it.
func _arrange(place: String) -> void:
	# No frame picked: Studio's first, its default.
	if _frame.theme_type_variation == &"" and not look.frames.is_empty():
		_frame.theme_type_variation = StringName("MessageFrame_" + _first_skin())
	super._arrange(place)
	var area := _frame.get_rect()
	var below := place == "top"
	if _speaker != null and _speaker.visible:
		_speaker.position = Vector2(
			area.position.x,
			area.end.y + margin if below else area.position.y - _speaker.size.y - margin
		)
	if _waiting is Control:
		(_waiting as Control).position = area.end - ARROW_FROM_CORNER
	if _choices != null:
		_choices.theme_type_variation = StringName(
			"StudioChoices_" + String(_frame.theme_type_variation).trim_prefix("MessageFrame_")
		)


## As the engine's, up and down resting `_Pace.REST` after each move, as
## the reference's window of choices: a key pressed again sooner, or held and
## repeated sooner, moves nothing; confirm and cancel are taken meanwhile.
## No first wait: the reference waits only for a screen's choices.
func _on_choice_input(event: InputEvent) -> bool:
	if (
		(dialogue.is_action(event, "up") or dialogue.is_action(event, "down"))
		and not _pace.take_move()
	):
		return true
	return super._on_choice_input(event)


## As the engine's, each choice then written by a `Label` of its own over
## its button: Studio's choices have their shadow, which a `Button` does not
## draw.
func _open_choices() -> void:
	super._open_choices()
	_pace.start()
	for button in _buttons:
		for state: StringName in [
			&"font_color",
			&"font_pressed_color",
			&"font_hover_color",
			&"font_focus_color",
			&"font_hover_pressed_color",
			&"font_disabled_color"
		]:
			button.add_theme_color_override(state, Color.TRANSPARENT)
		var written := Label.new()
		written.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		written.text = button.text
		written.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		written.set_anchors_preset(Control.PRESET_FULL_RECT)
		written.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if button.disabled:
			written.add_theme_color_override(&"font_color", DISABLED_COLOR)
		button.add_child(written)
		_Look.add_shadow(written, look)


## The skin of Studio's first frame, its default; `message` without any.
func _first_skin() -> String:
	var first: Variant = look.frames[0] if not look.frames.is_empty() else {}
	return str((first as Dictionary).get("skin", "message")) if first is Dictionary else "message"
