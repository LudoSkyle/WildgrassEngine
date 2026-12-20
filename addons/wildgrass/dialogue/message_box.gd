## The box messages are written in, letter by letter, page by page. The
## engine's scene uses Godot's default theme; a game inherits it, restyles it,
## and points `wildgrass/screens/message_box` to its own.
class_name WgMessageBox
extends WgScreen

enum State { IDLE, WRITING, WAITING_KEY, PAGE_WRITTEN, SCROLLING, WRITTEN, HELD, CHOOSING, NUMBER }

const _Dress := preload("res://addons/wildgrass/dialogue/message_dress.gd")
const _MessageTags := preload("res://addons/wildgrass/dialogue/message_tags.gd")
const _MessagePointer := preload("res://addons/wildgrass/dialogue/message_pointer.gd")
const _NumberEntry := preload("res://addons/wildgrass/dialogue/number_entry.gd")
const _Pictures := preload("res://addons/wildgrass/dialogue/message_pictures.gd")

@export_group("Nodes")
## The box's frame; `style` sets its `theme_type_variation`.
@export var frame: NodePath = ^"Frame"
## The `RichTextLabel` the text is written in.
@export var text: NodePath = ^"Frame/Margin/Text"
## Shown with the speaker's name; optional. `speaker_style` sets its
## `theme_type_variation`, the scene's own without.
@export var speaker: NodePath = ^"Speaker"
## The `Label` of the speaker's name.
@export var speaker_name: NodePath = ^"Speaker/Name"
## A `TextureRect` showing the portrait; optional. More portraits are shown
## in copies of it, after it.
@export var portrait: NodePath = ^"Portrait"
## Shown while a written page waits for the key; optional.
@export var waiting: NodePath = ^"Waiting"
## A `TextureRect` showing the `inset` option's picture inside the frame,
## the text beside it; optional.
@export var inset: NodePath = ^"Inset"
## The choices of a question, shown and placed as one: a container holding
## one Button as a model, at any depth (a frame around a column); the
## choices go beside the model. Optional.
@export var choices: NodePath = ^"Choices"
## Shown at the left of the selected choice, as games point at it; optional.
@export var choice_cursor: NodePath = ^"Choices/Cursor"
## Shown with the number asked by `ask_number()`; optional.
@export var number: NodePath = ^"Number"
## The `Label` of that number, entered whole.
@export var number_value: NodePath = ^"Number/Value"
## A row holding one `Label`, the model of a place, for a number entered a
## digit at a time; optional.
@export var number_digits: NodePath = ^"Number/Digits"
## The number's cost, shown at its right when `ask_number()` gives a
## `cost`, and its `Label`, written as `money_amount_text`; optional.
@export var number_cost: NodePath = ^"Cost"
@export var number_cost_amount: NodePath = ^"Cost/Amount"
## The player's money, shown beside the box when a message asks it
## (`money`, `[money]`); optional.
@export var money: NodePath = ^"Money"
## Its words: the `Label` of its title and of the amount; optional.
@export var money_title: NodePath = ^"Money/Lines/Title"
@export var money_amount: NodePath = ^"Money/Lines/Amount"
@export_group("Words")
## The money's title, and its amount (`{money}`).
@export var money_title_text := "wg.money.title"
@export var money_amount_text := "wg.money.amount"
@export_group("")
## Places the frame by `place`, and the speaker, portrait and marker around
## it. Off: the scene's own layout is kept.
@export var arrange := true
## Gap between the frame and the edge of the screen, in game pixels.
@export var margin := 4.0
## Gap between the frame and the choices or the number shown beside it, in
## game pixels.
@export var beside_gap := 0.0
## Gap between the `inset` picture and the text beside it, in game pixels.
@export var inset_gap := 4.0
## The number `ask_number()` asks entered a digit at a time, as Studio's:
## left and right choose a place, up and down change it, the number held
## within its range.
@export var number_by_digit := false
## The colour of the place chosen, a digit at a time.
@export var chosen_digit_color := Color(1.0, 0.8, 0.25)
## Seconds the text and the windows beside the frame (the speaker's, the
## portrait) take to appear once a conversation opens the box; the frame
## shows at once. 0: at once.
@export var fade_in := 0.0
## Seconds the whole box takes to go once a conversation ends, the screen
## open meanwhile (the player waits); a message said meanwhile brings it
## back at once. 0: at once.
@export var fade_out := 0.0

