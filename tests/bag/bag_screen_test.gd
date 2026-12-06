extends GdUnitTestSuite

signal used_up

const World := preload("res://tests/support/walking_world.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")

var _world: World
var _potion_icon: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.write_json("config/bag.json", {"pockets": [
		{"id": "medicine", "name": "Medicine"},
		{"id": "key_items", "name": "Key Items"},
		{"id": "berries", "name": "Berries"},
	]})
	_potion_icon = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var potion := _item(&"potion", "Potion", &"medicine", "Heals 20 HP.")
	potion.plural = "Potions"
	potion.icon = _potion_icon
	potion.usable = true
	_item(&"antidote", "Antidote", &"medicine", "Cures poison.")
	_item(&"bell", "Bell", &"key_items", "It rings.").consumed = false


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, item_name: String, pocket: StringName, description: String) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.name = item_name
	item.pocket = pocket
	item.description = description
	_world.items.register(item)
	return item


func _open(pocket: StringName = &"medicine") -> WgBagScreen:
	return _world.screens.open(&"bag", {"pocket": pocket}) as WgBagScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Writes the message under way at once.
func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)


func _box_text() -> String:
	return _world.dialogue.box.shown_text()


func _choices() -> Array[String]:
	var shown: Array[String] = []
	for child: Node in _world.dialogue.box.get_node("Choices").get_children():
		if (child as Button).visible:
			shown.append((child as Button).text)
	return shown


## The items' rows, the Cancel line aside.
func _rows(screen: WgBagScreen) -> Array:
	var rows := []
	for row: TreeItem in (screen.get_node("Box/List") as Tree).get_root().get_children():
		rows.append([row.get_text(0), row.get_text(1)])
	assert_array(rows.back()).is_equal(["Cancel", ""])
	return rows.slice(0, -1)


func _pocket_name(screen: WgBagScreen) -> String:
	return (screen.get_node("Box/Pocket/Name") as Label).text


func _description(screen: WgBagScreen) -> String:
	return (screen.get_node("Box/Details/Description") as Label).text


func _icon(screen: WgBagScreen) -> Texture2D:
	return (screen.get_node("Box/Details/Icon") as TextureRect).texture


func _selected_row(screen: WgBagScreen) -> String:
	return (screen.get_node("Box/List") as Tree).get_selected().get_text(0)


