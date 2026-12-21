## Studio's quest book (feature 27): the engine's quest book drawn as the
## reference draws it, on 320 × 240, every number read from the reference's
## code. The background drifts; each category's list of seven buttons
## (`quest/win_active`, `quest/win_finished` for the quests finished), the
## quest chosen the first, under `quest/frame`; the category's window and
## its arrows; the scroll bar; the arrow before the first button, its
## quarter-second step; the key buttons at the bottom. Up and down slide
## the list a button at a time, faster as they are held; left and right
## slide the lists out and in. Confirm unfolds the first button over the
## quest's description, earnings and goals, the goal still to do under
## them; the view key turns them. Its pictures come from the look's
## `interface_folder` (`WgStudioLookConfig`).
class_name WgStudioQuestBookScreen
extends WgQuestBookScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const _FieldMove := preload("res://addons/wildgrass/studio/look/studio_field_move_screen.gd")
const _LevelUp := preload("res://addons/wildgrass/party/level_up_screen.gd")
const _StudioBag := preload("res://addons/wildgrass/studio/studio_bag.gd")

## The buttons of a list: how many, the first's place, each the next's
## this far above; a button's picture this high folded, unfolded, its
## border this far down folded.
const ROWS := 7
const ROW_AT := Vector2(19, 41)
const ROW_STEP := 28
const FOLDED_HEIGHT := 20
const UNFOLDED_HEIGHT := 107
const BORDER_Y := 17
## On a button: the quest's name, its width, its color.
const TITLE_AT := Vector2(26, 5)
const TITLE_WIDTH := 235
const TITLE_COLOR := 10
## The list's paces, in seconds a button, held: slow, from the third step
## on medium, from the sixth fast.
const PACES: Array[float] = [0.25, 0.15, 0.05]
const MEDIUM_FROM := 2
const FAST_FROM := 5
## A list slides this far out and in, each in this time, the next waiting
## as long, after this.
const SWAP := 320
const SWAP_SECONDS := 0.5
const SWAP_START := 0.01
## Unfolding: the buttons below move this far in this time; what shows
## under the first, cut at this height folded; the goals' window, after
## this wait, opens in this time from a line high.
const UNFOLD := UNFOLDED_HEIGHT - FOLDED_HEIGHT
const UNFOLD_SECONDS := 0.5
const DETAILS_HEIGHT := 61
const GOALS_RECT := Rect2(27, 62, 272, 64)
const GOALS_WAIT := 0.12
const GOALS_SECONDS := 0.28
const GOALS_SHUT := 1
## The goals' lines, this high; their arrows in the goals' window.
const GOAL_LINE := 16
const GOAL_UP_AT := Vector2(257, 3)
const GOAL_DOWN_AT := Vector2(257, 59)
## The category's window, its name in it (a box 0 high, as the reference
## writes it), its arrows.
const CATEGORY_AT := Vector2(28, 4)
const CATEGORY_TEXT_AT := Vector2(33, 17)
const CATEGORY_WIDTH := 88
const CATEGORY_COLOR := 10
const LEFT_ARROW_AT := Vector2(18, 10)
const RIGHT_ARROW_AT := Vector2(128, 10)
## The scroll bar, its button a pixel left, from this far down, over this
## length.
const SCROLL_AT := Vector2(310, 38)
const SCROLL_TOP := 4
const SCROLL_LENGTH := 153
## The arrow before the first button: two pixels left in a quarter second
## and back.
const ARROW_AT := Vector2(3, 46)
const ARROW_STEP := 2
const ARROW_SECONDS := 0.25
## Unfolded: the description, the goal still to do, the earnings' window
## and its four cases; on a case, its icon, how many, its name.
const DESCRIPTION_AT := Vector2(27, 62)
const NEXT_AT := Vector2(27, 129)
const TEXT_WIDTH := 272
const NEXT_COLOR := 10
const PRIZES_AT := Vector2(25, 63)
const PRIZE_CASES: Array[Vector2] = [
	Vector2(28, 64), Vector2(162, 64), Vector2(28, 99), Vector2(162, 99)
]
const PRIZE_ICON_AT := Vector2(1, 1)
const PRIZE_COUNT_AT := Vector2(35, 3)
const PRIZE_NAME_AT := Vector2(34, 17)
const PRIZE_WIDTH := 92
const PRIZE_HEIGHT := 10
const PRIZE_COUNT_COLOR := 10
const PRIZE_NAME_COLOR := 24

const SCREEN_WIDTH := 320
const TIME_SLACK := 0.000001