## The dialogue service that opened the box.
var dialogue: WgDialogueService
var state := State.IDLE

var _frame: Control
var _text: RichTextLabel
var _speaker: Control
var _inset: TextureRect
## The text's style its scene gives, or null: the theme's.
var _text_style: StyleBox
## The speaker's variation in the scene: its frame when no style is given.
var _speaker_variation := &""
var _text_variation := &""
var _number: Control
var _number_value: Label
var _number_digits: Container
var _cost: Control
var _cost_amount: Label
var _money: Control
var _money_title: Label
var _money_amount: Label
## `{"min", "max", "default"}` while a number is asked.
var _range: Dictionary = {}
## The number asked, as the keys move it.
var _entry := _NumberEntry.new()
var _speaker_name: Label
var _portrait: TextureRect
## The `portrait` node, then its copies.
var _portraits: Array[TextureRect] = []
var _waiting: CanvasItem
var _frame_height := 0.0
var _options: Dictionary = {}
var _choices: Control
## Where the choices go: the model's parent.
var _choice_list: Control
var _cursor: Control
var _model: Button
var _buttons: Array[Button] = []
## Each `{"text", "disabled"}`.
var _answers: Array[Dictionary] = []
var _selected := 0
var _first_shown := 0
## Choices shown at once.
var _room := 1
## Each `{"at": character, "name", "value"}`, in order.
var _tags: Array[Dictionary] = []
var _tag_index := 0
## Characters where `[page]` starts a page.
var _breaks: Array[int] = []
## The pictures written in the message's text, kept while it shows.
var _hung: Array[Texture2D] = []
var _total := 0
var _lines := 0
var _shown := 0
var _carry := 0.0
var _pause := 0.0
var _speed := 1.0
## Letters a second `[speed=60/s]` asks for, whatever the player's pace; 0: none.
var _letters := 0.0
var _blocked := false
## True until a signal given to `hold_until()` comes: the key finishes
## writing, nothing more.
var _held := false
## Set when a tag changes how fast writing goes, so the time left is counted again.
var _retimed := false
var _auto_left := 0.0
var _top := 0
var _bottom := 0
var _page_end := 0
var _scroll_target := 0.0
var _scroll_position := 0.0
## Seconds left of the fade in, and of the fade out.
var _appearing := 0.0
var _going := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = get_node_or_null(frame) as Control
	_text = get_node_or_null(text) as RichTextLabel
	_speaker = get_node_or_null(speaker) as Control
	if _speaker != null:
		_speaker_variation = _speaker.theme_type_variation
	_speaker_name = get_node_or_null(speaker_name) as Label
	_portrait = get_node_or_null(portrait) as TextureRect
	if _portrait != null:
		_portraits = [_portrait]
	_waiting = get_node_or_null(waiting) as CanvasItem
	_inset = get_node_or_null(inset) as TextureRect
	_choices = get_node_or_null(choices) as Control
	_number = get_node_or_null(number) as Control
	_number_value = get_node_or_null(number_value) as Label
	_number_digits = get_node_or_null(number_digits) as Container
	_cost = get_node_or_null(number_cost) as Control
	_cost_amount = get_node_or_null(number_cost_amount) as Label
	_money = get_node_or_null(money) as Control
	_money_title = get_node_or_null(money_title) as Label
	_money_amount = get_node_or_null(money_amount) as Label
	if _number != null:
		_number.hide()
	if _cost != null:
		_cost.hide()
	if _choices != null:
		_model = _first_button(_choices)
		if _model != null:
			_choice_list = _model.get_parent() as Control
			# Kept hidden in the box, out of the list: freed with it, the box
			# kept between conversations holds no node out of the tree.
			_choice_list.remove_child(_model)
			_model.hide()
			add_child(_model)
		_cursor = get_node_or_null(choice_cursor) as Control
		if _cursor != null:
			_cursor.hide()
		_choices.hide()
	if _frame == null or _text == null:
		push_error("%s: a message box needs a frame and a RichTextLabel" % name)
		return
	_frame_height = _frame.size.y
	_MessagePointer.listen(self, _frame, _number)
	_text_variation = _text.theme_type_variation
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	if _text.has_theme_stylebox_override(&"normal"):
		_text_style = _text.get_theme_stylebox(&"normal")
	for optional: CanvasItem in [_speaker, _portrait, _waiting]:
		if optional != null:
			optional.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_model) and _model.get_parent() == null:
		_model.free()