func test_it_shows_a_pocket_with_counts_and_turns_round_the_pockets_each_keeping_its_cursor() -> void:
	_world.bag.add(&"potion", 3)
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")
	var screen := _open()
	assert_str(_pocket_name(screen)).is_equal("Medicine")
	assert_float(((screen.get_node("Panel") as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color.a).is_equal(1.0)
	assert_array(_rows(screen)).is_equal([["Potion", "×3"], ["Antidote", "×1"]])
	assert_int((screen.get_node("Box/List") as Tree).get_column_width(1)).is_equal(40)
	assert_object(_icon(screen)).is_same(_potion_icon)
	assert_str(_description(screen)).is_equal("Heals 20 HP.")
	_press("ui_down")
	assert_str(screen.selected()).is_equal("antidote")
	assert_str(_selected_row(screen)).is_equal("Antidote")
	assert_str(_description(screen)).is_equal("Cures poison.")
	# Then the Cancel line, then round to the first, both ways.
	_press("ui_down")
	assert_str(screen.selected()).is_empty()
	assert_str(_selected_row(screen)).is_equal("Cancel")
	assert_object(_icon(screen)).is_null()
	assert_str(_description(screen)).is_empty()
	_press("ui_down")
	assert_str(screen.selected()).is_equal("potion")
	_press("ui_up")
	assert_str(_selected_row(screen)).is_equal("Cancel")
	_press("ui_up")
	assert_str(screen.selected()).is_equal("antidote")
	_press("ui_right")
	assert_str(_pocket_name(screen)).is_equal("Key Items")
	assert_array(_rows(screen)).is_equal([["Bell", ""]])
	_press("ui_right")
	assert_array(_rows(screen)).is_empty()
	assert_str(screen.selected()).is_empty()
	assert_object(_icon(screen)).is_null()
	assert_str(_description(screen)).is_empty()
	_press("ui_right")
	assert_str(screen.selected()).is_equal("antidote")
	_press("ui_left")
	assert_str(_pocket_name(screen)).is_equal("Berries")


## The names in the list's rows, the selected one in brackets, and the
## scroll bar's place and length when it shows.
func _view(screen: WgBagScreen) -> Array:
	var tree := screen.get_node("Box/List") as Tree
	var names := []
	for row: TreeItem in tree.get_root().get_children():
		names.append(("[%s]" if row.is_selected(0) else "%s") % row.get_text(0))
	var bar := screen.get_node("Box/List/Bar") as ScrollBar
	return [names, [bar.value, bar.page, bar.max_value] if bar.visible else []]


func test_a_long_pocket_fills_four_rows_as_the_cursor_moves() -> void:
	for index in 10:
		_item(StringName("drink_%d" % index), "Drink %d" % index, &"medicine", "")
		_world.bag.add(StringName("drink_%d" % index), index + 1)
	var screen := _open()
	var rows := (screen.get_node("Box/List") as Tree).get_root().get_children()
	assert_array(_view(screen)).is_equal([["[Drink 0]", "Drink 1", "Drink 2", "Drink 3"], [0.0, 4.0, 11.0]])
	assert_array(screen.shown()).is_equal([&"drink_0", &"drink_1", &"drink_2", &"drink_3"])
	# The view moves as little as it can to keep the cursor in it.
	for _step in 7:
		_press("ui_down")
	assert_array(_view(screen)).is_equal([["Drink 4", "Drink 5", "Drink 6", "[Drink 7]"], [4.0, 4.0, 11.0]])
	assert_array(screen.shown()).is_equal([&"drink_4", &"drink_5", &"drink_6", &"drink_7"])
	assert_str(screen.selected()).is_equal("drink_7")
	assert_str((screen.get_node("Box/List") as Tree).get_root().get_child(3).get_text(1)).is_equal("×8")
	_press("ui_up")
	_press("ui_up")
	assert_array(_view(screen)[0]).is_equal(["Drink 4", "[Drink 5]", "Drink 6", "Drink 7"])
	# The same rows, filled again.
	assert_array((screen.get_node("Box/List") as Tree).get_root().get_children()).is_equal(rows)
	# Another pocket starts at its own cursor; a short one hides the bar.
	_world.bag.add(&"bell")
	_press("ui_right")
	assert_array(_view(screen)).is_equal([["[Bell]", "Cancel"], []])
	_press("ui_left")
	assert_array(_view(screen)[0]).is_equal(["Drink 2", "Drink 3", "Drink 4", "[Drink 5]"])
	# The bag changing keeps the view where it was.
	_world.bag.add(&"drink_9")
	assert_array(_view(screen)[0]).is_equal(["Drink 2", "Drink 3", "Drink 4", "[Drink 5]"])
	# A long pocket turned to shows from its top when its cursor fits.
	for index in 6:
		_item(StringName("berry_%d" % index), "Berry %d" % index, &"berries", "")
		_world.bag.add(StringName("berry_%d" % index))
	# Berries are left of Medicine, the pockets going round.
	_press("ui_left")
	for _step in 3:
		_press("ui_down")
	_press("ui_right")
	assert_array(_view(screen)[0]).is_equal(["Drink 2", "Drink 3", "Drink 4", "[Drink 5]"])
	_press("ui_left")
	assert_array(_view(screen)[0]).is_equal(["Berry 0", "Berry 1", "Berry 2", "[Berry 3]"])
	# Round past the top: the Cancel line, last, in view.
	for _step in 4:
		_press("ui_up")
	assert_array(_view(screen)).is_equal([["Berry 3", "Berry 4", "Berry 5", "[Cancel]"], [3.0, 4.0, 7.0]])
	assert_str(screen.selected()).is_empty()
	assert_str((screen.get_node("Box/List") as Tree).get_root().get_child(3).get_text(1)).is_empty()


func test_four_rows_fit_the_list_beside_the_bar() -> void:
	for index in 10:
		_item(StringName("drink_%d" % index), "Drink %d" % index, &"medicine", "")
		_world.bag.add(StringName("drink_%d" % index), index + 1)
	var screen := _open()
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	var rows := tree.get_root().get_children()
	assert_float(tree.get_item_area_rect(rows[-1]).end.y).is_less_equal(tree.size.y)
	var bar := screen.get_node("Box/List/Bar") as Control
	assert_float(tree.get_item_area_rect(rows[0], 1).end.x).is_less_equal(bar.position.x)


func test_a_long_count_widens_its_column() -> void:
	_world.sandbox.write_json("config/bag.json", {"max_count": 0, "pockets": [{"id": "medicine", "name": "Medicine"}]})
	_world.bag.add(&"potion", 5000)
	var tree := _open().get_node("Box/List") as Tree
	var shown := tree.get_theme_font(&"font").get_string_size("×5000", HORIZONTAL_ALIGNMENT_LEFT, -1, tree.get_theme_font_size(&"font_size")).x
	assert_int(tree.get_column_width(1)).is_greater(int(shown))


func test_it_follows_the_bag_while_open() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	var screen := _open()
	_press("ui_down")
	_world.bag.remove(&"antidote")
	assert_array(_rows(screen)).is_equal([["Potion", "×1"]])
	# Its line is now the Cancel line, as the reference's.
	assert_str(screen.selected()).is_empty()
	_world.bag.add(&"potion", 4)
	assert_array(_rows(screen)).is_equal([["Potion", "×5"]])


func test_an_item_offers_use_with_a_use_toss_when_consumed_and_cancel() -> void:
	_world.items.add_use(&"potion", func(_id: StringName) -> bool: return true)
	_world.bag.add(&"potion", 3)
	_world.bag.add(&"bell")
	var screen := _open()
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Potion is selected.")
	assert_array(_choices()).is_equal(["Use", "Register", "Toss", "Cancel"])
	var details := screen.get_node("Box/Details") as Control
	assert_bool(details.visible).is_false()
	_press("ui_accept")
	assert_array(_rows(screen)).is_equal([["Potion", "×2"]])
	assert_bool(details.visible).is_true()
	await get_tree().process_frame
	screen.close()
	screen = _open(&"key_items")
	assert_str(screen.selected()).is_equal("bell")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Cancel"])


func test_toss_asks_how_many_unless_there_is_one_then_yes_or_no() -> void:
	# Not usable: nothing to register, Toss comes first.
	(_world.items.item(&"potion") as WgItem).usable = false
	_world.bag.add(&"potion", 3)
	_open()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Toss", "Cancel"])
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Toss how many Potions?")
	assert_str((_world.dialogue.box.get_node("Number/Value") as Label).text).is_equal("1")
	_press("ui_up")
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Throw away 2 Potions?")
	_press("ui_accept")
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	await get_tree().process_frame
	_press("ui_accept")
	_write()
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Throw away 1 Potion?")
	_press("ui_down")
	_press("ui_accept")
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_toss_cancelled_at_how_many_takes_nothing_and_asks_nothing_more() -> void:
	# Not usable: nothing to register, Toss comes first.
	(_world.items.item(&"potion") as WgItem).usable = false
	_world.bag.add(&"potion", 3)
	_open()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	_write()
	_press("ui_cancel")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(3)


func test_keys_wait_for_an_item_in_use_then_cancel_closes_and_lets_go_of_the_bag() -> void:
	var listeners := _world.bag.changed.get_connections().size()
	_world.items.add_use(&"potion", func(_id: StringName) -> void:
		await used_up)
	_world.bag.add(&"potion", 3)
	var screen := _open()
	_press("ui_accept")
	_write()
	_press("ui_accept")
	await get_tree().process_frame
	assert_object(_world.screens.top()).is_same(screen)
	_press("ui_accept")
	_press("ui_cancel")
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool(screen.is_closed()).is_false()
	used_up.emit()
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_int(_world.bag.changed.get_connections().size()).is_equal(listeners)


func test_opened_by_name_alone_it_uses_the_engine_s_services() -> void:
	var engine := get_tree().root.get_node("Wildgrass") as _Engine
	assert_str(engine.screens.scene_path(&"bag")).is_equal("res://addons/wildgrass/bag/bag_screen.tscn")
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
	assert_bool(_open().is_closed()).is_true()
	assert_object(_world.screens.top()).is_null()
	assert_array(_world.logged).is_equal(["WARN the bag has no pocket to show"])


func test_the_hold_mode_shows_the_pockets_asked_and_closes_with_an_item_a_pokemon_can_hold() -> void:
	(_world.items.item(&"antidote") as WgItem).holdable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")
	var screen := _world.screens.open(&"bag", {"mode": &"hold", "pockets": ["key_items", "medicine", "nowhere"]}) as WgBagScreen
	assert_array(screen.pockets).is_equal([&"key_items", &"medicine"])
	assert_array(_world.logged.filter(func(line: String) -> bool: return line.contains("no pocket 'nowhere'"))).has_size(1)
	assert_str(_pocket_name(screen)).is_equal("Key Items")
	# Not holdable: refused, nothing asked, still open.
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_world.dialogue.is_open()).is_false()
	_press("ui_right")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	_press("ui_down")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_equal("antidote")
	assert_int(_world.bag.count(&"antidote")).is_equal(1)


func test_the_hold_mode_cancelled_closes_with_no_item() -> void:
	_world.bag.add(&"potion")
	var screen := _world.screens.open(&"bag", {"mode": &"hold"}) as WgBagScreen
	assert_int(screen.pockets.size()).is_equal(3)
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_empty()


func test_the_battle_mode_shows_its_pockets_the_items_for_battles_and_says_a_refusal() -> void:
	_world.bag.config().battle_pockets.assign(["berries", "medicine"])
	(_world.items.item(&"potion") as WgItem).battle_usable = true
	(_world.items.item(&"antidote") as WgItem).battle_usable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.trainer.name = "Red"
	var asked: Array[StringName] = []
	var refusal := func(id: StringName) -> String:
		asked.append(id)
		return "{player} can't use {item} now." if id == &"potion" else ""
	var screen := _open_in(&"battle", {"refusal": refusal})
	assert_array(screen.pockets).is_equal([&"berries", &"medicine"])
	assert_str(_pocket_name(screen)).is_equal("Berries")
	_press("ui_right")
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Red can't use Potion now.")
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(screen.is_closed()).is_false()
	_press("ui_down")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_array(asked).is_equal([&"potion", &"antidote"])
	assert_str(screen.result).is_equal("antidote")
	assert_int(_world.bag.count(&"antidote")).is_equal(1)


func test_the_battle_mode_leaves_out_the_items_not_for_battles_even_found() -> void:
	(_world.items.item(&"antidote") as WgItem).battle_usable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	var screen := _open_in(&"battle")
	assert_array(screen.pockets).is_equal([&"medicine", &"key_items", &"berries"])
	assert_array(screen.shown()).is_equal([&"antidote"])
	# Searched: "o" finds the antidote only.
	screen._start_search()
	_type("o")
	assert_array(_names(screen)).is_equal(["Antidote"])


func _open_in(mode: StringName, more := {}) -> WgBagScreen:
	var args := {"mode": mode}
	args.merge(more)
	return _world.screens.open(&"bag", args) as WgBagScreen


func _bell_and_potions() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")


func test_it_opens_where_it_was_left_in_its_mode() -> void:
	_bell_and_potions()
	var screen := _open_in(&"menu")
	assert_str(screen.pocket).is_equal("medicine")
	_press("ui_down")
	_press("ui_cancel")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 1})
	screen = _open_in(&"menu")
	assert_str(screen.selected()).is_equal("antidote")
	_press("ui_right")
	_press("ui_cancel")
	screen = _open_in(&"menu")
	assert_str(screen.pocket).is_equal("key_items")
	assert_str(screen.selected()).is_equal("bell")


