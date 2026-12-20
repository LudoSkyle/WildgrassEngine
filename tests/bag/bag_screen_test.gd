extends GdUnitTestSuite

# The bag screen (feature 8): its list and pockets, the cursor, the Cancel
# line, the place kept for each mode, the description shown or hidden.

const World := preload("res://tests/support/bag_screen_world.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_it_shows_a_pocket_with_counts_and_turns_round_the_pockets_the_cursor_at_the_top() -> void:
	_world.bag.add(&"potion", 3)
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")
	var screen := _world.open()
	assert_str(_world.pocket_name(screen)).is_equal("Medicine")
	(
		assert_float(
			(
				((screen.get_node("Panel") as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat)
				. bg_color
				. a
			)
		)
		. is_equal(1.0)
	)
	assert_array(_world.rows(screen)).is_equal([["Potion", "×3"], ["Antidote", "×1"]])
	assert_int((screen.get_node("Box/List") as Tree).get_column_width(1)).is_equal(40)
	assert_object(_icon(screen)).is_same(_world.potion_icon)
	assert_str(_description(screen)).is_equal("Heals 20 HP.")
	_world.press("ui_down")
	assert_str(screen.selected()).is_equal("antidote")
	assert_str(_world.selected_row(screen)).is_equal("Antidote")
	assert_str(_description(screen)).is_equal("Cures poison.")
	# Then the Cancel line, then round to the first, both ways.
	_world.press("ui_down")
	assert_str(screen.selected()).is_empty()
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	assert_object(_icon(screen)).is_null()
	assert_str(_description(screen)).is_empty()
	_world.press("ui_down")
	assert_str(screen.selected()).is_equal("potion")
	_world.press("ui_up")
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	_world.press("ui_up")
	assert_str(screen.selected()).is_equal("antidote")
	_world.press("ui_right")
	assert_str(_world.pocket_name(screen)).is_equal("Key Items")
	assert_array(_world.rows(screen)).is_equal([["Bell", ""]])
	assert_str(screen.selected()).is_equal("bell")
	_world.press("ui_down")
	_world.press("ui_right")
	assert_array(_world.rows(screen)).is_empty()
	assert_str(screen.selected()).is_empty()
	assert_object(_icon(screen)).is_null()
	assert_str(_description(screen)).is_empty()
	_world.press("ui_left")
	assert_str(screen.selected()).is_equal("bell")
	_world.press("ui_right")
	_world.press("ui_right")
	assert_str(screen.selected()).is_equal("potion")
	_world.press("ui_left")
	assert_str(_world.pocket_name(screen)).is_equal("Berries")


func test_a_long_pocket_fills_four_rows_as_the_cursor_moves() -> void:
	for index in 10:
		_world.item(StringName("drink_%d" % index), "Drink %d" % index, &"medicine", "")
		_world.bag.add(StringName("drink_%d" % index), index + 1)
	var screen := _world.open()
	var rows := (screen.get_node("Box/List") as Tree).get_root().get_children()
	assert_array(_view(screen)).is_equal(
		[["[Drink 0]", "Drink 1", "Drink 2", "Drink 3"], [0.0, 4.0, 11.0]]
	)
	assert_array(screen.shown()).is_equal([&"drink_0", &"drink_1", &"drink_2", &"drink_3"])
	# The view moves as little as it can to keep the cursor in it.
	for _step in 7:
		_world.press("ui_down")
	assert_array(_view(screen)).is_equal(
		[["Drink 4", "Drink 5", "Drink 6", "[Drink 7]"], [4.0, 4.0, 11.0]]
	)
	assert_array(screen.shown()).is_equal([&"drink_4", &"drink_5", &"drink_6", &"drink_7"])
	assert_str(screen.selected()).is_equal("drink_7")
	assert_str((screen.get_node("Box/List") as Tree).get_root().get_child(3).get_text(1)).is_equal(
		"×8"
	)
	_world.press("ui_up")
	_world.press("ui_up")
	assert_array(_view(screen)[0]).is_equal(["Drink 4", "[Drink 5]", "Drink 6", "Drink 7"])
	# The same rows, filled again.
	assert_array((screen.get_node("Box/List") as Tree).get_root().get_children()).is_equal(rows)
	# Another pocket starts at its top; a short one hides the bar.
	_world.bag.add(&"bell")
	_world.press("ui_right")
	assert_array(_view(screen)).is_equal([["[Bell]", "Cancel"], []])
	_world.press("ui_left")
	assert_array(_view(screen)[0]).is_equal(["[Drink 0]", "Drink 1", "Drink 2", "Drink 3"])
	for _step in 5:
		_world.press("ui_down")
	assert_array(_view(screen)[0]).is_equal(["Drink 2", "Drink 3", "Drink 4", "[Drink 5]"])
	# The bag changing keeps the view where it was.
	_world.bag.add(&"drink_9")
	assert_array(_view(screen)[0]).is_equal(["Drink 2", "Drink 3", "Drink 4", "[Drink 5]"])
	# A long pocket turned to shows from its top.
	for index in 6:
		_world.item(StringName("berry_%d" % index), "Berry %d" % index, &"berries", "")
		_world.bag.add(StringName("berry_%d" % index))
	# Berries are left of Medicine, the pockets going round.
	_world.press("ui_left")
	for _step in 3:
		_world.press("ui_down")
	_world.press("ui_right")
	assert_array(_view(screen)[0]).is_equal(["[Drink 0]", "Drink 1", "Drink 2", "Drink 3"])
	_world.press("ui_left")
	assert_array(_view(screen)[0]).is_equal(["[Berry 0]", "Berry 1", "Berry 2", "Berry 3"])
	# Round past the top: the Cancel line, last, in view.
	_world.press("ui_up")
	assert_array(_view(screen)).is_equal(
		[["Berry 3", "Berry 4", "Berry 5", "[Cancel]"], [3.0, 4.0, 7.0]]
	)
	assert_str(screen.selected()).is_empty()
	assert_str((screen.get_node("Box/List") as Tree).get_root().get_child(3).get_text(1)).is_empty()


func test_four_rows_fit_the_list_beside_the_bar() -> void:
	for index in 10:
		_world.item(StringName("drink_%d" % index), "Drink %d" % index, &"medicine", "")
		_world.bag.add(StringName("drink_%d" % index), index + 1)
	var screen := _world.open()
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	var rows := tree.get_root().get_children()
	assert_float(tree.get_item_area_rect(rows[-1]).end.y).is_less_equal(tree.size.y)
	var bar := screen.get_node("Box/List/Bar") as Control
	assert_float(tree.get_item_area_rect(rows[0], 1).end.x).is_less_equal(bar.position.x)


func test_a_long_count_widens_its_column() -> void:
	_world.sandbox.write_json(
		"config/bag.json", {"max_count": 0, "pockets": [{"id": "medicine", "name": "Medicine"}]}
	)
	_world.bag.add(&"potion", 5000)
	var tree := _world.open().get_node("Box/List") as Tree
	var shown := (
		tree
		. get_theme_font(&"font")
		. get_string_size(
			"×5000", HORIZONTAL_ALIGNMENT_LEFT, -1, tree.get_theme_font_size(&"font_size")
		)
		. x
	)
	assert_int(tree.get_column_width(1)).is_greater(int(shown))


func test_it_follows_the_bag_while_open() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	var screen := _world.open()
	_world.press("ui_down")
	_world.bag.remove(&"antidote")
	assert_array(_world.rows(screen)).is_equal([["Potion", "×1"]])
	# Its line is now the Cancel line, as the reference's.
	assert_str(screen.selected()).is_empty()
	_world.bag.add(&"potion", 4)
	assert_array(_world.rows(screen)).is_equal([["Potion", "×5"]])


func test_opened_by_name_alone_it_uses_the_engine_s_services() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_str(engine.screens.scene_path(&"bag")).is_equal(
		"res://addons/wildgrass/bag/bag_screen.tscn"
	)
	var screen := engine.screens.open(&"bag") as WgBagScreen
	assert_object(screen.bag).is_same(engine.bag)
	assert_object(screen.dialogue).is_same(engine.dialogue)
	assert_object(screen.texts).is_same(engine.texts)
	assert_str(screen.pocket).is_equal("medicine")
	screen.close()
	# The engine's bag outlives the test: the place it kept goes with it.
	engine.bag.reset()


func test_a_bag_with_no_pocket_is_logged_and_shows_nothing() -> void:
	_world.sandbox.write_json("config/bag.json", {"pockets": []})
	assert_bool(_world.open().is_closed()).is_true()
	assert_object(_world.screens.top()).is_null()
	assert_array(_world.logged).is_equal(["WARN the bag has no pocket to show"])


func test_it_opens_where_it_was_left_in_its_mode() -> void:
	_bell_and_potions()
	var screen := _world.open_in(&"menu")
	assert_str(screen.pocket).is_equal("medicine")
	_world.press("ui_down")
	_world.press("ui_cancel")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 1})
	screen = _world.open_in(&"menu")
	assert_str(screen.selected()).is_equal("antidote")
	_world.press("ui_right")
	_world.press("ui_cancel")
	screen = _world.open_in(&"menu")
	assert_str(screen.pocket).is_equal("key_items")
	assert_str(screen.selected()).is_equal("bell")


