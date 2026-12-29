## Studio's message box (feature 27): the engine's, drawn with Studio's
## font, windowskins and arrow, placed as Studio places it. Its look comes
## from the `look` config (`WgStudioLookConfig`).
class_name WgStudioMessageBox
extends WgMessageBox

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Arrow := preload("res://addons/wildgrass/studio/look/studio_pause_arrow.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Pace := preload("res://addons/wildgrass/studio/look/studio_choice_pace.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _Kit := preload("res://addons/wildgrass/studio/look/studio_message_kit.gd")
const _BigText := preload("res://addons/wildgrass/studio/look/studio_big_text.gd")
## Studio's arrow: its top left this far from the frame's bottom right.
const ARROW_FROM_CORNER := Vector2(13, 16)
## The cursor's alpha pulses over this many frames of 60.
const PULSE_FRAMES := 128.0
## A disabled choice's color: Studio's color 7.
const DISABLED_COLOR := Color("606060")
## Studio's number (`numin_bg`), cut as the reference cuts it: its left
## end, a place, the separator between two places, its right end.
const NUMBER_LEFT := Rect2(0, 0, 33, 44)
const NUMBER_PLACE := Rect2(33, 0, 24, 44)
const NUMBER_SEPARATOR := Rect2(57, 0, 6, 44)
const NUMBER_RIGHT := Rect2(83, 0, 10, 44)
## The number's cost, when it has one: its part after the right end, the
## amount 2 pixels in.
const NUMBER_COST := Rect2(94, 0, 68, 44)
const COST_PADDING := 2
## The money's window: its contents' size, as the reference's, and its
## two lines' width.
const MONEY_LINES := Vector2(48, 32)
const MONEY_WIDTH := 44
## A place's figure: Studio's color 1 for the place chosen, 0 the others.
const CHOSEN_COLOR := 1
const PLACE_COLOR := 0
## A disabled choice's words in a message kit: its colour, fainter.
const DISABLED_ALPHA := 0.45
## How much lower than a line's text the reference draws big text.
const BIG_DROP := 4
## A choice ending in a price (`50 Coins: 1000$`, `$500`): its words, then
## the price, written apart at its right end, as the reference's.
const PRICE := "^(.+)[ \u00a0](\\$[0-9]+|[0-9]+\\$)$"

## The choices' indent and their model's height, without a message kit.
const CHOICES_INDENT := 12
const CHOICE_HEIGHT := 16

## The selector around the chosen choice, in a message kit's frame.
@export var choice_selector: NodePath = ^"Selector"

var look: WgStudioLookConfig
## The message kit of the frame in use; null: drawn as Studio's.
var _kit: _Kit
var _pulse := 0.0
var _pace := _Pace.new()
var _price := RegEx.create_from_string(PRICE)
var _big := _BigText.new()
## Writes the number's figures as Studio's screens write a text.
var _parts: _Frame
## The number's places, the highest first.
var _places: Array[Label] = []


## Builds Studio's look as the game starts (foundation: Screens): the box's
## theme, fonts and frames, its arrow and its cursor.
static func _prepare(services: WgServices) -> void:
	var look := _Look.config_of(services.config)
	_Look.message_theme(look)
	_Kit.prepare(look)
	_Look.skin(look, "pause2")
	_Look.skin(look, "cursor")
	_Look.picture(look, look.interface_folder, "numin_bg")


## Dressed once the dialogue opens it: its look is the dialogue's config's.
func _on_open(args: Dictionary) -> void:
	super._on_open(args)
	look = _Look.config_of(services.config)
	if _parts == null or _parts.look != look:
		_parts = _Frame.new(look, services.texts)
	theme = _Look.message_theme(look)
	margin = look.border
	beside_gap = look.border
	inset_gap = look.border
	_kit = _Kit.of(look, _first_skin()) as _Kit
	_size_frame(_first_skin())
	var arrow := get_node_or_null(waiting) as _Arrow
	if arrow != null:
		arrow.show_sheet(_arrow_sheet())
	var cursor := get_node_or_null(choice_cursor) as TextureRect
	if cursor != null:
		cursor.texture = _Look.skin(look, "cursor")
	if _text != null and _big not in _text.custom_effects:
		_text.install_effect(_big)
	_place_lines()
	_make_money_lines()
	# Studio's shadow on the message and the speaker's name.
	for written: Control in [_text, _speaker_name]:
		if written != null and written.get_node_or_null(^"Shadow10") == null:
			_Look.add_shadow(written, look)


func _process(delta: float) -> void:
	super._process(delta)
	for written: Control in [_text, _speaker_name]:
		if written != null:
			_Look.follow_shadow(written)
	# Its button laid out or scrolled since: the selector stays around it.
	if _kit != null and state == State.CHOOSING:
		_point_at(_selected)
	var cursor := get_node_or_null(choice_cursor) as CanvasItem
	if cursor != null and cursor.visible:
		_pulse = fmod(_pulse + delta * 60.0, PULSE_FRAMES)
		cursor.modulate.a = cursor_alpha(_pulse) / 255.0


## As the engine's, the text in Studio's font 1's size (`\^`, written
## `[font_size=26]` by the importer) marked as big text, drawn where the
## reference draws it, its lines as high as the others: the reference
## writes every line of a message a line apart, big or not. Bold and
## italics change the font: the spacing taken again inside them. Each text
## between two tags as wide as the reference makes it (step 26).
func show_message(
	message: String, options: Dictionary, answers: Array[Dictionary] = [], asked: Dictionary = {}
) -> void:
	var id := str(options.get("font", ""))
	var big := _big_size()
	var spacing := _big_spacing(id, big) if big > 0 else Vector2i.ZERO
	if look != null:
		message = _Text.spaced_as_marked(
			message, _message_font(id), _Look.font_size(look, "0"), spacing
		)
	if big > 0:
		var opening := "[font_size=%d]" % big
		var at := message.find(opening)
		var closing := message.find("[/font_size]", at)
		if at >= 0 and closing >= 0:
			var low := "[font top_spacing=%d bottom_spacing=%d]" % [spacing.x, spacing.y]
			var inside := message.substr(at + opening.length(), closing - at - opening.length())
			for style: String in ["b", "i"]:
				inside = inside.replace("[%s]" % style, "[%s]%s" % [style, low])
				inside = inside.replace("[/%s]" % style, "[/font][/%s]" % style)
			message = (
				message.left(at)
				+ low
				+ opening
				+ "[studio_big]"
				+ inside
				+ "[/studio_big][/font_size][/font]"
				+ message.substr(closing + "[/font_size]".length())
			)
	var picked := _Kit.of(look, _skin_of(options)) as _Kit if look != null else null
	if picked != null:
		message = picked.recolored(message)
	super.show_message(message, options, answers, asked)


## As the engine's; the choices' rest goes by too.
func advance(delta: float) -> void:
	super.advance(delta)
	_pace.advance(delta)


## The message's lines where the reference writes them: a line's text placed
## in its box as any of its texts (step 4), lower than Godot's line by the
## difference; the text keeps its height, so the lines that fit stay two.
func _place_lines() -> void:
	var margins := _text.get_parent() as MarginContainer if _text != null else null
	if margins == null or _Look.font(look, "0") == null:
		return
	# The text's own font, its variation's (`font`) or font 0, at font 0's size.
	var used := _text.get_theme_font(&"normal_font")
	var size := _Look.font_size(look, "0")
	var rise := int(
		_Frame.text_top(0, _Look.line_height(look, "0"), size, roundi(used.get_ascent(size)))
	)
	# A kit's builder says where its text starts.
	var top := rise if _kit == null else 0
	margins.add_theme_constant_override(&"margin_top", top)
	margins.add_theme_constant_override(&"margin_bottom", -top)
	# Big text: its box a line high, its letters BIG_DROP lower (step 20);
	# its line as high as the text's, its baseline the text's (step 24).
	var big := _big_size()
	if big > 0:
		var high := roundi(used.get_ascent(big))
		_big.drop = (
			_Frame.text_top(BIG_DROP, _Look.line_height(look, "0"), big, high)
			- rise
			+ high
			- roundi(used.get_ascent(size))
		)


## Studio's font 1's size, its big text's; 0 without that font.
func _big_size() -> int:
	return _Look.font_size(look, "1") if look != null and look.fonts.has("1") else 0


## The spacing above and below that brings big text's line, at `big` in a
## message in font `id` (font 0 if the look has none), back to the text's
## height: what it is taller by, taken off.
func _big_spacing(id: String, big: int) -> Vector2i:
	var size := _Look.font_size(look, "0")
	var used := _message_font(id)
	if used == null:
		return Vector2i.ZERO
	return Vector2i(
		roundi(used.get_ascent(size)) - roundi(used.get_ascent(big)),
		roundi(used.get_descent(size)) - roundi(used.get_descent(big))
	)


## A message's font: font `id`'s file at font 0's size, font 0 if the look
## has none; null without a font.
func _message_font(id: String) -> FontFile:
	var used := _Look.font_at(look, id, _Look.font_size(look, "0")) if not id.is_empty() else null
	return used if used != null else _Look.font(look, "0")


## The cursor's alpha `frames` into its pulse: 255 to 127 and back.
static func cursor_alpha(frames: float) -> float:
	var v := int(frames) % int(PULSE_FRAMES)
	return 255.0 - 2.0 * v if v <= 64 else 128.0 + 2.0 * (v - 64)


## As the engine's, then the speaker's window against the frame's left
## corner, the arrow where Studio draws it, and the portraits given an `x`
## standing on the screen's bottom, their middle at `x`, as the reference's
## faces (behind the box: the portrait node comes first). A skin no frame
## names (a script's `m_21`) is cut for its windows as the frames' are.
func _arrange(place: String) -> void:
	# No frame picked: Studio's first, its default.
	if _frame.theme_type_variation == &"" and not look.frames.is_empty():
		_frame.theme_type_variation = StringName("MessageFrame_" + _first_skin())
	var skin := String(_frame.theme_type_variation).trim_prefix("MessageFrame_")
	_kit = _Kit.of(look, skin) as _Kit
	_size_frame(skin)
	_dress_window(_frame, "MessageFrame_")
	_dress_window(_speaker, "MessageSpeaker_")
	_dress_kit()
	_place_lines()
	super._arrange(place)
	if _kit != null:
		_frame.offset_left = _kit.side
		_frame.offset_right = -_kit.side
	var area := _frame.get_rect()
	var below := place == "top"
	if _speaker != null and _speaker.visible:
		var gap := _kit.gap if _kit != null else int(margin)
		_speaker.position = Vector2(
			area.position.x, area.end.y + gap if below else area.position.y - _speaker.size.y - gap
		)
	if _waiting is Control:
		(_waiting as Control).position = (
			area.end - (_kit.arrow if _kit != null else ARROW_FROM_CORNER)
		)
	for shown: TextureRect in _portraits:
		if shown.visible and shown.has_meta(&"x"):
			shown.size = shown.texture.get_size()
			shown.position = Vector2(
				portrait_middle(shown) - floorf(shown.size.x / 2.0), size.y - shown.size.y
			)
	if _choices != null:
		_choices.theme_type_variation = StringName(
			"StudioChoices_" + String(_frame.theme_type_variation).trim_prefix("MessageFrame_")
		)
		_dress_window(_choices, "StudioChoices_")


## The frame's height for its skin: its margins and the message's lines.
func _size_frame(skin: String) -> void:
	if _frame == null:
		return
	var box: StyleBox = _kit.window() if _kit != null else null
	var builder := _Look.builder_of(skin, look.builders)
	_frame_height = (
		(
			box.content_margin_top + box.content_margin_bottom
			if box != null
			else builder[5] + builder[7]
		)
		+ _Look.line_height(look, "0") * look.message_lines
	)
	_frame.custom_minimum_size.y = _frame_height


## The frame in use: a message's own style, else the look's first.
func _skin_of(options: Dictionary) -> String:
	var style := str(options.get("style", ""))
	return style if not style.is_empty() else _first_skin()


func _arrow_sheet() -> Texture2D:
	return _kit.picture("arrow") if _kit != null else _Look.skin(look, "pause2")


## The box in its frame's message kit, or back to Studio's: its gaps, its
## texts' colours, the name's plate, the arrow, the choices' model and what
## points at the one chosen.
func _dress_kit() -> void:
	margin = _kit.edge if _kit != null else look.border
	beside_gap = _kit.gap if _kit != null else look.border
	if _kit != null:
		_kit.write(_text, _kit.text_color, _kit.text_shadow)
	else:
		_Kit.restore(_text)
	_dress_name()
	var arrow := _waiting as _Arrow
	if arrow != null:
		if arrow.sheet() != _arrow_sheet():
			arrow.show_sheet(_arrow_sheet())
		arrow.size = arrow.texture.get_size() if arrow.texture != null else Vector2.ZERO
	_dress_choices()


## The speaker's window: the plate of its own frame's kit, whatever the
## message's frame; Studio's window without one.
func _dress_name() -> void:
	if _speaker == null or _speaker_name == null:
		return
	var kit := _Kit.of(look, _name_skin()) as _Kit
	var plated := kit != null
	_speaker.custom_minimum_size.x = kit.name_width if plated else 0
	_speaker_name.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER if plated else HORIZONTAL_ALIGNMENT_LEFT
	)
	# A line is higher than its font: a plate's builder says where it starts.
	_speaker_name.vertical_alignment = (
		VERTICAL_ALIGNMENT_TOP if plated else VERTICAL_ALIGNMENT_CENTER
	)
	var given: Variant = _options.get("speaker_color")
	if not plated:
		_Kit.restore(_speaker_name)
		if given != null:
			_speaker_name.add_theme_color_override(&"font_color", given)
		return
	var plate := kit.window("name")
	if plate != null:
		_speaker.add_theme_stylebox_override(&"panel", plate)
	kit.write(
		_speaker_name, kit.plate_color(given) if given is Color else kit.name_color, kit.name_shadow
	)