func test_each_mode_keeps_its_own_place_and_a_mode_never_opened_starts_on_its_first_pocket() -> void:
	_bell_and_potions()
	_open_in(&"menu")
	_press("ui_left")
	_press("ui_cancel")
	var screen := _open_in(&"hold")
	assert_str(screen.pocket).is_equal("medicine")
	assert_str(screen.selected()).is_equal("potion")
	_press("ui_down")
	_press("ui_cancel")
	assert_str(_open_in(&"menu").pocket).is_equal("berries")
	_press("ui_cancel")
	assert_str(_open_in(&"hold").selected()).is_equal("antidote")


func test_a_pocket_asked_wins_and_takes_the_line_only_if_it_is_the_one_left() -> void:
	_bell_and_potions()
	_world.bag.set_place(&"menu", &"medicine", 1)
	var screen := _open_in(&"menu", {"pocket": &"key_items"})
	assert_str(screen.pocket).is_equal("key_items")
	_press("ui_left")
	assert_str(screen.selected()).is_equal("potion")
	_press("ui_cancel")
	_world.bag.set_place(&"menu", &"key_items", 1)
	assert_str(_open_in(&"menu", {"pocket": &"medicine"}).selected()).is_equal("potion")
	_press("ui_cancel")
	_world.bag.set_place(&"menu", &"medicine", 1)
	assert_str(_open_in(&"menu", {"pocket": &"medicine"}).selected()).is_equal("antidote")


