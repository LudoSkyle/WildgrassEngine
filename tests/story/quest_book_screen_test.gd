extends GdUnitTestSuite

# The quest book (feature 7) in Godot's theme: its categories, its list
# running under the quest chosen, a quest unfolded in three parts, its keys
# and their one sound, as the reference.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for spec: Array in [[&"potion", "Potion"], [&"poke_ball", "Poké Ball"]]:
		var item := WgItem.new()
		item.id = spec[0]
		item.name = spec[1]
		item.icon = PlaceholderTexture2D.new()
		_world.items.register(item)
	for spec: Array in [[&"pikachu", 25], [&"eevee", 133]]:
		var species := WgSpecies.new()
		species.id = spec[0]
		species.name = String(spec[0]).capitalize()
		species.number = spec[1]
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		species.forms.append(form)
		_world.species.register(species)
	var type := WgType.new()
	type.id = &"fire"
	type.name = "Fire"
	_world.types.register(type)
	var nature := WgNature.new()
	nature.id = &"calm"
	nature.name = "Calm"
	_world.natures.register(nature)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func _quest(
	id: StringName, primary := true, goals: Array = [], earned: Array = []
) -> WgQuest:
	var quest := WgQuest.new()
	quest.id = id
	quest.name = String(id).capitalize()
	quest.description = "About " + String(id)
	quest.primary = primary
	for goal: WgQuestObjective in goals:
		quest.objectives.append(goal)
	for earning: WgQuestEarning in earned:
		quest.earnings.append(earning)
	return quest


static func _goal(kind: StringName, target := "", amount := 1, hidden := false) -> WgQuestObjective:
	var goal := WgQuestObjective.new()
	goal.kind = kind
	goal.target = target
	goal.amount = amount
	goal.hidden = hidden
	return goal


static func _earning(kind: StringName, args: Array) -> WgQuestEarning:
	var earning := WgQuestEarning.new()
	earning.kind = kind
	earning.args = args
	return earning


## Registers and starts each quest, in order.
func _start(found: Array[WgQuest]) -> void:
	for quest in found:
		_world.quests.register(quest)
		_world.quests.start(quest.id)


func _open() -> WgQuestBookScreen:
	return _world.screens.open(&"quests", {}) as WgQuestBookScreen


## Presses `action`; true if it was taken quietly.
func _press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)
	return event.has_meta(&"quiet")