## The frame of the speaker's window (MSG-091): the message's or the
## config's `speaker_style`, else the player's; the look's first while none
## is picked.
func _name_skin() -> String:
	for field: String in ["speaker_style", "picked_style"]:
		var given := str(_options.get(field, ""))
		if not given.is_empty():
			return given
	return _first_skin()


## The choices' model, their list and what points at the one chosen.
func _dress_choices() -> void:
	var selector := get_node_or_null(choice_selector) as NinePatchRect
	var pointer := get_node_or_null(choice_cursor) as Control
	_cursor = selector if _kit != null else pointer
	if selector != null and _kit != null:
		selector.texture = _kit.picture("selector")
		if selector.texture != null:
			var half := floori((selector.texture.get_width() - 1) / 2.0)
			for at: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				selector.set_patch_margin(at, half)
	if _model == null:
		return
	if _kit != null:
		_kit.dress_button(_model)
	else:
		_Kit.undress_button(_model, Vector2(0, CHOICE_HEIGHT))
	var list := _choice_list as BoxContainer
	if list != null:
		list.vertical = true
		list.add_theme_constant_override(&"separation", _kit.button_gap if _kit != null else 0)
	var indent := _choice_list.get_parent() as MarginContainer
	if indent != null:
		indent.add_theme_constant_override(&"margin_left", 0 if _kit != null else CHOICES_INDENT)