func test_a_place_left_no_longer_shown_or_past_the_end_falls_back() -> void:
	_bell_and_potions()
	_world.bag.set_place(&"hold", &"key_items", 0)
	assert_str(_open_in(&"hold", {"pockets": ["medicine", "berries"]}).pocket).is_equal("medicine")
	_press("ui_cancel")
	_world.bag.set_place(&"menu", &"medicine", 7)
	var screen := _open_in(&"menu")
	assert_str(screen.selected()).is_empty()
	assert_str(_selected_row(screen)).is_equal("Cancel")
	_press("ui_cancel")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 2})


func test_not_remembered_it_opens_on_the_first_pocket_at_the_top_and_keeps_nothing() -> void:
	_world.sandbox.write_json("config/bag.json", {"remember_place": false, "pockets": [
		{"id": "medicine", "name": "Medicine"},
		{"id": "key_items", "name": "Key Items"},
	]})
	_bell_and_potions()
	_world.bag.set_place(&"menu", &"key_items", 0)
	var screen := _open_in(&"menu")
	assert_str(screen.pocket).is_equal("medicine")
	_press("ui_down")
	_press("ui_cancel")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"key_items", "line": 0})
	_world.bag.set_place(&"menu", &"medicine", 1)
	assert_str(_open_in(&"menu").selected()).is_equal("potion")