func _on_open(_args: Dictionary) -> void:
	dialogue = services.dialogue
	_appearing = fade_in
	_show_faded(0.0 if fade_in > 0.0 else 1.0)


func _process(delta: float) -> void:
	advance(delta)


## Starts writing `message`, with the options of `say()`. `answers`, each
## `{"text", "disabled"}`, are shown once it is written: a question. Texts come
## translated and formatted.
func show_message(
	message: String, options: Dictionary, answers: Array[Dictionary] = [], asked: Dictionary = {}
) -> void:
	if _text == null:
		dialogue._message_done(
			(
				null
				if not asked.is_empty()
				else (int(options.get("cancel", -1)) if not answers.is_empty() else 0)
			)
		)
		return
	_options = options
	_answers = answers
	_range = asked
	# Said while the box was going, or opened again after one closed
	# while going: drawn at once.
	_going = 0.0
	modulate.a = 1.0
	_close_choices()
	if _number != null:
		_number.hide()
	if _cost != null:
		_cost.hide()
	_dress()
	message = _Pictures.hang(message, services.paths if services != null else null, _hung)
	var split := _MessageTags.split(message, dialogue.tag_names(), _MessageTags.effect_tags(_text))
	for tag_name: String in split["unknown"]:
		dialogue.log.warn(&"dialogue", 'unknown tag [%s] in "%s"' % [tag_name, message])
	_tags.clear()
	_breaks.clear()
	var counter := RichTextLabel.new()
	counter.bbcode_enabled = true
	counter.custom_effects = _text.custom_effects
	for tag: Dictionary in split["tags"]:
		counter.text = (split["text"] as String).left(tag["index"])
		var at := counter.get_total_character_count()
		_tags.append({"at": at, "name": tag["name"], "value": tag["value"]})
		if tag["name"] == "page" and at > 0:
			_breaks.append(at)
	counter.free()
	_text.text = split["text"]
	_total = _text.get_total_character_count()
	_lines = 0 if _total == 0 else _text.get_character_line(_total - 1) + 1
	# Blank lines below the text, so that its last line can scroll to the top.
	_text.text = split["text"] + "\n".repeat(_padding())
	_tag_index = 0
	_shown = 0
	_carry = 0.0
	_pause = 0.0
	_speed = 1.0
	_letters = 0.0
	_blocked = false
	_top = 0
	_show_waiting(false)
	_open_window()
	state = State.WRITING
	dialogue.page_shown.emit()
	_write(0.0)


## Moves writing on by `delta` seconds, and the fades.
func advance(delta: float) -> void:
	_fade(delta)
	match state:
		State.WRITING:
			_write(delta)
		State.SCROLLING:
			_scroll(delta)
		State.WRITTEN:
			if _options.get("skip", false):
				# Goes on as the key would, without it: a hold asked on the way
				# (a jingle) is the message's own and goes with it.
				_held = false
				_end()
			elif _auto_left > 0.0:
				_auto_left -= delta
				if _auto_left <= 0.0:
					_end()


## Keeps the message from going on until `done` comes: the key may still
## finish writing it, the marker shown only once it may go on. A box going
## away (`fade_out`) holds nothing, as a closed one: its conversation is over.
func hold_until(done: Signal) -> void:
	if _going > 0.0:
		return
	_held = true
	done.connect(_on_hold_done, CONNECT_ONE_SHOT)