## The pictures the book draws, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"quest/frame",
	"quest/win_active",
	"quest/win_finished",
	"quest/win_border",
	"quest/win_cat",
	"quest/arrow_frame_l",
	"quest/arrow_frame_r",
	"quest/scroll",
	"quest/button_scroll",
	"quest/arrow",
	"quest/arrow_choice",
	"quest/prize_back",
	"quest/prize_button",
]

## The item whose icon an earning of money shows, by Studio's number: the
## reference's 223.
@export var money_item := 223
## An earning's count, `{count}`.
@export var prize_count_text := "x{count}"

var look: WgStudioLookConfig
## The steps the list moved in a row, held; up and down each count again.
var held_steps := 0

var _frame: _Frame
var _arrow_clock := 0.0
## Each category's list (none for a category with no quest) and its
## buttons, the first's on top, in the order the reference turns them.
var _decks: Dictionary[StringName, Control] = {}
var _rows: Dictionary[StringName, Array] = {}
var _arrow: TextureRect
var _category_text: Label
var _left: TextureRect
var _right: TextureRect
var _scroll: TextureRect
var _thumb: TextureRect
var _details: Control
var _description: Label
var _next: Label
var _prizes: Control
var _goals: Control
var _goal_text: Label
## The goals' text's top, their first line in view.
var _goal_top := 0.0
var _goal_up: TextureRect
var _goal_down: TextureRect
## The animations under way: `{wait, length, time, smooth, step, fresh}`,
## `step` given how far each is, from 0 to 1.
var _plays: Array[Dictionary] = []
var _held_key := ""
## A key's press moved the list since the last frame: the frame polls none.
var _pressed_now := false


## Builds Studio's look as the game starts (foundation: Screens): its
## fonts, its pictures and the colours' palette; the book's first opening
## then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	# Each found as the frame finds it, in the game's language.
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look_config, picture, language)
	_Look.image(look_config, look_config.skins_folder, "_colors")


func _init() -> void:
	crossfade = _Look.CROSSFADE
	shown_rows = 0
	done_mark = ""
	# The engine's nodes it draws its own way.
	for path: String in [
		"list",
		"scroll_bar",
		"details",
		"category_label",
		"left_arrow",
		"right_arrow",
		"keys_label",
		"description_label",
		"next_goal_label",
		"earnings_box",
		"goals_box",
	]:
		set(path, ^"None")


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	super._on_open(args)
	if is_closed():
		return
	if services.items != null:
		var money := _StudioBag.new(null, services.items).item_id(money_item)
		var coin := services.items.find(money, false) if not money.is_empty() else null
		money_icon = coin.icon if coin != null else null
	_build()
	_show_category_parts()


func _process(delta: float) -> void:
	if _arrow == null:
		return
	_frame.advance(delta)
	_arrow_clock += delta
	# Drawn at the whole pixel it has reached, as the reference.
	var phase := fposmod(_arrow_clock, ARROW_SECONDS * 2) / ARROW_SECONDS
	_arrow.position.x = int(ARROW_AT.x - ARROW_STEP * (phase if phase <= 1.0 else 2.0 - phase))
	_poll_held()
	for play: Dictionary in _plays.duplicate():
		if play["fresh"]:
			play["fresh"] = false
			continue
		play["time"] += delta
		if _apply(play):
			_plays.erase(play)
	busy = not _plays.is_empty()


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	if not unfolded and dialogue != null:
		for key: String in ["up", "down"]:
			if dialogue.is_action(event, key):
				take_quietly()
				if not busy:
					_step(key)
					_pressed_now = true
				return true
	return super._on_input(event)


## Up and down go again as long as they are held, polled each frame once
## the list stands still, as the reference.
func _repeats(_key: String) -> bool:
	return false


## Held up or down, the list moves on once it stands still; no key held,
## the steps counted start again.
func _poll_held() -> void:
	if busy or _pressed_now:
		_pressed_now = false
		return
	var held := ""
	var actions := services.dialogue.config().actions
	for key: String in ["up", "down"]:
		var action: String = actions[key]
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			held = key
			break
	if held.is_empty():
		_held_key = ""
	elif not unfolded:
		_step(held)


## A step of the list, up or down, its pace by the steps in a row.
func _step(key: String) -> void:
	held_steps = held_steps + 1 if key == _held_key else 0
	_held_key = key
	move(-1 if key == "up" else 1)


