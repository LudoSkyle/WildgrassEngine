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
const _Choices := preload("res://addons/wildgrass/dialogue/message_choices.gd")
const _Layout := preload("res://addons/wildgrass/dialogue/message_layout.gd")
const _Number := preload("res://addons/wildgrass/dialogue/message_number.gd")
const _Pages := preload("res://addons/wildgrass/dialogue/message_pages.gd")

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
		_Choices.prepare(self)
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
	_text.draw.connect(_on_text_drawn)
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
	_Choices.close(self)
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
	_text.text = split["text"] + "\n".repeat(_Pages.padding(self))
	_tag_index = 0
	_shown = 0
	_carry = 0.0
	_pause = 0.0
	_speed = 1.0
	_letters = 0.0
	_blocked = false
	_top = 0
	_show_waiting(false)
	_Pages.open_window(self)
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
			_Pages.scroll(self, delta)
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
			_Pages.next_page(self)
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
	return _Number.press(self, event)


## A number entered a digit at a time: left and right choose a place once
## a press, as Studio's.
func _repeats(key: String) -> bool:
	return not (state == State.NUMBER and _entry.by_digit and key in ["left", "right"])


## A key while choosing: confirm, cancel if the question has a cancel
## answer, up and down round the choices. True if the key is one of those.
func _on_choice_input(event: InputEvent) -> bool:
	return _Choices.press(self, event)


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
		_Number.open(self)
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
	_Choices.open(self)


## Selects a choice, keeping it among those shown.
func _select(index: int, announce := true) -> void:
	_Choices.select(self, index, announce)


## Puts the cursor at the left of choice `index`, once the choices are laid
## out, its middle at the choice's.
func _point_at(index: int) -> void:
	_Choices.point_at(self, index)


func _pick(index: int) -> void:
	_Choices.pick(self, index)


func _answer(index: int) -> void:
	state = State.IDLE
	_Choices.close(self)
	dialogue._message_done(index)


## Writes the number: whole in its `Label`, or a place a `Label` of
## `number_digits`, the chosen one in `chosen_digit_color` (`_NumberEntry`).
## A game's box may draw it otherwise.
func _show_number() -> void:
	_entry.write(_number_value, _number_digits, chosen_digit_color)


## Against the frame's right edge: above it, below when the box is at the
## top.
func _place_number() -> void:
	_Number.place(self)


## The number × the question's `cost`, as money, when it gives one; the
## number placed again, its cost's width changed.
func _show_cost() -> void:
	_Number.show_cost(self)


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
	_Layout.sort(self)
	if _inset != null and _inset.visible:
		_place_inset()


## Its accents kept whole: Godot sets where a text is cut each time it draws.
func _on_text_drawn() -> void:
	_Layout.uncut_accents(_text, _top)


func _arrange(place: String) -> void:
	_Layout.arrange(self, place)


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
	_Layout.place_inset(self)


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