func test_each_mode_keeps_its_own_place_and_a_mode_never_opened_starts_on_its_first_pocket(
) -> void:
	_bell_and_potions()
	_world.open_in(&"menu")
	_world.press("ui_left")
	_world.press("ui_cancel")
	var screen := _world.open_in(&"hold")
	assert_str(screen.pocket).is_equal("medicine")
	assert_str(screen.selected()).is_equal("potion")
	_world.press("ui_down")
	_world.press("ui_cancel")
	assert_str(_world.open_in(&"menu").pocket).is_equal("berries")
	_world.press("ui_cancel")
	assert_str(_world.open_in(&"hold").selected()).is_equal("antidote")


func test_a_pocket_asked_wins_and_takes_the_line_only_if_it_is_the_one_left() -> void:
	_bell_and_potions()
	_world.bag.set_place(&"menu", &"medicine", 1)
	var screen := _world.open_in(&"menu", {"pocket": &"key_items"})
	assert_str(screen.pocket).is_equal("key_items")
	_world.press("ui_left")
	assert_str(screen.selected()).is_equal("potion")
	_world.press("ui_cancel")
	_world.bag.set_place(&"menu", &"key_items", 1)
	assert_str(_world.open_in(&"menu", {"pocket": &"medicine"}).selected()).is_equal("potion")
	_world.press("ui_cancel")
	_world.bag.set_place(&"menu", &"medicine", 1)
	assert_str(_world.open_in(&"menu", {"pocket": &"medicine"}).selected()).is_equal("antidote")