## The confirm action, or a click on the box. True if it did something:
## writing finished or the message gone on; false while nothing may (the
## message held, locked, or waiting for a tag).
func confirm() -> bool:
	if _held and state != State.WRITING:
		return false
	match state:
		State.WRITING:
			if _blocked:
				return false
			_carry = 0.0
			_pause = 0.0
			_run(_total, true)
		State.WAITING_KEY:
			_show_waiting(false)
			state = State.WRITING
			dialogue.advanced.emit()
			_write(0.0)
		State.PAGE_WRITTEN:
			_show_waiting(false)
			dialogue.advanced.emit()
			_next_page()
		State.WRITTEN:
			if _options.get("locked", false):
				return false
			dialogue.advanced.emit()
			_end()
		_:
			return false
	return true


## Closes the box once it has faded away (`fade_out`); at once without.
func fade_away() -> void:
	if fade_out <= 0.0:
		close()
		return
	_going = fade_out


## The text as the player sees it: the characters written, on the lines shown.
func shown_text() -> String:
	if _text == null or _lines == 0:
		return ""
	var from := _text.get_line_range(_top).x
	return _text.get_parsed_text().substr(from, maxi(_shown - from, 0)).strip_edges()


## The portraits `value` asks (the `portrait` option), each a dictionary
## `{"picture", "x", "opacity", "mirror"}`, all but the picture optional:
## `value` is one picture (a `Texture2D`, or a file's name in the graphics
## folder), or an array of such dictionaries, whatever else in it left out.
static func portraits_of(value: Variant) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if value is Array:
		for each: Variant in value:
			if each is Dictionary:
				found.append(each)
	elif value != null:
		found.append({"picture": value})
	return found


## Where the middle of `shown`, a portrait given an `x`, stands across the
## box: `x` game pixels from the left, or from the right if negative.
func portrait_middle(shown: TextureRect) -> float:
	var x := float(shown.get_meta(&"x", 0.0))
	return x if x >= 0.0 else size.x + x


func _on_input(event: InputEvent) -> bool:
	if dialogue == null:
		return false
	if state == State.NUMBER:
		return _on_number_input(event)
	if state == State.CHOOSING:
		return _on_choice_input(event)
	if dialogue.is_action(event, "confirm"):
		# A key that does nothing makes no sound.
		if not confirm():
			take_quietly()
		return true
	if (
		_options.get("walk_away", false)
		and state != State.IDLE
		and not _MessagePointer.is_pointer(event)
	):
		var direction: Vector2i = dialogue.direction_of(event)
		if direction != Vector2i.ZERO:
			if direction != dialogue.facing():
				_end()
			return true
	return false


## A key while a number is asked: confirm, cancel, up and down, left and
## right, as `_NumberEntry` takes them. True if the key is one of those.
func _on_number_input(event: InputEvent) -> bool:
	for key: String in ["confirm", "cancel", "up", "down", "left", "right"]:
		if not dialogue.is_action(event, key):
			continue
		match _entry.press(key):
			_NumberEntry.Outcome.CONFIRMED:
				_answer_number(_entry.value)
			_NumberEntry.Outcome.CANCELLED:
				_answer_number(null)
			_NumberEntry.Outcome.MOVED:
				_show_number()
				_show_cost()
		return true
	return false


## A number entered a digit at a time: left and right choose a place once
## a press, as Studio's.
func _repeats(key: String) -> bool:
	return not (state == State.NUMBER and _entry.by_digit and key in ["left", "right"])


## A key while choosing: confirm, cancel if the question has a cancel
## answer, up and down round the choices. True if the key is one of those.
func _on_choice_input(event: InputEvent) -> bool:
	if dialogue.is_action(event, "confirm"):
		_pick(_selected)
	elif dialogue.is_action(event, "cancel"):
		if int(_options["cancel"]) >= 0:
			_answer(int(_options["cancel"]))
	elif dialogue.is_action(event, "up"):
		_select(posmod(_selected - 1, _answers.size()))
	elif dialogue.is_action(event, "down"):
		_select(posmod(_selected + 1, _answers.size()))
	else:
		return false
	return true


## A message held, written and waiting for nothing, lets keys through to
## the screen beneath.
func _lets_input_through() -> bool:
	return state == State.HELD


func _takes_pointer_keys() -> bool:
	return _MessagePointer.takes_keys(self)