func test_closed_before_showing_a_pocket_it_keeps_the_place_left() -> void:
	_world.bag.set_place(&"menu", &"medicine", 1)
	_world.sandbox.write_json("config/bag.json", {"pockets": []})
	_open_in(&"menu")
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 1})


class Sounds extends WgAudioService:
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func _press_sort() -> void:
	var event := InputEventAction.new()
	event.action = "ui_focus_prev"
	event.pressed = true
	_world.screens.handle_input(event)


func _three_medicines() -> void:
	_item(&"elixir", "Elixir", &"medicine", "Restores PP.")
	for id: StringName in [&"potion", &"elixir", &"antidote"]:
		_world.bag.add(id)


func test_the_sort_key_asks_how_sorts_the_pocket_and_says_so() -> void:
	_three_medicines()
	var screen := _open()
	_press("ui_down")
	_press_sort()
	_write()
	assert_str(_box_text()).is_equal("How do you want to sort your items?")
	assert_array(_choices()).is_equal(["By Name", "By Number", "Favourites first", "Search", "Cancel"])
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
	_press("ui_accept")
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Antidote", "Elixir", "Potion"])
	assert_str(screen.selected()).is_equal("elixir")
	_write()
	assert_str(_box_text()).is_equal("Sorted items by name!")
	# Keys wait while it says so.
	_press("ui_down")
	assert_str(screen.selected()).is_equal("elixir")
	_press("ui_accept")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	_press_sort()
	_write()
	_press("ui_down")
	_press("ui_accept")
	_write()
	assert_str(_box_text()).is_equal("Sorted items by number!")


func test_a_sort_cancelled_sorts_nothing_and_says_nothing() -> void:
	_three_medicines()
	var screen := _open()
	_press_sort()
	_write()
	_press("ui_cancel")
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Potion", "Elixir", "Antidote"])
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	_press("ui_down")
	assert_str(screen.selected()).is_equal("elixir")


func test_one_item_offers_the_search_only_and_nothing_at_all_the_buzzer() -> void:
	var sounds := Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = sounds
	_world.screens.open(&"bag")
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(sounds.played).is_equal([&"buzzer"])
	_world.bag.add(&"potion")
	_press_sort()
	_write()
	assert_array(_choices()).is_equal(["Search", "Cancel"])
	assert_array(sounds.played).has_size(1)


func test_a_sort_by_a_script_shows_at_once() -> void:
	_three_medicines()
	var screen := _open()
	_world.bag.sort(&"medicine", &"name")
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Antidote", "Elixir", "Potion"])
	var listeners := _world.bag.sorted.get_connections().size()
	_press("ui_cancel")
	assert_int(_world.bag.sorted.get_connections().size()).is_equal(listeners - 1)


func test_a_sort_key_left_empty_does_nothing() -> void:
	_world.sandbox.write_json("config/bag.json", {"actions": {"sort": ""}, "pockets": [{"id": "medicine", "name": "Medicine"}]})
	_three_medicines()
	_open()
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_world.logged).is_empty()


func test_a_sort_key_godot_lacks_is_logged_once() -> void:
	_world.sandbox.write_json("config/bag.json", {"actions": {"sort": "no_such_action"}, "pockets": [{"id": "medicine", "name": "Medicine"}]})
	_open()
	_press_sort()
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_world.logged.filter(func(line: String) -> bool: return line.contains("no input action 'no_such_action'"))).has_size(1)


func _registering(pockets := [{"id": "medicine", "name": "Medicine"}, {"id": "favourites", "name": "Favourites", "registered": true}], more := {}) -> void:
	var config := {"pockets": pockets}
	config.merge(more)
	_world.sandbox.write_json("config/bag.json", config)
	_three_medicines()
	(_world.items.item(&"elixir") as WgItem).usable = true


func _pick(answer: int) -> void:
	for step in answer:
		_press("ui_down")
	_press("ui_accept")


