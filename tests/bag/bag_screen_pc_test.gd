extends GdUnitTestSuite

# The bag screen's modes of the PC: storing, taking out and tossing what is
# stored, how many of each, what has no room, and what each lists.

const World := preload("res://tests/support/pc_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.item(&"oran_berry", "Oran Berry", &"berries", "Heals 10 HP.")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _said() -> String:
	_world.write()
	return _world.box_text()


## The most the number asked can be: down from the least goes round to it.
func _most() -> String:
	_world.press("ui_down")
	return (_world.dialogue.box.get_node("Number/Value") as Label).text


func _held(id: StringName) -> Array[int]:
	return [_world.bag.count(id), _world.pc.count(id)]


func test_storing_asks_how_many_moves_them_and_says_so() -> void:
	_world.bag.add(&"potion", 5)
	_world.bag.add(&"bell")
	var screen := _world.open_in(&"deposit")
	# Neither the key items nor their pocket.
	assert_array(screen.pockets).is_equal([&"medicine", &"berries"])
	assert_array(_world.rows(screen)).is_equal([["Potion", "×5"]])
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Store how many Potions?")
	_world.press("ui_up")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Stored 2 Potions.")
	assert_array(_held(&"potion")).is_equal([3, 2])
	assert_array(_world.rows(screen)).is_equal([["Potion", "×3"]])
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()


func test_taking_out_asks_how_many_moves_them_and_says_so() -> void:
	_world.pc.add(&"potion", 5)
	var screen := _world.open_in(&"withdraw")
	assert_array(_world.rows(screen)).is_equal([["Potion", "×5"]])
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Take out how many Potions?")
	assert_str(_most()).is_equal("5")
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Took out 4 Potions.")
	assert_array(_held(&"potion")).is_equal([4, 1])
	assert_array(_world.rows(screen)).is_equal([["Potion", "×1"]])


func test_one_alone_moves_without_asking_how_many() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	_world.open_in(&"deposit")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Stored 1 Potion.")
	assert_array(_held(&"potion")).is_equal([0, 1])


func test_cancelled_at_how_many_nothing_moves() -> void:
	_world.bag.add(&"potion", 5)
	var screen := _world.open_in(&"deposit")
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_cancel")
	assert_array(_held(&"potion")).is_equal([5, 0])
	assert_bool(screen.is_closed()).is_false()
	# The keys are the bag's again.
	await get_tree().process_frame
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_no_more_is_offered_than_the_other_side_takes() -> void:
	_world.pc.config().max_count = 10
	_world.bag.add(&"potion", 5)
	_world.pc.add(&"potion", 7)
	_world.open_in(&"deposit")
	_world.press("ui_accept")
	_world.write()
	assert_str(_most()).is_equal("3")


func test_the_pc_full_nothing_moves_and_it_is_said() -> void:
	_world.pc.config().max_items = 1
	_world.pc.add(&"antidote")
	_world.bag.add(&"potion", 5)
	var screen := _world.open_in(&"deposit")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("The PC has no room for more of it.")
	assert_array(_held(&"potion")).is_equal([5, 0])
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_false()


func test_the_bag_full_nothing_moves_and_it_is_said() -> void:
	_world.pc.add(&"potion", 5)
	_world.bag.add(&"potion", _world.bag.room(&"potion"))
	var held := _world.bag.count(&"potion")
	assert_int(_world.bag.room(&"potion")).is_equal(0)
	_world.open_in(&"withdraw")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("The bag has no room for more of it.")
	assert_array(_held(&"potion")).is_equal([held, 5])


func test_tossing_what_is_stored_asks_how_many_then_yes_or_no() -> void:
	_world.pc.add(&"potion", 5)
	_world.bag.add(&"potion", 2)
	var screen := _world.open_in(&"toss_stored")
	assert_array(_world.rows(screen)).is_equal([["Potion", "×5"]])
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Toss how many Potions?")
	assert_str(_most()).is_equal("5")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Throw away 5 Potions?")
	# No: nothing gone.
	_world.press("ui_cancel")
	assert_array(_held(&"potion")).is_equal([2, 5])
	await get_tree().process_frame
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_up")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Throw away 2 Potions?")
	_world.press("ui_accept")
	assert_array(_held(&"potion")).is_equal([2, 3])


func test_what_may_not_be_tossed_is_not_listed_to_toss() -> void:
	var tm := _world.item(&"tm01", "TM01", &"medicine", "")
	tm.consumed = false
	_world.pc.add(&"tm01")
	_world.pc.add(&"potion")
	assert_array(_world.names(_world.open_in(&"withdraw"))).is_equal(["TM01", "Potion"])
	assert_array(_world.names(_world.open_in(&"toss_stored"))).is_equal(["Potion"])


func test_the_pc_shows_only_the_pockets_with_an_item_in_the_bag_s_order() -> void:
	_world.pc.add(&"oran_berry")
	var screen := _world.open_in(&"withdraw")
	assert_array(screen.pockets).is_equal([&"berries"])
	assert_str(_world.pocket_name(screen)).is_equal("Berries")
	screen.close()
	_world.pc.add(&"potion")
	screen = _world.open_in(&"withdraw")
	assert_array(screen.pockets).is_equal([&"medicine", &"berries"])