## The pace of the list's moves now, in seconds a button.
func pace() -> float:
	if held_steps >= FAST_FROM:
		return PACES[2]
	return PACES[1] if held_steps >= MEDIUM_FROM else PACES[0]


## The pointer over a button, or a click on it: its place in the list now,
## the buttons turning as the list slides (feature 45); over one, nothing
## (`point_at()`).
func _point_button(button: Control) -> void:
	point_at(rows().find(button))


func _click_button(button: Control) -> void:
	click_on(rows().find(button))


## The buttons of `of`'s list, the first's on top; none without a list.
func rows(of: StringName = category) -> Array[Control]:
	var found: Array[Control] = []
	found.assign(_rows.get(of, []))
	return found


## The list of `of`; null if it has no quest.
func deck(of: StringName = category) -> Control:
	return _decks.get(of, null)


## The node at `path` under the screen.
func part(path: String) -> Node:
	return get_node_or_null(NodePath(path))


## As the reference: the category's name and arrows, the scroll bar and
## the arrow at once; the list shown slides out, a wait, the new one in.
func _show_category(before: StringName) -> void:
	_show_category_parts()
	var way := SWAP if CATEGORIES.find(before) < CATEGORIES.find(category) else -SWAP
	var start := SWAP_START
	var old := deck(before)
	if old != null:
		_play(
			start,
			SWAP_SECONDS,
			func(done: float) -> void:
				old.position.x = int(-way * done)
				_fade(old, 255, 0, done)
		)
		start += SWAP_SECONDS * 2
	var shown := deck()
	if shown != null:
		_play(
			start,
			SWAP_SECONDS,
			func(done: float) -> void:
				shown.position.x = int(way - way * done)
				_fade(shown, 0, 255, done)
		)
	elif old != null:
		_play(start - SWAP_SECONDS, SWAP_SECONDS, Callable())


## As the reference: down, each button rises a step, the first fading out
## then going last, the last (given the quest coming in) fading in; up, the
## last (given the quest coming in) falls from above the first's place,
## the one before it fading out.
func _show_list(step: int) -> void:
	var buttons := rows()
	if absi(step) != 1:
		# The pointer's jump: the list at rest at once, the buttons standing
		# where the last slide left them, one maybe faded out.
		for at in ROWS:
			buttons[at].modulate.a = 1.0
			var coming := index() + at
			_set_quest(buttons[at], listed()[coming] if coming < listed().size() else &"")
		_show_scroll()
		return
	var seconds := pace()
	var before := index() - step
	var last := buttons[ROWS - 1]
	var coming := before + ROWS - 1 if step > 0 else before - 1
	_set_quest(last, listed()[coming] if coming >= 0 and coming < listed().size() else &"")
	for at in ROWS:
		var button := buttons[at]
		var from := button.position.y
		if step > 0:
			if at == ROWS - 1 and button.visible:
				_slide(button, from, from - ROW_STEP, seconds, 0, 255)
			elif at == 0:
				_slide(
					button, from, from - ROW_STEP, seconds, 255, 0, ROW_AT.y + ROW_STEP * (ROWS - 1)
				)
			else:
				_slide(button, from, from - ROW_STEP, seconds)
		elif at == ROWS - 1:
			button.visible = true
			_slide(button, ROW_AT.y - ROW_STEP, ROW_AT.y, seconds, 0, 255)
		elif at == ROWS - 2:
			_slide(button, from, from + ROW_STEP, seconds, 255, 0)
		else:
			_slide(button, from, from + ROW_STEP, seconds)
	if step > 0:
		buttons.push_back(buttons.pop_front())
	else:
		buttons.push_front(buttons.pop_back())
	_rows[category] = buttons
	_show_scroll()


## As the reference: the first button opens (or shuts), the others below
## moving with it; what shows under it uncovers, the goals' window a little
## later; the part shown stays as it was.
func _show_unfolded() -> void:
	if unfolded:
		_show_quest()
	var sign := 1 if unfolded else -1
	var buttons := rows()
	var first := buttons[0]
	var cut := (first.get_node(^"Frame") as TextureRect).texture as AtlasTexture
	var border := first.get_node(^"Border") as Control
	var from_height := FOLDED_HEIGHT if unfolded else UNFOLDED_HEIGHT
	var from_border := border.position.y
	var from_details := _details.size.y
	_play(
		0.0,
		UNFOLD_SECONDS,
		func(done: float) -> void:
			if cut != null:
				cut.region.size.y = int(from_height + UNFOLD * sign * done)
			border.position.y = int(from_border + UNFOLD * sign * done)
			_details.size.y = int(from_details + UNFOLD * sign * done)
	)
	# Why: Better than the reference: it leaves the seventh button where it
	# stands, at y 209, its top 5 pixels showing over the fourth, moved to
	# y 212 (`quest/frame`'s bottom bar starts at y 214); here it moves too.
	for at in range(1, ROWS):
		_slide(buttons[at], buttons[at].position.y, buttons[at].position.y + UNFOLD * sign, -1.0)
	var opening := unfolded
	var from_goals := _goals.size.y
	var to_goals := GOALS_RECT.size.y if opening else float(GOALS_SHUT)
	_play(
		GOALS_WAIT,
		GOALS_SECONDS,
		func(done: float) -> void:
			_goals.visible = opening or done < 1.0
			_goals.size.y = int(from_goals + (to_goals - from_goals) * done)
	)
	_show_view()