func test_a_place_left_no_longer_shown_or_past_the_end_falls_back() -> void:
	_bell_and_potions()
	_world.bag.set_place(&"hold", &"key_items", 0)
	assert_str(_world.open_in(&"hold", {"pockets": ["medicine", "berries"]}).pocket).is_equal(
		"medicine"
	)
	_world.press("ui_cancel")
	_world.bag.set_place(&"menu", &"medicine", 7)
	var screen := _world.open_in(&"menu")
	assert_str(screen.selected()).is_empty()
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	_world.press("ui_cancel")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 2})


func test_not_remembered_it_opens_on_the_first_pocket_at_the_top_and_keeps_nothing() -> void:
	(
		_world
		. sandbox
		. write_json(
			"config/bag.json",
			{
				"remember_place": false,
				"pockets":
				[
					{"id": "medicine", "name": "Medicine"},
					{"id": "key_items", "name": "Key Items"},
				]
			}
		)
	)
	_bell_and_potions()
	_world.bag.set_place(&"menu", &"key_items", 0)
	var screen := _world.open_in(&"menu")
	assert_str(screen.pocket).is_equal("medicine")
	_world.press("ui_down")
	_world.press("ui_cancel")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"key_items", "line": 0})
	_world.bag.set_place(&"menu", &"medicine", 1)
	assert_str(_world.open_in(&"menu").selected()).is_equal("potion")


func test_closed_before_showing_a_pocket_it_keeps_the_place_left() -> void:
	_world.bag.set_place(&"menu", &"medicine", 1)
	_world.sandbox.write_json("config/bag.json", {"pockets": []})
	_world.open_in(&"menu")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 1})


func test_the_cancel_line_closes_the_bag_and_in_the_hold_mode_chooses_nothing() -> void:
	_world.bag.add(&"potion")
	var screen := _world.open()
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 1})
	var hold := _world.open_in(&"hold")
	_world.press("ui_up")
	assert_str(hold.selected()).is_empty()
	_world.press("ui_accept")
	assert_bool(hold.is_closed()).is_true()
	assert_str(hold.result).is_empty()


func test_an_empty_pocket_has_its_cancel_line_alone() -> void:
	var screen := _world.open(&"berries")
	assert_array(_world.rows(screen)).is_empty()
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	_world.press("ui_down")
	_world.press("ui_up")
	assert_str(_world.selected_row(screen)).is_equal("Cancel")
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()


func test_the_info_key_shows_or_hides_the_description_kept_by_the_bag() -> void:
	_world.bag.add(&"potion")
	var screen := _world.open()
	var shown := screen.get_node("Box/Details/Description") as CanvasItem
	assert_bool(shown.visible).is_true()
	var event := InputEventAction.new()
	event.action = "ui_focus_next"
	event.pressed = true
	_world.screens.handle_input(event)
	assert_bool(shown.visible).is_false()
	assert_str(_world.bag.info()).is_equal("compact")
	# Kept as the cursor moves, and at the next opening.
	_world.press("ui_down")
	assert_bool(shown.visible).is_false()
	_world.press("ui_cancel")
	shown = _world.open().get_node("Box/Details/Description") as CanvasItem
	assert_bool(shown.visible).is_false()
	_world.screens.handle_input(event)
	assert_bool(shown.visible).is_true()