func _write(delta: float) -> void:
	var left := delta
	for _round in 1000:
		if state != State.WRITING or _blocked:
			return
		if _pause > 0.0:
			if left < _pause:
				_pause -= left
				return
			left -= _pause
			_pause = 0.0
		var rate: float = _letters if _letters > 0.0 else dialogue.letters_per_second * _speed
		if rate <= 0.0:
			_run(_total, true)
			continue
		_carry += left * rate
		left = 0.0
		var before := _shown
		_retimed = false
		_run(_shown + floori(_carry), false)
		_carry -= _shown - before
		if not _retimed:
			if state != State.WRITING:
				_carry = 0.0
			return
		# A pause or a new speed: the letters not written give their time back.
		left = _carry / rate
		_carry = 0.0


## Writes up to `limit` characters, acting on the tags met on the way; stops
## at a tag that holds writing, or at the end of the lines shown.
func _run(limit: int, skipping: bool) -> void:
	while true:
		while _tag_index < _tags.size():
			var tag := _tags[_tag_index]
			if tag["at"] > _shown or (tag["at"] >= _page_end and _bottom < _lines - 1):
				break
			_tag_index += 1
			if _act(tag, skipping):
				return
		if _shown >= _page_end:
			_page_written()
			return
		if _shown >= limit:
			return
		_shown += 1
		_text.visible_characters = _shown


## Acts on a tag. True if writing stops there.
func _act(tag: Dictionary, skipping: bool) -> bool:
	var value: String = tag["value"]
	match tag["name"]:
		"page":
			return false
		"pause":
			if skipping:
				return false
			_pause = maxf(value.to_float(), 0.0)
			_retimed = _pause > 0.0
			return _retimed
		"speed":
			_letters = value.trim_suffix("/s").to_float() if value.ends_with("/s") else 0.0
			_speed = value.to_float() if value.to_float() > 0.0 else 1.0
			_retimed = not skipping
			return _retimed
		"wait":
			state = State.WAITING_KEY
			_show_waiting(_can_go_on())
			return true
	return _run_added_tag(tag["name"], value)


## Runs a tag added to the dialogue service (`add_tag()`), not one of the
## box's own. True if writing waits for the signal it returned.
func _run_added_tag(tag_name: String, value: String) -> bool:
	var result: Variant = dialogue.run_tag(tag_name, value)
	if result is Signal and not (result as Signal).is_null():
		_blocked = true
		(result as Signal).connect(_on_tag_done, CONNECT_ONE_SHOT)
		return true
	return false


func _on_tag_done(..._args: Array) -> void:
	_blocked = false
	_write(0.0)


func _page_written() -> void:
	if _bottom < _lines - 1:
		state = State.PAGE_WRITTEN
		_show_waiting(_can_go_on())
		return
	if not _answers.is_empty():
		state = State.CHOOSING
		_open_choices()
		return
	if not _range.is_empty():
		_open_number()
		return
	if _options.get("hold", false):
		state = State.HELD
		dialogue._message_done(0)
		return
	state = State.WRITTEN
	_auto_left = float(_options.get("auto", 0.0))
	_show_waiting(_can_go_on())


## True if the key would pass the written message on, the marker shown: not
## held nor locked, nor going on by itself (`auto`, `skip`).
func _can_go_on() -> bool:
	if _held:
		return false
	if state == State.WRITTEN:
		var by_itself: bool = _options.get("skip", false) or _auto_left > 0.0
		return not (by_itself or _options.get("locked", false))
	return state in [State.WAITING_KEY, State.PAGE_WRITTEN]


## The hold over: the marker shown if the key may pass the message on now.
func _on_hold_done(..._args: Array) -> void:
	_held = false
	_show_waiting(_can_go_on())


func _end() -> void:
	state = State.IDLE
	_show_waiting(false)
	dialogue._message_done(0)