## The part unfolded, the earnings' page, the goals' lines and the keys.
func _show_view() -> void:
	_description.visible = view == DESCRIPTION
	_prizes.visible = view == EARNINGS
	_goal_text.visible = view == GOALS
	_show_prizes()
	_goal_text.position.y = _goal_top - GOAL_LINE * goals_top
	# Why: Better than the reference: its arrows show from 8 goals on
	# (`max_index <= 3` hides them), though the lines move from 5; here
	# each shows while the lines can move its way.
	_goal_up.visible = goals_top > 0
	_goal_down.visible = goals_top < last_goals_top()
	_show_keys()


func _build() -> void:
	_frame.add_background(self)
	for each: StringName in CATEGORIES:
		if listed(each).is_empty():
			continue
		var made := Control.new()
		made.name = "List" + String(each).capitalize()
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(made)
		_decks[each] = made
		var buttons: Array[Control] = []
		for at in ROWS:
			var button := _make_button(made, each)
			_Pointer.listen(button, _point_button.bind(button), _click_button.bind(button))
			button.position = ROW_AT + Vector2(0, ROW_STEP * at)
			var shown := listed(each)
			_set_quest(button, shown[at] if at < shown.size() else &"")
			buttons.append(button)
		_rows[each] = buttons
		if each == CATEGORIES[0]:
			# Every deck's buttons stand at the same places.
			_Pointer.scroll_at_edges(self, buttons, _can_step)
		if each != category:
			made.modulate.a = 0.0
	_frame.sprite(self, "quest/frame", Vector2.ZERO).name = "Frame"
	var window := _frame.sprite(self, "quest/win_cat", CATEGORY_AT)
	window.name = "Category"
	_category_text = _frame.label(
		self, CATEGORY_TEXT_AT, CATEGORY_WIDTH, HORIZONTAL_ALIGNMENT_CENTER, CATEGORY_COLOR
	)
	_category_text.name = "CategoryName"
	# The reference's box is 0 high: its line's top from there.
	var size := _Look.font_size(look, "0")
	var used := _Look.font(look, "0")
	_category_text.position.y = _Frame.text_top(
		CATEGORY_TEXT_AT.y, 0, size, roundi(used.get_ascent(size)) if used != null else size
	)
	_left = _frame.sprite(self, "quest/arrow_frame_l", LEFT_ARROW_AT)
	_left.name = "Left"
	_right = _frame.sprite(self, "quest/arrow_frame_r", RIGHT_ARROW_AT)
	_right.name = "Right"
	_Pointer.listen(_left, _no_point, click_category.bind(-1))
	_Pointer.listen(_right, _no_point, click_category.bind(1))
	_scroll = _frame.sprite(self, "quest/scroll", SCROLL_AT)
	_scroll.name = "Scroll"
	_thumb = _frame.sprite(_scroll, "quest/button_scroll", Vector2(-1, SCROLL_TOP))
	_thumb.name = "Button"
	_arrow = _frame.sprite(self, "quest/arrow", ARROW_AT)
	_arrow.name = "Arrow"
	_frame.add_keys(self, [select_text, null, null, quit_text])
	_build_details()