## `node`'s window in the skin its variation names after `prefix`, when the
## theme has none: cut as the theme's are; the theme's own otherwise.
func _dress_window(node: Control, prefix: String) -> void:
	if node == null:
		return
	node.remove_theme_stylebox_override(&"panel")
	var variation := String(node.theme_type_variation)
	if not variation.begins_with(prefix):
		return
	var kit := _Kit.of(look, variation.trim_prefix(prefix)) as _Kit
	if kit != null:
		var part := "name" if prefix == "MessageSpeaker_" else ""
		# Its choices are buttons of their own, without a window around.
		var drawn: StyleBox = (
			StyleBoxEmpty.new() if prefix == "StudioChoices_" else kit.window(part)
		)
		if drawn != null:
			node.add_theme_stylebox_override(&"panel", drawn)
		return
	if theme.has_stylebox(&"panel", variation):
		return
	var made := _Look.window(look, variation.trim_prefix(prefix), prefix != "MessageFrame_")
	if made != null:
		node.add_theme_stylebox_override(&"panel", made)


## As the engine's, the text's shadows beside the picture too.
func _show_inset(picture: Texture2D) -> void:
	super._show_inset(picture)
	if _text == null:
		return
	for copy: Node in _text.get_children():
		if not copy is RichTextLabel:
			continue
		if _text.has_theme_stylebox_override(&"normal"):
			(copy as Control).add_theme_stylebox_override(
				&"normal", _text.get_theme_stylebox(&"normal")
			)
		else:
			(copy as Control).remove_theme_stylebox_override(&"normal")