func _open_choices() -> void:
	if _choices == null or _model == null:
		dialogue.log.error(&"dialogue", "%s: no choices to show a question in" % name)
		_answer(int(_options["cancel"]))
		return
	for index in _answers.size():
		var button := _model.duplicate() as Button
		button.show()
		_MessageTags.write_choice(button, _answers[index]["text"])
		button.disabled = _answers[index]["disabled"]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(_pick.bind(index))
		_MessagePointer.listen_choice(self, button, index)
		_choice_list.add_child(button)
		_buttons.append(button)
	_choices.show()
	_room = dialogue.config().max_choices
	if arrange:
		_room = mini(_room, _rows_that_fit())
	_first_shown = 0
	_select(clampi(int(_options.get("default", 0)), 0, _answers.size() - 1), false)
	if arrange:
		_place_choices()


func _close_choices() -> void:
	for button in _buttons:
		button.queue_free()
		_choice_list.remove_child(button)
	_buttons.clear()
	if _cursor != null:
		_cursor.hide()
	if _choices != null:
		_choices.hide()


## Selects a choice, keeping it among those shown.
func _select(index: int, announce := true) -> void:
	_selected = index
	var room := _room
	if _selected < _first_shown:
		_first_shown = _selected
	elif _selected >= _first_shown + room:
		_first_shown = _selected - room + 1
	for i in _buttons.size():
		_buttons[i].visible = i >= _first_shown and i < _first_shown + room
		_buttons[i].set_pressed_no_signal(i == _selected)
	if _cursor != null:
		_point_at.call_deferred(_selected)
	if announce:
		dialogue.choice_moved.emit(_selected)


## Puts the cursor at the left of choice `index`, once the choices are laid
## out, its middle at the choice's.
func _point_at(index: int) -> void:
	if (
		_cursor == null
		or index != _selected
		or index >= _buttons.size()
		or not is_instance_valid(_buttons[index])
	):
		return
	var button := _buttons[index]
	var parent := _cursor.get_parent() as CanvasItem
	var left := (
		button.get_global_rect().position
		+ Vector2(-_cursor.size.x, (button.size.y - _cursor.size.y) / 2.0)
	)
	_cursor.global_position = left
	_cursor.show()
	if parent != null and not parent.is_visible_in_tree():
		_cursor.hide()


static func _first_button(node: Node) -> Button:
	for child: Node in node.get_children():
		if child is Button:
			return child
		var deeper := _first_button(child)
		if deeper != null:
			return deeper
	return null


func _pick(index: int) -> void:
	if state != State.CHOOSING:
		return
	if _answers[index]["disabled"]:
		_buttons[index].set_pressed_no_signal(index == _selected)
		dialogue.choice_refused.emit(index)
		return
	dialogue.choice_made.emit(index)
	_answer(index)


func _answer(index: int) -> void:
	state = State.IDLE
	_close_choices()
	dialogue._message_done(index)


## Rows of choices between the frame and the edge of the screen, at least one.
func _rows_that_fit() -> int:
	var row := _buttons[0].get_combined_minimum_size().y
	var gap := (
		float(_choice_list.get_theme_constant(&"separation"))
		if _choice_list is BoxContainer
		else 0.0
	)
	var area := _frame.get_rect()
	var below := str(_options.get("place", "bottom")) == "top"
	var space := (size.y - area.end.y if below else area.position.y) - margin - beside_gap
	return maxi(1, floori((space + gap) / (row + gap)))


## Against the frame's right edge: above it, below when the box is at the top;
## at the screen's top left, `margin` in, while the dialogue config's
## `choices_on_top` holds.
func _place_choices() -> void:
	_place_beside(_choices)
	var on_top := dialogue.config().choices_on_top
	if not on_top.is_empty() and services != null and services.story.check(on_top):
		_choices.position = Vector2(margin, margin)


func _place_beside(node: Control) -> void:
	node.reset_size()
	var area := _frame.get_rect()
	var below := str(_options.get("place", "bottom")) == "top"
	node.position = Vector2(
		area.end.x - node.size.x,
		area.end.y + beside_gap if below else area.position.y - node.size.y - beside_gap
	)


func _open_number() -> void:
	if _number == null:
		dialogue.log.error(&"dialogue", "%s: no number to ask in" % name)
		_answer_number(null)
		return
	if number_by_digit and int(_range["min"]) < 0:
		dialogue.log.warn(&"dialogue", "a number below 0 is entered whole, not a digit at a time")
	state = State.NUMBER
	_entry.start(_range, number_by_digit, _options.get("can_cancel", true))
	_show_number()
	_number.show()
	_show_cost()