func test_register_asks_where_and_unregister_asks_nothing() -> void:
	_registering()
	var screen := _open()
	_press("ui_accept")
	_write()
	_pick(0)
	_write()
	assert_str(_box_text()).is_equal("Register Potion where?")
	assert_array(_choices()).is_equal(["↑", "←", "↓", "→", "Favourite"])
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
	_pick(1)
	await get_tree().process_frame
	assert_str(_world.bag.on_key(&"left")).is_equal("potion")
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	# Registered, it offers to unregister; done at once.
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Deselect", "Toss", "Cancel"])
	_pick(0)
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_bool(_world.bag.is_registered(&"potion")).is_false()
	# As a favourite.
	_press("ui_down")
	_press("ui_accept")
	_write()
	_pick(0)
	_write()
	_pick(4)
	assert_array(_world.bag.registered()).is_equal([&"elixir"])


func test_register_cancelled_registers_nothing() -> void:
	_registering()
	_open()
	_press("ui_accept")
	_write()
	_pick(0)
	_write()
	_press("ui_cancel")
	await get_tree().process_frame
	assert_array(_world.bag.registered()).is_empty()
	assert_bool(_world.dialogue.is_open()).is_false()


func test_an_item_not_usable_or_a_bag_that_does_not_register_offers_no_register() -> void:
	_registering([{"id": "medicine", "name": "Medicine"}, {"id": "favourites", "name": "Favourites", "registered": true}], {"register": false})
	var screen := _open()
	assert_array(screen.pockets).is_equal([&"medicine"])
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Toss", "Cancel"])
	_press("ui_cancel")
	await get_tree().process_frame
	# Not offered, but one registered by a script still offers Deselect.
	_world.bag.register(&"potion")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Deselect", "Toss", "Cancel"])


func test_an_item_not_usable_offers_no_register() -> void:
	_registering()
	_open()
	_press("ui_down")
	_press("ui_down")
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Toss", "Cancel"])


func test_the_favourites_pocket_lists_the_registered_held_and_follows_them() -> void:
	_registering()
	_world.bag.register(&"antidote")
	_world.bag.register(&"elixir", &"down")
	_world.bag.register(&"bell")
	var screen := _open(&"favourites")
	assert_str(_pocket_name(screen)).is_equal("Favourites")
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Elixir", "Antidote"])
	_press("ui_down")
	_press("ui_accept")
	_write()
	_pick(0)
	await get_tree().process_frame
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Elixir"])
	assert_str(screen.selected()).is_empty()
	# A script's registration shows at once.
	_world.bag.register(&"potion")
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Elixir", "Potion"])
	var listeners := _world.bag.registered_changed.get_connections().size()
	_press("ui_cancel")
	assert_int(_world.bag.registered_changed.get_connections().size()).is_equal(listeners - 1)


func test_the_favourites_pocket_shows_in_the_menu_mode_only() -> void:
	_registering()
	assert_array(_open_in(&"hold").pockets).is_equal([&"medicine"])
	_press("ui_cancel")
	assert_array(_open_in(&"hold", {"pockets": ["favourites", "medicine"]}).pockets).is_equal([&"medicine"])
	_press("ui_cancel")
	assert_array(_open_in(&"menu").pockets).is_equal([&"medicine", &"favourites"])


func test_favourites_first_sorts_and_says_nothing_and_is_not_offered_in_the_favourites() -> void:
	_registering()
	_world.bag.register(&"antidote")
	_world.bag.register(&"elixir")
	var screen := _open()
	_press_sort()
	_write()
	_pick(2)
	await get_tree().process_frame
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Antidote", "Elixir", "Potion"])
	_press("ui_right")
	_press_sort()
	_write()
	assert_array(_choices()).is_equal(["By Name", "By Number", "Search", "Cancel"])
	_pick(0)
	assert_array(_rows(screen).map(func(row: Array) -> String: return row[0])).is_equal(["Antidote", "Elixir"])
	_write()
	assert_str(_box_text()).is_equal("Sorted items by name!")


func test_a_bag_that_does_not_register_does_not_offer_favourites_first() -> void:
	_registering([{"id": "medicine", "name": "Medicine"}], {"register": false})
	_open()
	_press_sort()
	_write()
	assert_array(_choices()).is_equal(["By Name", "By Number", "Search", "Cancel"])


func _type(text: String) -> void:
	for letter in text:
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		_world.screens.handle_input(event)