## At the frame's top left, inside its builder's margins, as the reference
## draws a city's picture: the text, raised to Studio's line, does not move it.
func _place_inset() -> void:
	var panel := _frame.get_theme_stylebox(&"panel")
	_inset.position = (
		_frame.position + Vector2(panel.get_margin(SIDE_LEFT), panel.get_margin(SIDE_TOP))
	)


## As the engine's, up and down resting `_Pace.REST` after each move, as
## the reference's window of choices: a key pressed again sooner moves
## nothing, taken quietly; held, it goes again every `REST` from the first
## move. Confirm and cancel are taken meanwhile. No first wait: the
## reference waits only for a screen's choices.
func _on_choice_input(event: InputEvent) -> bool:
	if _in_row():
		for key: String in ["left", "right"]:
			if dialogue.is_action(event, key):
				if _pace.take_move(event.has_meta(&"repeat")):
					var step := -1 if key == "left" else 1
					_select(posmod(_selected + step, _answers.size()))
				else:
					take_quietly()
				return true
	if (
		(dialogue.is_action(event, "up") or dialogue.is_action(event, "down"))
		and not _pace.take_move(event.has_meta(&"repeat"))
	):
		take_quietly()
		return true
	return super._on_choice_input(event)


## True while the choices stand side by side.
func _in_row() -> bool:
	var list := _choice_list as BoxContainer
	return _kit != null and list != null and not list.vertical