## Writes the number: whole in its `Label`, or a place a `Label` of
## `number_digits`, the chosen one in `chosen_digit_color` (`_NumberEntry`).
## A game's box may draw it otherwise.
func _show_number() -> void:
	_entry.write(_number_value, _number_digits, chosen_digit_color)


## Against the frame's right edge: above it, below when the box is at the
## top.
func _place_number() -> void:
	_place_beside(_number)
	if _cost != null and _cost.visible:
		_place_beside(_cost)
		_number.position.x = _cost.position.x - _number.size.x


## The number × the question's `cost`, as money, when it gives one; the
## number placed again, its cost's width changed.
func _show_cost() -> void:
	if _cost != null:
		_cost.visible = _options.has("cost")
		if _cost.visible and _cost_amount != null and services != null:
			var amount: int = _entry.value * int(_options["cost"])
			_cost_amount.text = services.texts.label(money_amount_text, {"money": amount})
	if arrange:
		_place_number()


func _answer_number(value: Variant) -> void:
	state = State.IDLE
	if _number != null:
		_number.hide()
	if _cost != null:
		_cost.hide()
	dialogue._message_done(value)


func _next_page() -> void:
	var next := _bottom + 1
	if (
		dialogue.config().advance == WgDialogueConfig.Advance.SCROLL
		and _line_start(next) not in _breaks
	):
		state = State.SCROLLING
		_scroll_position = _text.get_line_offset(_top)
		_scroll_target = _text.get_line_offset(_top + 1)
		return
	_top = next
	_open_window()
	state = State.WRITING
	dialogue.page_shown.emit()
	_write(0.0)


## Slides the lines up; the scrollbar keeps whole pixels, the position its
## fraction.
func _scroll(delta: float) -> void:
	_scroll_position = move_toward(
		_scroll_position, _scroll_target, dialogue.config().scroll_speed * delta
	)
	_text.get_v_scroll_bar().value = _scroll_position
	if _scroll_position < _scroll_target:
		return
	_top += 1
	_fit_window()
	state = State.WRITING
	dialogue.page_shown.emit()
	_write(0.0)


## Shows the lines from `_top` on, scrolled to the top of the text.
func _open_window() -> void:
	_fit_window()
	if _lines > 0:
		_text.scroll_to_line(_top)


## The lines from `_top` that fit, up to a `[page]`.
func _fit_window() -> void:
	_bottom = _top
	if _lines == 0:
		_page_end = 0
		return
	var room := _text.get_v_scroll_bar().page
	var start := _text.get_line_offset(_top)
	while _bottom + 1 < _lines:
		var next := _bottom + 1
		if (
			_line_start(next) in _breaks
			or _text.get_line_offset(next) + _text.get_line_height(next) - start > room + 0.5
		):
			break
		_bottom = next
	_page_end = _total if _bottom == _lines - 1 else _text.get_line_range(_bottom).y
	_shown = maxi(_shown, _line_start(_top))
	_text.visible_characters = _shown


func _line_start(line: int) -> int:
	return _text.get_line_range(line).x


## Blank lines enough to fill the box below the last line.
func _padding() -> int:
	var line_height := maxf(_text.get_line_height(0), 1.0) if _lines > 0 else 1.0
	return ceili(_text.get_v_scroll_bar().page / line_height) + 1


## Speaker and its style, portrait, style and place, then the layout, so that lines are
## counted at the box's real size.
func _dress() -> void:
	_Dress.speaker(_speaker, _speaker_name, _options, _speaker_variation)
	var paths := services.paths if services != null else null
	if _portrait != null:
		_Pictures.show_portraits(_portraits, portraits_of(_options.get("portrait")), paths)
	_show_inset(_Pictures.picture(_options.get("inset"), paths))
	_Dress.text(_text, _options, _text_variation)
	_show_money(bool(_options.get("money", false)))
	var style := str(_options.get("style", ""))
	_frame.theme_type_variation = (
		StringName("MessageFrame_" + style) if not style.is_empty() else &""
	)
	if arrange:
		_arrange(str(_options.get("place", "bottom")))
	var node: Node = _text.get_parent()
	var containers: Array[Container] = []
	while node != null and node != self:
		if node is Container:
			containers.push_front(node)
		node = node.get_parent()
	for container in containers:
		container.notification(Container.NOTIFICATION_SORT_CHILDREN)
	if _inset != null and _inset.visible:
		_place_inset()