## What shows under the first button unfolded, cut below it: the
## description, the earnings, the goal still to do; the goals' window over
## them.
func _build_details() -> void:
	_details = _clip("Details", Rect2(0, 0, SCREEN_WIDTH, DETAILS_HEIGHT))
	_description = _frame.label(
		_details, DESCRIPTION_AT, TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", true, 16
	)
	_unwrap(_description)
	_description.name = "Description"
	_next = _frame.label(_details, NEXT_AT, TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, NEXT_COLOR)
	_next.name = "Next"
	_prizes = _frame.sprite(_details, "quest/prize_back", PRIZES_AT)
	_prizes.name = "Earnings"
	for at in PRIZE_CASES.size():
		var case := _frame.sprite(_prizes, "quest/prize_button", PRIZE_CASES[at] - PRIZES_AT)
		case.name = "Case%d" % at
		_frame.sprite(case, "", PRIZE_ICON_AT).name = "Icon"
		for part: Array in [
			["Count", PRIZE_COUNT_AT, PRIZE_COUNT_COLOR], ["Name", PRIZE_NAME_AT, PRIZE_NAME_COLOR]
		]:
			var written := _frame.label(
				case,
				part[1],
				PRIZE_WIDTH,
				HORIZONTAL_ALIGNMENT_LEFT,
				part[2],
				"0",
				false,
				PRIZE_HEIGHT
			)
			written.name = part[0]
	_goals = _clip("Goals", Rect2(GOALS_RECT.position, Vector2(GOALS_RECT.size.x, GOALS_SHUT)))
	_goals.visible = false
	_goal_text = _frame.label(
		_goals, Vector2.ZERO, TEXT_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, 0, "0", true, GOAL_LINE
	)
	_unwrap(_goal_text)
	_goal_text.name = "Text"
	_goal_top = _goal_text.position.y
	# `quest/arrow_choice` turned a quarter left about its top right corner,
	# and a quarter right about its bottom left one, as the reference.
	_goal_up = _frame.sprite(_goals, "quest/arrow_choice", GOAL_UP_AT)
	_goal_up.name = "Up"
	_goal_up.pivot_offset = Vector2(_goal_up.size.x, 0)
	_goal_up.position -= _goal_up.pivot_offset
	_goal_up.rotation = -PI / 2
	_goal_down = _frame.sprite(_goals, "quest/arrow_choice", GOAL_DOWN_AT)
	_goal_down.name = "Down"
	_goal_down.pivot_offset = Vector2(0, _goal_down.size.y)
	_goal_down.position -= _goal_down.pivot_offset
	_goal_down.rotation = PI / 2


## A button of a list of `of`: its window (`quest/win_finished` for the
## quests finished), cut to its folded height, its border, the quest's name.
func _make_button(parent: Control, of: StringName) -> Control:
	var button := Control.new()
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(button)
	button.name = "Button%d" % (parent.get_child_count() - 1)
	var window := _frame.sprite(button, "", Vector2.ZERO)
	window.name = "Frame"
	var sheet := _frame.picture("quest/win_finished" if of == FINISHED else "quest/win_active")
	if sheet != null:
		var cut := AtlasTexture.new()
		cut.atlas = sheet
		cut.region = Rect2(0, 0, sheet.get_width(), FOLDED_HEIGHT)
		window.texture = cut
		window.size = cut.region.size
		# The pointer finds the button by its window's size.
		button.size = window.size
	_frame.sprite(button, "quest/win_border", Vector2(0, BORDER_Y)).name = "Border"
	var title := _frame.label(
		button, TITLE_AT, TITLE_WIDTH, HORIZONTAL_ALIGNMENT_LEFT, TITLE_COLOR, "0", false, 13
	)
	title.name = "Title"
	return button


## A button given quest `id` (shown, named) or none (hidden), as the
## reference's `quest=`.
func _set_quest(button: Control, id: StringName) -> void:
	button.visible = not id.is_empty()
	button.set_meta(&"quest", id)
	if id.is_empty():
		return
	var title := button.get_node(^"Title") as Label
	title.text = services.texts.label(quests.quest(id).name)
	_Look.follow_shadow(title)


## The category's name, its arrows, the scroll bar and the arrow.
func _show_category_parts() -> void:
	var at := CATEGORIES.find(category)
	_category_text.text = services.texts.label(category_texts.get(category, String(category)))
	_Look.follow_shadow(_category_text)
	_left.visible = at > 0
	_right.visible = at < CATEGORIES.size() - 1
	_arrow.visible = deck() != null
	# The other lists, see-through, let the pointer through.
	for each: StringName in _decks:
		_decks[each].mouse_behavior_recursive = (
			Control.MOUSE_BEHAVIOR_INHERITED
			if each == category
			else Control.MOUSE_BEHAVIOR_DISABLED
		)
	_show_scroll()


## Shown with two quests or more, its button at `4 + 153 × index / (count −
## 1)`, rounded down.
func _show_scroll() -> void:
	var count := listed().size()
	_scroll.visible = count > 1
	_thumb.position.y = SCROLL_TOP + SCROLL_LENGTH * index() / maxi(count - 1, 1)