## Up and down held while choosing go again every `_Pace.REST`, as the
## reference's window of choices.
func _repeat_pace(key: String) -> Vector2:
	return _Pace.pace(key) if state == State.CHOOSING else super._repeat_pace(key)


## As the engine's, each choice then written by a `Label` of its own over
## its button, in the colour its words give: Studio's choices have their
## shadow, which a `Button` does not draw.
func _open_choices() -> void:
	super._open_choices()
	_pace.start()
	for button in _buttons:
		# The colour its words give, the button's until now.
		var given := button.has_theme_color_override(&"font_color")
		var color := button.get_theme_color(&"font_color") if given else Color.TRANSPARENT
		if given and _kit != null:
			color = _kit.plate_color(color)
		# The button draws neither its text nor that text's shadow, which
		# would show under a price written apart.
		for state: StringName in (
			_MessageTags.CHOICE_COLORS + [&"font_disabled_color", &"font_shadow_color"]
		):
			button.add_theme_color_override(state, Color.TRANSPARENT)
		var written := Label.new()
		written.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		written.text = button.text
		written.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		written.set_anchors_preset(Control.PRESET_FULL_RECT)
		written.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if button.disabled:
			written.add_theme_color_override(&"font_color", DISABLED_COLOR)
		elif given:
			written.add_theme_color_override(&"font_color", color)
		button.add_child(written)
		# Its price taken out first: its shadow then copies its words alone.
		_write_price(button, written)
		_Look.add_shadow(written, look)
		if _kit != null:
			_write_in_kit(button, written, color if given else _kit.button_color)
	if _kit != null and not _buttons.is_empty():
		_lay_out_choices()