func _key(keycode: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.echo = echo
	_world.screens.handle_input(event)


func _searching_bag(pocket: StringName = &"medicine") -> WgBagScreen:
	_item(&"super_potion", "Super Potion", &"medicine", "Heals 60 HP.")
	_item(&"elixir", "Élixir", &"medicine", "Restores PP.")
	for id: StringName in [&"potion", &"antidote", &"super_potion", &"elixir", &"bell"]:
		_world.bag.add(id)
	var screen := _open(pocket)
	_press_sort()
	_write()
	_pick(_choices().find("Search"))
	await get_tree().process_frame
	return screen


func _names(screen: WgBagScreen) -> Array:
	return _rows(screen).map(func(row: Array) -> String: return row[0])


func test_search_lists_what_the_letters_typed_find() -> void:
	var screen := await _searching_bag()
	assert_bool(screen.is_searching()).is_true()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_names(screen)).is_empty()
	assert_str(_pocket_name(screen)).is_equal("Searching...")
	var typed := screen.get_node("Box/Search") as Label
	assert_bool(typed.visible).is_true()
	_type("pot")
	assert_str(typed.text).is_equal("pot")
	assert_array(_names(screen)).is_equal(["Potion", "Super Potion"])
	# Backspace goes on while held.
	_key(KEY_BACKSPACE)
	_key(KEY_BACKSPACE, true)
	assert_str(typed.text).is_equal("p")
	_key(KEY_BACKSPACE)
	_key(KEY_BACKSPACE)
	assert_str(typed.text).is_empty()
	assert_array(_names(screen)).is_empty()
	# A space types; case aside.
	_type("R P")
	assert_array(_names(screen)).is_equal(["Super Potion"])
	for step in 3:
		_key(KEY_BACKSPACE)
	# Accents aside.
	_type("eli")
	assert_array(_names(screen)).is_equal(["Élixir"])


func test_a_letter_that_finds_nothing_stands_for_any_and_a_key_held_types_once() -> void:
	var screen := await _searching_bag()
	_type("pxt")
	assert_str((screen.get_node("Box/Search") as Label).text).is_equal("pxt")
	assert_array(_names(screen)).is_equal(["Potion", "Super Potion"])
	var held := InputEventKey.new()
	held.keycode = KEY_I
	held.unicode = "i".unicode_at(0)
	held.pressed = true
	held.echo = true
	_world.screens.handle_input(held)
	assert_str((screen.get_node("Box/Search") as Label).text).is_equal("pxt")
	_type("abcdefghijklmnopqrstuvwxyz")
	assert_int((screen.get_node("Box/Search") as Label).text.length()).is_equal(25)


func test_shift_types_an_upper_case_letter_even_when_it_cancels() -> void:
	var screen := await _searching_bag()
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.physical_keycode = KEY_SHIFT
	shift.location = KEY_LOCATION_LEFT
	shift.pressed = true
	InputMap.action_add_event("ui_cancel", shift)
	_world.screens.handle_input(shift)
	_type("P")
	InputMap.action_erase_event("ui_cancel", shift)
	assert_bool(screen.is_searching()).is_true()
	assert_str((screen.get_node("Box/Search") as Label).text).is_equal("P")


func test_enter_goes_to_the_item_in_its_pocket_and_keys_do_nothing_meanwhile() -> void:
	var screen := await _searching_bag(&"key_items")
	_type("o")
	assert_array(_names(screen)).is_equal(["Potion", "Antidote", "Super Potion"])
	_press("ui_down")
	# A letter typed puts the cursor back on the first found.
	_type("t")
	assert_str(screen.selected()).is_equal("potion")
	_key(KEY_BACKSPACE)
	_press("ui_down")
	_press("ui_down")
	_press("ui_left")
	_press("ui_right")
	_press_sort()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_str(screen.selected()).is_equal("super_potion")
	# Enter held from before does nothing.
	_key(KEY_ENTER, true)
	assert_bool(screen.is_searching()).is_true()
	_key(KEY_ENTER)
	assert_bool(screen.is_searching()).is_false()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_str(screen.pocket).is_equal("medicine")
	assert_str(_pocket_name(screen)).is_equal("Medicine")
	assert_bool((screen.get_node("Box/Search") as Label).visible).is_false()
	assert_str(screen.selected()).is_equal("super_potion")


func test_cancel_or_enter_with_nothing_found_leaves_where_it_was() -> void:
	var screen := await _searching_bag()
	_press("ui_down")
	_type("e")
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	assert_bool(screen.is_searching()).is_false()
	assert_str(screen.pocket).is_equal("medicine")
	assert_str(screen.selected()).is_equal("potion")
	_press_sort()
	_write()
	_pick(_choices().find("Search"))
	await get_tree().process_frame
	_key(KEY_ENTER)
	assert_bool(screen.is_searching()).is_false()
	assert_str(screen.selected()).is_equal("potion")