func _arrange(place: String) -> void:
	_frame.anchor_left = 0.0
	_frame.anchor_right = 1.0
	_frame.offset_left = margin
	_frame.offset_right = -margin
	match place:
		"top":
			_frame.anchor_top = 0.0
			_frame.anchor_bottom = 0.0
			_frame.offset_top = margin
			_frame.offset_bottom = margin + _frame_height
		"middle":
			_frame.anchor_top = 0.5
			_frame.anchor_bottom = 0.5
			_frame.offset_top = -_frame_height / 2.0
			_frame.offset_bottom = _frame_height / 2.0
		_:
			_frame.anchor_top = 1.0
			_frame.anchor_bottom = 1.0
			_frame.offset_top = -margin - _frame_height
			_frame.offset_bottom = -margin
	var area := _frame.get_rect()
	var below := place == "top"
	var x := area.position.x + margin
	for shown: TextureRect in _portraits:
		if not shown.visible:
			continue
		var top := area.end.y if below else area.position.y - shown.size.y
		if shown.has_meta(&"x"):
			shown.position = Vector2(portrait_middle(shown) - floorf(shown.size.x / 2.0), top)
		else:
			shown.position = Vector2(x, top)
			x += shown.size.x + margin
	if _speaker != null and _speaker.visible:
		_speaker.reset_size()
		_speaker.position = Vector2(x, area.end.y if below else area.position.y - _speaker.size.y)
	if _waiting is Control:
		var marker := _waiting as Control
		marker.position = area.end - marker.size - Vector2(margin, margin)
	if _money != null and _money.visible:
		_money.reset_size()
		_money.position = Vector2(size.x - margin - _money.size.x, margin)


## The player's money beside the box, its words written as the message
## opens; hidden when the message does not ask it.
func _show_money(shown: bool) -> void:
	var nodes := [_money, _money_title, _money_amount]
	_Dress.money(nodes, [money_title_text, money_amount_text], services, shown)


## The `inset` picture shown, or none; the text beside it, `inset_gap`
## apart, its lines counted at their real width.
func _show_inset(picture: Texture2D) -> void:
	if _inset == null or _text == null:
		return
	_inset.texture = picture
	_inset.visible = picture != null
	_Pictures.widen(_text, picture, inset_gap, _text_style)


## Places the `inset` picture, once the box is laid out: at the text's top
## left. A game's box may place it elsewhere.
func _place_inset() -> void:
	var own := _text.get_theme_stylebox(&"normal")
	var corner := _text.get_global_rect().position - get_global_rect().position
	_inset.position = (
		corner
		+ Vector2(own.get_margin(SIDE_LEFT) - _inset.size.x - inset_gap, own.get_margin(SIDE_TOP))
	)


## What fades in as a conversation opens the box: its text and the
## windows beside the frame. A game's box may add its own.
func _faded_in() -> Array[CanvasItem]:
	var faded: Array[CanvasItem] = []
	for node: CanvasItem in [_text, _speaker, _money, _inset]:
		if node != null:
			faded.append(node)
	faded.append_array(_portraits)
	return faded


func _show_faded(alpha: float) -> void:
	for node: CanvasItem in _faded_in():
		node.modulate.a = alpha


## Moves the fades on by `delta` seconds; a box faded away closes.
func _fade(delta: float) -> void:
	if _appearing > 0.0:
		_appearing = maxf(_appearing - delta, 0.0)
		_show_faded(1.0 - _appearing / fade_in)
	if _going > 0.0:
		_going = maxf(_going - delta, 0.0)
		modulate.a = _going / fade_out
		if _going == 0.0:
			close()


func _show_waiting(shown: bool) -> void:
	if _waiting != null:
		_waiting.visible = shown