func test_it_closes_once_nothing_is_left_to_list() -> void:
	_world.pc.add(&"potion")
	_world.pc.add(&"oran_berry")
	var screen := _world.open_in(&"withdraw")
	for left: bool in [true, false]:
		_world.press("ui_accept")
		_world.write()
		_world.press("ui_accept")
		assert_bool(screen.is_closed()).is_equal(not left)
		if left:
			# The pocket emptied stays, its Cancel line alone.
			assert_array(_world.rows(screen)).is_empty()
			await get_tree().process_frame
			_world.press("ui_right")


func test_what_the_pc_holds_is_neither_sorted_nor_searched() -> void:
	_world.pc.add(&"potion")
	_world.pc.add(&"antidote")
	_world.bag.add(&"potion")
	_world.bag.add(&"antidote")
	for mode: StringName in [&"withdraw", &"toss_stored"]:
		var screen := _world.open_in(mode)
		screen._sort()
		assert_bool(_world.dialogue.is_busy()).is_false()
		assert_str(_world.sounds.played.back()).is_equal("buzzer")
		screen.close()
	var storing := _world.open_in(&"deposit")
	storing._sort()
	assert_bool(_world.dialogue.is_busy()).is_true()


func test_each_mode_keeps_its_own_place_the_others_left_as_they_were() -> void:
	_world.three_medicines()
	_world.pc.add(&"potion")
	_world.pc.add(&"antidote")
	_world.bag.set_place(&"menu", &"berries", 0)
	for mode: StringName in [&"deposit", &"withdraw", &"toss_stored"]:
		var screen := _world.open_in(mode)
		_world.press("ui_down")
		screen.close()
		assert_dict(_world.bag.place(mode)).is_equal({"pocket": &"medicine", "line": 1})
		screen = _world.open_in(mode)
		assert_str(screen.selected()).is_equal("elixir" if mode == &"deposit" else "antidote")
		screen.close()
	assert_dict(_world.bag.place(&"menu")).is_equal({"pocket": &"berries", "line": 0})


func test_the_pc_changing_shows_at_once_until_the_screen_closes() -> void:
	_world.pc.add(&"potion")
	var screen := _world.open_in(&"withdraw")
	_world.pc.add(&"antidote", 2)
	assert_array(_world.rows(screen)).is_equal([["Potion", "×1"], ["Antidote", "×2"]])
	screen.close()
	assert_bool(_world.pc.changed.is_connected(screen._on_bag_changed)).is_false()


func test_a_click_on_a_line_moves_its_item() -> void:
	_world.pc.add(&"potion")
	_world.pc.add(&"antidote")
	var screen := _world.open_in(&"withdraw")
	screen.click_on(1)
	assert_str(_said()).is_equal("Took out 1 Antidote.")


func test_gone_while_it_asks_how_many_nothing_moves_and_no_error(
	mode: StringName,
	way: String,
	_test_parameters := [
		[&"deposit", "closed"],
		[&"deposit", "freed"],
		[&"deposit", "title"],
		[&"withdraw", "closed"],
		[&"withdraw", "freed"],
		[&"withdraw", "title"],
		[&"toss_stored", "closed"],
		[&"toss_stored", "freed"],
		[&"toss_stored", "title"],
	]
) -> void:
	_world.bag.add(&"potion", 5)
	_world.pc.add(&"potion", 5)
	var screen := _world.open_in(mode)
	_world.press("ui_accept")
	assert_str(_said()).contains("how many")
	var gone := func() -> void:
		match way:
			"closed":
				screen.close()
			"freed":
				screen.free()
			"title":
				_world.title.back()
		_world.dialogue.close()
		await _world.settle()
	await assert_error(gone).is_success()
	assert_bool(is_instance_valid(screen) and not screen.is_closed()).is_false()
	# Back to the title, every part of the game is reset.
	assert_array(_held(&"potion")).is_equal([0, 0] if way == "title" else [5, 5])
	assert_bool(_world.dialogue.is_open()).is_false()


func test_without_its_service_it_closes_at_once() -> void:
	_world.services.pc = null
	assert_bool(_world.open_in(&"withdraw").is_closed()).is_true()
	assert_bool(_world.open_in(&"menu").is_closed()).is_false()


func test_stored_saved_loaded_then_taken_out_nothing_is_lost() -> void:
	_world.bag.add(&"potion", 5)
	_world.turn_on()
	_world.take("Items")
	_world.take("Store")
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_up")
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_accept")
	await get_tree().process_frame
	_world.press("ui_cancel")
	_world.cancel()
	_world.cancel()
	assert_bool(_world.is_left).is_true()
	assert_bool(_world.save.write(1)).is_true()
	_world.save.reset()
	assert_array(_held(&"potion")).is_equal([0, 0])
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_array(_held(&"potion")).is_equal([3, 2])
	await get_tree().process_frame
	_world.turn_on()
	_world.take("Items")
	_world.take("Take out")
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_str(_said()).is_equal("Took out 2 Potions.")
	_world.press("ui_accept")
	# Nothing left stored: asked again.
	assert_array(_held(&"potion")).is_equal([5, 0])
	assert_array(_world.asked()[1]).is_equal(["Store", "Take out", "Toss", "Back"])