## The quest unfolding: its description, the goal still to do, its
## earnings from their first page, its goals from their first line.
func _show_quest() -> void:
	var id := selected()
	_description.text = _Text.wrapped(
		look, services.texts.label(quests.quest(id).description), TEXT_WIDTH
	)
	_Look.follow_shadow(_description)
	_next.text = next_goal(id)
	_Look.follow_shadow(_next)
	var lines: Array[String] = []
	for goal: Dictionary in goals(id):
		lines.append(str(goal["text"]))
	_goal_text.text = _Text.wrapped(look, "\n".join(lines), TEXT_WIDTH)
	_Look.follow_shadow(_goal_text)


## The four cases of the earnings' page shown, those past the last empty.
func _show_prizes() -> void:
	var all := earnings(selected())
	for at in PRIZE_CASES.size():
		var case := _prizes.get_node(NodePath("Case%d" % at))
		var place := earnings_page * earnings_per_page + at
		var earning: Dictionary = all[place] if place < all.size() else {}
		(case.get_node(^"Icon") as TextureRect).texture = (
			_LevelUp.first_drawing(earning["icon"]) if not earning.is_empty() else null
		)
		var count := case.get_node(^"Count") as Label
		count.text = (
			services.texts.label(prize_count_text, {"count": earning["count"]})
			if not earning.is_empty()
			else ""
		)
		_Look.follow_shadow(count)
		var named := case.get_node(^"Name") as Label
		named.text = str(earning.get("name", ""))
		_Look.follow_shadow(named)


## Folded: confirm's word and cancel's; unfolded: the view key's (the next
## part's name) and cancel's.
func _show_keys() -> void:
	if unfolded:
		var next := VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()]
		_frame.set_keys([null, view_texts.get(next, String(next)), null, back_text])
	else:
		_frame.set_keys([select_text, null, null, quit_text])


## `button` from y `from` to `to` in `seconds` (< 0: as long as unfolding),
## its opacity from `from_alpha` to `to_alpha` (< 0: kept), hidden once
## faded out, then at `after` (< 0: where it is).
func _slide(
	button: Control,
	from: float,
	to: float,
	seconds: float,
	from_alpha := -1,
	to_alpha := -1,
	after := -1.0
) -> void:
	if to_alpha > 0:
		button.visible = true
	_play(
		0.0,
		UNFOLD_SECONDS if seconds < 0.0 else seconds,
		func(done: float) -> void:
			button.position.y = int(from + (to - from) * done)
			if to_alpha >= 0:
				_fade(button, from_alpha, to_alpha, done)
			if done >= 1.0 and to_alpha == 0:
				button.visible = false
			if done >= 1.0 and after >= 0.0:
				button.position.y = after
	)


## An animation: after `wait` seconds, `step` given how far it is, eased
## as the reference's smooth moves, until `length` seconds pass; started
## at once (its first step now) unless it waits.
func _play(wait: float, length: float, step: Callable) -> void:
	var play := {"wait": wait, "length": length, "time": 0.0, "step": step, "fresh": true}
	busy = true
	if wait > 0.0 or not _apply(play):
		_plays.append(play)


## Steps `play`; true once it is over.
func _apply(play: Dictionary) -> bool:
	var spent: float = play["time"] - play["wait"]
	if spent < 0.0:
		return false
	var length: float = play["length"]
	# Over once its time is spent, a frame's sum of fractions short or not.
	var done := 1.0 if spent >= length - TIME_SLACK else clampf(spent / length, 0.0, 1.0)
	var step: Callable = play["step"]
	if step.is_valid():
		step.call(_FieldMove.smooth(done))
	return done >= 1.0


## `node`'s opacity from `from` to `to` (0 to 255), `done` of the way,
## rounded down as the reference.
static func _fade(node: CanvasItem, from: int, to: int, done: float) -> void:
	node.modulate.a = int(from + (to - from) * done) / 255.0


## A window cutting what it holds to `rect`.
func _clip(clip_name: String, rect: Rect2) -> Control:
	var made := Control.new()
	made.name = clip_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.clip_contents = true
	made.position = rect.position
	made.size = rect.size
	add_child(made)
	return made


## Broken into lines by `wrapped`, as the reference breaks them.
static func _unwrap(written: Label) -> void:
	written.autowrap_mode = TextServer.AUTOWRAP_OFF
	for copy: Node in written.get_children():
		(copy as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