func test_the_gamepad_s_confirm_goes_to_the_item_too() -> void:
	var screen := await _searching_bag()
	_type("bel")
	_press("ui_accept")
	assert_str(screen.pocket).is_equal("key_items")
	assert_str(screen.selected()).is_equal("bell")
	assert_bool(_world.dialogue.is_open()).is_false()


func test_the_bag_changing_or_closing_meanwhile() -> void:
	var screen := await _searching_bag()
	_press("ui_down")
	_type("o")
	_world.bag.remove(&"potion")
	assert_array(_names(screen)).is_equal(["Antidote", "Super Potion"])
	screen.close()
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 0})


func test_search_in_the_hold_mode_finds_in_its_pockets_only() -> void:
	(_world.items.item(&"antidote") as WgItem).holdable = true
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.bag.add(&"bell")
	var screen := _world.screens.open(&"bag", {"mode": &"hold", "pockets": ["medicine"]}) as WgBagScreen
	_press_sort()
	_write()
	_pick(_choices().find("Search"))
	await get_tree().process_frame
	_type("e")
	assert_array(_names(screen)).is_equal(["Antidote"])
	_key(KEY_ENTER)
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_equal("antidote")


func test_the_cancel_line_closes_the_bag_and_in_the_hold_mode_chooses_nothing() -> void:
	_world.bag.add(&"potion")
	var screen := _open()
	_press("ui_down")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"medicine", "line": 1})
	var hold := _open_in(&"hold")
	_press("ui_up")
	assert_str(hold.selected()).is_empty()
	_press("ui_accept")
	assert_bool(hold.is_closed()).is_true()
	assert_str(hold.result).is_empty()


func test_an_empty_pocket_has_its_cancel_line_alone() -> void:
	var screen := _open(&"berries")
	assert_array(_rows(screen)).is_empty()
	assert_str(_selected_row(screen)).is_equal("Cancel")
	_press("ui_down")
	_press("ui_up")
	assert_str(_selected_row(screen)).is_equal("Cancel")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()


func test_in_a_search_the_cancel_line_ends_what_is_found_and_leaves_as_it_was() -> void:
	var screen := await _searching_bag()
	_type("pot")
	_press("ui_up")
	assert_str(_selected_row(screen)).is_equal("Cancel")
	# The bag changing keeps it there.
	_world.bag.add(&"potion")
	assert_str(_selected_row(screen)).is_equal("Cancel")
	_press("ui_accept")
	assert_bool(screen.is_searching()).is_false()
	assert_bool(screen.is_closed()).is_false()
	assert_str(screen.selected()).is_equal("potion")


func test_the_info_key_shows_or_hides_the_description_kept_by_the_bag() -> void:
	_world.bag.add(&"potion")
	var screen := _open()
	var shown := screen.get_node("Box/Details/Description") as CanvasItem
	assert_bool(shown.visible).is_true()
	var event := InputEventAction.new()
	event.action = "ui_focus_next"
	event.pressed = true
	_world.screens.handle_input(event)
	assert_bool(shown.visible).is_false()
	assert_str(_world.bag.info()).is_equal("compact")
	# Kept as the cursor moves, and at the next opening.
	_press("ui_down")
	assert_bool(shown.visible).is_false()
	_press("ui_cancel")
	shown = _open().get_node("Box/Details/Description") as CanvasItem
	assert_bool(shown.visible).is_false()
	_world.screens.handle_input(event)
	assert_bool(shown.visible).is_true()


func test_a_compact_config_opens_without_the_description_and_an_empty_key_does_nothing() -> void:
	_world.sandbox.write_json("config/bag.json", {"info": "compact", "actions": {"info": ""}, "pockets": [{"id": "medicine", "name": "Medicine"}]})
	_world.bag.add(&"potion")
	var screen := _open()
	assert_bool((screen.get_node("Box/Details/Description") as CanvasItem).visible).is_false()
	var event := InputEventAction.new()
	event.action = "ui_focus_next"
	event.pressed = true
	_world.screens.handle_input(event)
	assert_str(_world.bag.info()).is_equal("compact")


func test_the_lines_and_the_pocket_s_name_as_shown() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	var screen := _open()
	assert_array(screen.shown_lines()).is_equal(["Potion", "Antidote", "Cancel"])
	assert_str(screen.shown_pocket_name()).is_equal("Medicine")
	screen._start_search()
	assert_array(screen.shown_lines()).is_equal(["Cancel"])
	assert_str(screen.shown_pocket_name()).is_equal("Searching...")