## A choice's words in its kit's button: inside its margins, centred, or
## left with a price at its right.
func _write_in_kit(button: Button, written: Label, color: Color) -> void:
	var price := button.get_node_or_null(^"Price") as Label
	# In a list of prices, every choice's words at the left.
	var priced := _buttons.any(func(each: Button) -> bool: return _price.search(each.text) != null)
	if not priced:
		written.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := _kit.window("button")
	for label: Label in [written, price]:
		if label == null:
			continue
		var used := color if label == written else _kit.button_color
		if button.disabled:
			used.a = DISABLED_ALPHA
		_kit.write(label, used, _kit.button_shadow)
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		if box != null:
			label.offset_top = box.content_margin_top
			label.offset_bottom = -box.content_margin_bottom
			if priced:
				label.offset_left = box.content_margin_left
				label.offset_right = -box.content_margin_right
	if price != null and box != null:
		button.custom_minimum_size.x += box.content_margin_left + box.content_margin_right


## The kit's buttons as wide as the widest, side by side at the frame's
## right when they are few and fit beside the name's plate, else a column.
func _lay_out_choices() -> void:
	var widest := 0.0
	for button in _buttons:
		widest = maxf(widest, button.get_combined_minimum_size().x)
	for button in _buttons:
		button.custom_minimum_size.x = widest
	var list := _choice_list as BoxContainer
	var count := _buttons.size()
	var room := size.x - 2.0 * _kit.side - _kit.button_inset
	if _speaker != null and _speaker.visible:
		room -= _speaker.size.x + _kit.gap
	if list != null:
		list.vertical = (
			count > _kit.button_row or widest * count + _kit.button_gap * (count - 1) > room
		)
	if arrange:
		_Choices.place(self)
		_choices.position.x -= _kit.button_inset


## As the engine's; in a message kit, its selector around the choice.
func _point_at(index: int) -> void:
	if _kit == null:
		super._point_at(index)
		return
	if _cursor == null or index != _selected or index >= _buttons.size():
		return
	var around := _buttons[index].get_global_rect().grow(_kit.selector_reach)
	_cursor.global_position = around.position
	_cursor.size = around.size
	_cursor.show()