func test_a_compact_config_opens_without_the_description_and_an_empty_key_does_nothing() -> void:
	_world.sandbox.write_json(
		"config/bag.json",
		{
			"info": "compact",
			"actions": {"info": ""},
			"pockets": [{"id": "medicine", "name": "Medicine"}]
		}
	)
	_world.bag.add(&"potion")
	var screen := _world.open()
	assert_bool((screen.get_node("Box/Details/Description") as CanvasItem).visible).is_false()
	var event := InputEventAction.new()
	event.action = "ui_focus_next"
	event.pressed = true
	_world.screens.handle_input(event)
	assert_str(_world.bag.info()).is_equal("compact")


func test_the_lines_and_the_pocket_s_name_as_shown() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	var screen := _world.open()
	assert_array(screen.shown_lines()).is_equal(["Potion", "Antidote", "Cancel"])
	assert_str(screen.shown_pocket_name()).is_equal("Medicine")
	screen._start_search()
	assert_array(screen.shown_lines()).is_equal(["Cancel"])
	assert_str(screen.shown_pocket_name()).is_equal("Searching...")


func test_the_pointer_chooses_a_line_a_click_acts_the_wheel_and_right_button_are_keys() -> void:
	for index in 10:
		_world.item(StringName("drink_%d" % index), "Drink %d" % index, &"medicine", "")
		_world.bag.add(StringName("drink_%d" % index))
	_world.bag.add(&"bell")
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var screen := _world.open()
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	var row := func(slot: int) -> Vector2:
		return tree.get_item_area_rect(tree.get_root().get_child(slot)).get_center()
	Mouse.move_onto(tree, row.call(2))
	Mouse.move_onto(tree, row.call(2))
	assert_array([screen.selected(), sounds.played]).is_equal([&"drink_2", [&"cursor"]])
	# The wheel moves as down and up; a row in view the view's line.
	var actions := _world.dialogue.config().actions
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	for _notch in 5:
		assert_bool(_world.screens.handle_pointer_key(wheel, actions)).is_true()
	assert_array(_view(screen)[0]).is_equal(["Drink 4", "Drink 5", "Drink 6", "[Drink 7]"])
	Mouse.move_onto(tree, row.call(0))
	assert_str(screen.selected()).is_equal("drink_4")
	# Past the Cancel line, over the pocket shown, or while letters are typed,
	# nothing.
	screen.point_at(11)
	screen.point_at(-1)
	screen.click_on(11)
	screen.point_at_pocket(screen.pockets.find(&"medicine"))
	screen._start_search()
	_world.type("drink")
	var found := screen.selected()
	screen.point_at(1)
	assert_str(screen.selected()).is_equal(found)
	screen._end_search(&"")
	assert_str(screen.selected()).is_equal("drink_4")
	# Over a pocket, shown; a click on a line asks what to do with it.
	screen.point_at_pocket(screen.pockets.find(&"key_items"))
	assert_str(screen.pocket).is_equal("key_items")
	screen.point_at_pocket(screen.pockets.size())
	screen.point_at_pocket(-1)
	assert_str(screen.pocket).is_equal("key_items")
	Mouse.press_on(tree, row.call(0))
	_world.write()
	assert_str(_world.box_text()).is_equal("Bell is selected.")
	screen.point_at(1)
	screen.point_at_pocket(0)
	assert_array([screen.selected(), screen.pocket]).is_equal([&"bell", &"key_items"])
	_world.pick(_world.choices().size() - 1)
	# A click on the Cancel line, as confirm on it, closes the bag.
	screen.click_on(1)
	assert_bool(screen.is_closed()).is_true()


func test_the_right_button_closes_the_bag() -> void:
	var screen := _world.open()
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	(
		assert_bool(_world.screens.handle_pointer_key(right, _world.dialogue.config().actions))
		. is_true()
	)
	assert_bool(screen.is_closed()).is_true()


func _description(screen: WgBagScreen) -> String:
	return (screen.get_node("Box/Details/Description") as Label).text


func _icon(screen: WgBagScreen) -> Texture2D:
	return (screen.get_node("Box/Details/Icon") as TextureRect).texture


## The names in the list's rows, the selected one in brackets, and the
## scroll bar's place and length when it shows.
func _view(screen: WgBagScreen) -> Array:
	var tree := screen.get_node("Box/List") as Tree
	var names := []
	for row: TreeItem in tree.get_root().get_children():
		names.append(("[%s]" if row.is_selected(0) else "%s") % row.get_text(0))
	var bar := screen.get_node("Box/List/Bar") as ScrollBar
	return [names, [bar.value, bar.page, bar.max_value] if bar.visible else []]


func _bell_and_potions() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)