func _label(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


## The cards shown, their quests' names.
func _cards(screen: WgQuestBookScreen) -> Array[String]:
	var names: Array[String] = []
	for card: Node in screen.get_node("List/Rows").get_children():
		if card is Button and (card as Button).visible:
			names.append((card as Button).text)
	return names


## The lines of the unfolded part's goals, arrows first and last.
func _lines(screen: WgQuestBookScreen) -> Array[String]:
	var lines: Array[String] = []
	for line: Node in screen.get_node("List/Rows/Details/Box/Goals").get_children():
		lines.append((line as Label).text)
	return lines


func _earning_cases(screen: WgQuestBookScreen) -> Array[String]:
	var cases: Array[String] = []
	for case: Node in screen.get_node("List/Rows/Details/Box/Earnings").get_children():
		cases.append((case.get_child(1) as Label).text)
	return cases


func test_the_quests_are_listed_by_category_in_the_order_they_came_to_it() -> void:
	_start(
		[
			_quest(&"bell", true, [_goal(&"custom")]),
			_quest(&"berry", false, [_goal(&"custom")]),
			_quest(&"cave", true, [_goal(&"custom")]),
			_quest(&"lake", true, [_goal(&"custom")]),
			_quest(&"ruins", false, [_goal(&"custom")]),
		]
	)
	var quests := _world.quests
	quests.complete(&"cave", 0)
	quests.fail(&"lake")
	quests.complete(&"bell", 0)
	quests.fail(&"ruins")
	# Failed, started again: last of the active ones.
	quests.start(&"lake")
	var screen := _open()
	assert_array(screen.listed(&"primary")).is_equal([&"lake"])
	assert_array(screen.listed(&"secondary")).is_equal([&"berry"])
	assert_array(screen.listed(&"finished")).is_equal([&"cave", &"bell"])
	assert_array(screen.listed(&"failed")).is_equal([&"ruins"])


func test_left_and_right_go_through_the_categories_never_round_quietly() -> void:
	_start([_quest(&"bell", true, [_goal(&"custom")]), _quest(&"berry", false, [_goal(&"custom")])])
	var screen := _open()
	assert_str(_label(screen, "Header/Category")).is_equal("Main Quests")
	assert_bool((screen.get_node("Header/Left") as Label).visible).is_false()
	assert_bool(_press("ui_left")).is_true()
	assert_str(screen.category).is_equal("primary")
	for expected: Array in [
		["secondary", "Side Quests", ["Berry"]],
		["finished", "Completed", []],
		["failed", "Failed Quests", []],
		["failed", "Failed Quests", []],
	]:
		assert_bool(_press("ui_right")).is_true()
		assert_array([screen.category, _label(screen, "Header/Category"), _cards(screen)]).is_equal(
			expected
		)
	assert_bool((screen.get_node("Header/Left") as Label).visible).is_true()
	assert_bool((screen.get_node("Header/Right") as Label).visible).is_false()
	_press("ui_left")
	assert_bool((screen.get_node("Header/Right") as Label).visible).is_true()


func test_up_and_down_move_the_list_under_the_quest_chosen_stopping_at_its_ends() -> void:
	var found: Array[WgQuest] = []
	for at in 9:
		found.append(_quest(StringName("q%d" % at), true, [_goal(&"custom")]))
	_start(found)
	var screen := _open()
	var bar := screen.get_node("List/Bar") as ScrollBar
	assert_array(_cards(screen)).is_equal(["Q 0", "Q 1", "Q 2", "Q 3", "Q 4", "Q 5", "Q 6"])
	assert_bool(bar.visible).is_true()
	assert_bool(_press("ui_up")).is_true()
	assert_int(screen.index()).is_equal(0)
	assert_bool(_press("ui_down")).is_true()
	assert_str(screen.selected()).is_equal("q1")
	assert_array(_cards(screen)).is_equal(["Q 1", "Q 2", "Q 3", "Q 4", "Q 5", "Q 6", "Q 7"])
	assert_bool((screen.get_node("List/Rows").get_child(0) as Button).button_pressed).is_true()
	for _step in 10:
		_press("ui_down")
	assert_int(screen.index()).is_equal(8)
	assert_array(_cards(screen)).is_equal(["Q 8"])
	assert_float(bar.value).is_equal(8.0)
	# Each category keeps its place.
	_press("ui_right")
	_press("ui_left")
	assert_int(screen.index()).is_equal(8)
	# One quest: no bar.
	screen.close()
	_world.quests.forget(&"q0")
	for at in range(2, 9):
		_world.quests.forget(StringName("q%d" % at))
	assert_bool((_open().get_node("List/Bar") as ScrollBar).visible).is_false()


func test_confirm_unfolds_the_view_key_turns_its_parts_cancel_folds_then_closes() -> void:
	_start(
		[
			_quest(&"bell", true, [_goal(&"speak_to", "Ann")], [_earning(&"money", [500])]),
			_quest(&"cave", true, [_goal(&"custom")]),
		]
	)
	var screen := _open()
	var details := screen.get_node("List/Rows/Details") as Control
	assert_bool(details.visible).is_false()
	assert_str(_label(screen, "Keys")).is_equal("A Select   B Quit")
	# Folded, the view key does nothing.
	assert_bool(_press("ui_focus_next")).is_true()
	assert_str(screen.view).is_equal("description")
	assert_bool(_press("ui_accept")).is_true()
	assert_bool(details.visible).is_true()
	# Under the first card.
	assert_int(details.get_index()).is_equal(1)
	assert_str(_label(screen, "List/Rows/Details/Box/Description")).is_equal("About bell")
	assert_str(_label(screen, "Keys")).is_equal("X Earnings   B Back")
	for expected: Array in [
		["earnings", "X Goals   B Back"],
		["goals", "X Description   B Back"],
		["description", "X Earnings   B Back"],
		["earnings", "X Goals   B Back"],
	]:
		assert_bool(_press("ui_focus_next")).is_true()
		assert_array([screen.view, _label(screen, "Keys")]).is_equal(expected)
	assert_bool((screen.get_node("List/Rows/Details/Box/Description") as Label).visible).is_false()
	# Unfolded, the category and the list stay.
	_press("ui_right")
	assert_str(screen.category).is_equal("primary")
	assert_bool(screen.change_category(1)).is_false()
	assert_bool(screen.move(1)).is_false()
	assert_array([screen.category, screen.selected()]).is_equal([&"primary", &"bell"])
	assert_bool(_press("ui_cancel")).is_true()
	assert_bool(screen.unfolded).is_false()
	assert_bool(screen.is_closed()).is_false()
	# The part stays for the next unfolding.
	_press("ui_accept")
	assert_str(screen.view).is_equal("earnings")
	_press("ui_cancel")
	assert_bool(_press("ui_cancel")).is_false()
	assert_bool(screen.is_closed()).is_true()


func test_a_category_without_quests_shows_none_and_unfolds_nothing() -> void:
	var screen := _open()
	assert_array(_cards(screen)).is_empty()
	assert_bool(_press("ui_accept")).is_true()
	assert_bool(screen.unfolded).is_false()
	assert_bool(_press("ui_down")).is_true()
	assert_str(screen.selected()).is_empty()


func test_the_goals_shown_leave_the_hidden_out_each_done_marked_the_next_under_each_part() -> void:
	var goals := [
		_goal(&"speak_to", "Ann"),
		_goal(&"custom", "1", 1, true),
		_goal(&"obtain_item", "potion", 3),
	]
	_start([_quest(&"bell", true, goals)])
	_world.quests.complete(&"bell", 0)
	_world.quests.add(&"bell", 2, 1)
	var screen := _open()
	_press("ui_accept")
	assert_array(screen.goals(&"bell")).is_equal(
		[{"text": "Speak to Ann", "done": true}, {"text": "Find 3 Potion (1)", "done": false}]
	)
	for view in 3:
		assert_str(_label(screen, "List/Rows/Details/Box/Next")).is_equal("Find 3 Potion (1)")
		_press("ui_focus_next")
	_press("ui_focus_next")
	_press("ui_focus_next")
	assert_array(_lines(screen)).is_equal(["", "✓ Speak to Ann", "Find 3 Potion (1)", ""])
	# Revealed, it shows; all done, no next goal.
	_world.quests.reveal(&"bell", 1)
	_world.quests.complete(&"bell", 1)
	assert_int(screen.goals(&"bell").size()).is_equal(3)
	_world.quests.add(&"bell", 2, 2)
	assert_str(screen.next_goal(&"bell")).is_empty()
	# A look without marks.
	screen.done_mark = ""
	for _view in 3:
		_press("ui_focus_next")
	assert_array(_lines(screen).slice(1, 2)).is_equal(["Speak to Ann"])


func test_each_kind_of_goal_says_its_line() -> void:
	var named := _goal(&"speak_to", "3")
	named.name = "Ann"
	var conditioned := _goal(&"catch_pokemon", "", 2)
	conditioned.conditions = {"number": 25, "types": ["fire"], "nature": "calm", "level": 5}
	var leveled := _goal(&"catch_pokemon")
	leveled.conditions = {"min_level": 10, "max_level": 20}
	var at_most := _goal(&"catch_pokemon")
	at_most.conditions = {"max_level": 30}
	var own := _goal(&"custom", "1")
	own.text = "Ring the bell"
	var goals := [
		named,
		_goal(&"speak_to", "Bob"),
		_goal(&"obtain_item", "poke_ball", 2),
		_goal(&"see_pokemon", "eevee"),
		_goal(&"beat_pokemon", "pikachu", 3),
		conditioned,
		leveled,
		at_most,
		_goal(&"beat_npc", "Ann"),
		_goal(&"beat_npc", "Ann", 2),
		_goal(&"obtain_egg"),
		_goal(&"obtain_egg", "", 2),
		_goal(&"hatch_egg"),
		_goal(&"hatch_egg", "", 3),
		own,
		_goal(&"dance", "tango"),
	]
	_start([_quest(&"bell", true, goals)])
	_world.quests.add(&"bell", 2, 5)
	var screen := _open()
	var said: Array[String] = []
	for at in goals.size():
		said.append(screen.goal_text(&"bell", at))
	(
		assert_array(said)
		. is_equal(
			[
				"Speak to Ann",
				"Speak to Bob",
				"Find 2 Poké Ball (2)",
				"See a Eevee",
				"Defeat 3 Pikachu (0)",
				"Catch 2 Pikachu of type Fire with the nature Calm at level 5 (0)",
				"Catch 1 Pokémon of level 10 at least up to level 20 (0)",
				"Catch 1 Pokémon of level 30 at most (0)",
				"Beat Ann",
				"Beat Ann 2 times (0)",
				"Find an egg",
				"Find 2 eggs (0)",
				"Hatch an egg",
				"Hatch 3 eggs (0)",
				"Ring the bell",
				"wg.quests.goal.dance",
			]
		)
	)


func test_the_goals_lines_move_until_the_last_shows_each_arrow_while_they_can_go_its_way() -> void:
	var goals := []
	for at in 5:
		goals.append(_goal(&"speak_to", "P%d" % at))
	_start([_quest(&"bell", true, goals), _quest(&"bell2", true, goals.slice(0, 4))])
	var screen := _open()
	_press("ui_accept")
	# Folded part's lines do not move outside the goals.
	assert_bool(_press("ui_down")).is_true()
	assert_int(screen.goals_top).is_equal(0)
	_press("ui_focus_next")
	_press("ui_focus_next")
	assert_array(_lines(screen)).is_equal(
		["", "Speak to P0", "Speak to P1", "Speak to P2", "Speak to P3", "▼"]
	)
	# The list's edge steps the list only, never the goals unfolded.
	var last := screen._cards[-1] as Control
	Mouse.move_onto(last, Vector2(4, last.size.y - 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_int(screen.goals_top).is_equal(0)
	assert_bool(_press("ui_down")).is_true()
	assert_array(_lines(screen)).is_equal(
		["▲", "Speak to P1", "Speak to P2", "Speak to P3", "Speak to P4", ""]
	)
	_press("ui_down")
	assert_int(screen.goals_top).is_equal(1)
	_press("ui_up")
	_press("ui_up")
	assert_int(screen.goals_top).is_equal(0)
	# Unfolded again: from the first line; four goals: no arrow.
	_press("ui_down")
	_press("ui_cancel")
	_press("ui_accept")
	assert_int(screen.goals_top).is_equal(0)
	_press("ui_cancel")
	_press("ui_down")
	_press("ui_accept")
	assert_array(_lines(screen)).is_equal(
		["", "Speak to P0", "Speak to P1", "Speak to P2", "Speak to P3", ""]
	)


func test_up_and_down_go_again_while_held_only_folded() -> void:
	_start([_quest(&"bell", true, [_goal(&"custom")])])
	var screen := _open()
	(
		assert_array([screen._repeats("up"), screen._repeats("down"), screen._repeats("left")])
		. is_equal([true, true, false])
	)
	screen.unfold()
	assert_array([screen._repeats("up"), screen._repeats("down")]).is_equal([false, false])


func test_the_earnings_show_their_name_icon_and_count_four_a_page() -> void:
	var earned := [
		_earning(&"money", [500]),
		_earning(&"item", ["poke_ball", 10]),
		_earning(&"item", ["potion"]),
		_earning(&"pokemon", [{"id": "pikachu", "level": 5}]),
		_earning(&"egg", ["eevee"]),
		_earning(&"badge", ["volcano"]),
	]
	_start([_quest(&"bell", true, [_goal(&"custom")], earned)])
	var screen := _open()
	screen.money_icon = PlaceholderTexture2D.new()
	var shown := screen.earnings(&"bell")
	var said := shown.map(func(case: Dictionary) -> Array: return [case["name"], case["count"]])
	(
		assert_array(said)
		. is_equal(
			[
				["Money", 500],
				["Poké Ball", 10],
				["Potion", 1],
				["Pikachu", 1],
				["Egg", 1],
				["badge", 1],
			]
		)
	)
	assert_object(shown[0]["icon"]).is_same(screen.money_icon)
	assert_object(shown[1]["icon"]).is_same(_world.items.find(&"poke_ball").icon)
	assert_object(shown[5]["icon"]).is_null()
	_press("ui_accept")
	_press("ui_focus_next")
	assert_array(_earning_cases(screen)).is_equal(
		["x500 Money", "x10 Poké Ball", "x1 Potion", "x1 Pikachu"]
	)
	assert_bool(_press("ui_right")).is_true()
	assert_array(_earning_cases(screen)).is_equal(["x1 Egg", "x1 badge"])
	# Round, both ways.
	_press("ui_right")
	assert_int(screen.earnings_page).is_equal(0)
	_press("ui_left")
	assert_int(screen.earnings_page).is_equal(1)
	# Unfolded again: the first page.
	_press("ui_cancel")
	_press("ui_accept")
	assert_int(screen.earnings_page).is_equal(0)


func test_earnings_filling_their_pages_get_no_empty_page_and_four_do_not_turn() -> void:
	var eight := []
	for at in 8:
		eight.append(_earning(&"money", [at]))
	_start(
		[
			_quest(&"bell", true, [_goal(&"custom")], eight),
			_quest(&"cave", true, [_goal(&"custom")], eight.slice(0, 4)),
		]
	)
	var screen := _open()
	assert_int(screen.earnings_pages(&"bell")).is_equal(2)
	_press("ui_accept")
	_press("ui_focus_next")
	_press("ui_right")
	_press("ui_right")
	assert_int(screen.earnings_page).is_equal(0)
	_press("ui_cancel")
	_press("ui_down")
	_press("ui_accept")
	assert_int(screen.earnings_pages(&"cave")).is_equal(1)
	assert_bool(screen.turn_earnings(1)).is_false()
	assert_int(screen.earnings_page).is_equal(0)


func test_while_a_look_animates_keys_are_taken_and_do_nothing() -> void:
	_start([_quest(&"bell", true, [_goal(&"custom")]), _quest(&"cave", true, [_goal(&"custom")])])
	var screen := _open()
	screen.busy = true
	for action: String in ["ui_down", "ui_accept", "ui_right", "ui_cancel"]:
		assert_bool(_press(action)).is_true()
	assert_array([screen.index(), screen.unfolded, screen.category, screen.is_closed()]).is_equal(
		[0, false, &"primary", false]
	)
	# Other keys are not the book's.
	screen.busy = false
	var other := InputEventKey.new()
	other.keycode = KEY_F12
	other.pressed = true
	assert_bool(screen._on_input(other)).is_false()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


# Feature 45: the pointer moves the list to the quest under it, a click
# unfolds it; the arrows change category; the wheel and the right button
# are keys.
func test_the_pointer_moves_the_list_to_a_quest_a_click_unfolds_it() -> void:
	var found: Array[WgQuest] = []
	for at in 9:
		found.append(_quest(StringName("q%d" % at), true, [_goal(&"custom")]))
	found.append(_quest(&"berry", false, [_goal(&"custom")]))
	_start(found)
	var screen := _open()
	await get_tree().process_frame
	# The chosen quest heads the list: over another, nothing.
	Mouse.move_onto(screen._cards[2])
	assert_str(screen.selected()).is_equal("q0")
	# Resting at the list's bottom edge: the next quest, a step at a time.
	var last := screen._cards[-1] as Control
	Mouse.move_onto(last, Vector2(4, last.size.y - 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_str(screen.selected()).is_equal("q1")
	Mouse.move_onto(screen._cards[0])
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_str(screen.selected()).is_equal("q3")
	Mouse.press_on(screen._cards[1])
	assert_str(screen.selected()).is_equal("q4")
	assert_bool(screen.unfolded).is_true()
	await get_tree().process_frame
	Mouse.move_onto(screen._cards[0])
	screen.point_at(2)
	assert_str(screen.selected()).is_equal("q4")
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.unfolded).is_false()
	screen.point_at(6)
	assert_str(screen.selected()).is_equal("q4")
	screen.click_on(5)
	assert_bool(screen.unfolded).is_false()
	Mouse.press_on(screen.get_node("Header/Right") as Control)
	assert_str(screen.category).is_equal("secondary")
	Mouse.press_on(screen.get_node("Header/Left") as Control)
	assert_str(screen.category).is_equal("primary")
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()