## A choice ending in a price (`PRICE`): its words left, the price right in
## the text's own colour (a choice's colour is not the price's), the button
## as wide as both and two lines' height between, as the reference's.
func _write_price(button: Button, written: Label) -> void:
	var found := _price.search(written.text)
	if found == null:
		return
	written.text = found.get_string(1)
	var price := Label.new()
	price.name = &"Price"
	price.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	price.text = found.get_string(2)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price.set_anchors_preset(Control.PRESET_FULL_RECT)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if button.disabled:
		price.add_theme_color_override(&"font_color", DISABLED_COLOR)
	button.add_child(price)
	_Look.add_shadow(price, look)
	var font := written.get_theme_font(&"font")
	var size := written.get_theme_font_size(&"font_size")
	var wide := (
		font.get_string_size(written.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		+ font.get_string_size(price.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		+ 2.0 * font.get_height(size)
	)
	button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, wide)


## The skin of Studio's first frame, its default; `message` without any.
func _first_skin() -> String:
	return _Look.first_skin(look)


## The number as the reference draws it: `numin_bg`'s left end, a place
## per digit with a separator between two, its right end; each figure
## centred in its place, the chosen one in color 1, no figure before the
## number's first.
func _show_number() -> void:
	if _places.size() != _entry.digits or _options.has("cost") != (_cost_amount != null):
		_build_number(_entry.digits)
	var shown := _entry.places(" ")
	for index in _places.size():
		var figure := _places[index]
		figure.text = shown[index]
		# Centred again by its ink.
		_Look.follow_shadow(figure)
		_parts.set_color(
			_places[index],
			CHOSEN_COLOR if _entry.by_digit and index == _entry.chosen() else PLACE_COLOR
		)


## Against the screen's right edge, where the reference puts it: 2 pixels
## above the frame, below it when the box is at the top.
func _place_number() -> void:
	var area := _frame.get_rect()
	_number.position = Vector2(
		size.x - _number.size.x,
		(
			area.end.y + look.border
			if str(_options.get("place", "bottom")) == "top"
			else area.position.y - _number.size.y - look.border
		)
	)


## The number's pictures and places for `digits` places, those of the last
## number freed.
func _build_number(digits: int) -> void:
	for child: Node in _number.get_children():
		_number.remove_child(child)
		child.queue_free()
	_places.clear()
	var sheet := _Look.picture(look, look.interface_folder, "numin_bg")
	var x := _number_part(sheet, NUMBER_LEFT, 0.0)
	for index in digits:
		if index > 0:
			x = _number_part(sheet, NUMBER_SEPARATOR, x)
		var place := x
		x = _number_part(sheet, NUMBER_PLACE, x)
		_places.append(
			_parts.label(
				_number,
				Vector2(place, 0),
				int(NUMBER_PLACE.size.x),
				HORIZONTAL_ALIGNMENT_CENTER,
				PLACE_COLOR,
				"0",
				false,
				int(NUMBER_PLACE.size.y)
			)
		)
	x = _number_part(sheet, NUMBER_RIGHT, x)
	_cost_amount = null
	if _options.has("cost"):
		var cost := x
		x = _number_part(sheet, NUMBER_COST, x)
		_cost_amount = _parts.label(
			_number,
			Vector2(cost + COST_PADDING, 0),
			int(NUMBER_COST.size.x),
			HORIZONTAL_ALIGNMENT_LEFT,
			PLACE_COLOR,
			"0",
			false,
			int(NUMBER_COST.size.y)
		)
	_number.size = Vector2(x, NUMBER_PLACE.size.y)


## The cost in its part of the number, as the reference writes it: the
## money's words (11:9) of the number × the cost.
func _show_cost() -> void:
	if _cost_amount != null:
		var amount: int = _entry.value * int(_options["cost"])
		var words := str(_options.get("cost_text", money_amount_text))
		_cost_amount.text = services.texts.label(words, {"money": amount})
		_Look.follow_shadow(_cost_amount)
	if arrange:
		_place_number()


## Part `part` of `sheet` at `x` in the number; returns where the next goes.
func _number_part(sheet: Texture2D, part: Rect2, x: float) -> float:
	var drawn := TextureRect.new()
	drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawn.stretch_mode = TextureRect.STRETCH_KEEP
	if sheet != null:
		var cut := AtlasTexture.new()
		cut.atlas = sheet
		cut.region = part
		drawn.texture = cut
	drawn.size = part.size
	drawn.position = Vector2(x, 0)
	_number.add_child(drawn)
	return x + part.size.x


## The money's two lines as the reference writes them, made once: its
## title at the top, the amount below it, each 44 wide.
func _make_money_lines() -> void:
	var lines := get_node_or_null(^"Money/Lines") as Control
	if lines == null or _money_title != null:
		return
	lines.custom_minimum_size = MONEY_LINES
	_money_title = _parts.label(lines, Vector2.ZERO, MONEY_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, 0)
	_money_amount = _parts.label(
		lines, Vector2(0, _Frame.LINE), MONEY_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, 0
	)


## As the engine's, each line's shadow on its new words; the amount
## right-aligned as the reference aligns it: its ink ends at the line's
## right edge.
func _show_money(shown: bool) -> void:
	super._show_money(shown)
	if _money_amount != null:
		_money_amount.position.x = MONEY_WIDTH - _Text.width_of(look, _money_amount.text)
	for written: Label in [_money_title, _money_amount]:
		if written != null:
			_Look.follow_shadow(written)
