extends GdUnitTestSuite

signal used_up

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _changes: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_changes = []
	_world.bag.changed.connect(
		func(id: StringName, count: int) -> void: _changes.append("%s %d" % [id, count])
	)
	_item(&"potion", &"medicine", 2)
	_item(&"super_potion", &"medicine", 1)
	_item(&"antidote", &"medicine", 1)
	_item(&"poke_ball", &"balls", 0)
	var bell := _item(&"bell", &"key_items", 0)
	bell.consumed = false


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _item(id: StringName, pocket: StringName, position: int) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.pocket = pocket
	item.position = position
	_world.items.register(item)
	return item


func test_items_are_added_and_removed_all_or_nothing() -> void:
	var bag := _world.bag
	assert_bool(bag.add(&"potion", 98)).is_true()
	assert_bool(bag.add(&"potion", 2)).is_false()
	assert_int(bag.count(&"potion")).is_equal(98)
	assert_bool(bag.add(&"potion")).is_true()
	assert_bool(bag.add(&"bell")).is_true()
	assert_bool(bag.add(&"bell")).is_false()
	assert_bool(bag.add(&"potion", 0)).is_false()
	assert_bool(bag.add(&"nope")).is_false()
	assert_array(bag.held()).is_equal([&"potion", &"bell"])
	assert_bool(bag.remove(&"potion", 100)).is_false()
	assert_bool(bag.remove(&"potion", 99)).is_true()
	assert_bool(bag.has(&"potion")).is_false()
	assert_bool(bag.has(&"bell")).is_true()
	assert_array(bag.held()).is_equal([&"bell"])
	assert_array(_changes).is_equal(["potion 98", "potion 99", "bell 1", "potion 0"])
	# Not consumed but stacking (Studio's): held as many times as given.
	(_world.items.item(&"bell") as WgItem).stacks = true
	assert_bool(bag.add(&"bell", 2)).is_true()
	assert_int(bag.count(&"bell")).is_equal(3)


func test_no_limit_when_max_count_is_zero() -> void:
	_world.sandbox.write_json("config/bag.json", {"max_count": 0})
	assert_bool(_world.bag.add(&"potion", 5000)).is_true()


func test_a_pocket_lists_its_items_in_the_order_received_or_by_position() -> void:
	var bag := _world.bag
	for id: StringName in [&"potion", &"poke_ball", &"antidote", &"super_potion"]:
		bag.add(id)
	assert_array(bag.items(&"medicine")).is_equal([&"potion", &"antidote", &"super_potion"])
	bag.sort(&"medicine")
	assert_array(bag.items(&"medicine")).is_equal([&"antidote", &"super_potion", &"potion"])
	assert_array(bag.items(&"balls")).is_equal([&"poke_ball"])


func test_an_item_of_a_pocket_the_config_lacks_is_held_and_shown_in_none() -> void:
	var letter := _item(&"letter", &"letters", 0)
	letter.name = "Letter"
	assert_bool(_world.bag.add(&"letter")).is_true()
	assert_array([_world.bag.has(&"letter"), _world.bag.count(&"letter")]).is_equal([true, 1])
	for entry: Dictionary in _world.bag.config().pockets:
		assert_array(_world.bag.items(StringName(entry["id"]))).not_contains([&"letter"])
	assert_array(_world.bag.find(PackedStringArray(["l"]))).not_contains([&"letter"])


func test_ties_go_by_id_numbers_counted_in_a_long_pocket() -> void:
	var in_order: Array[StringName] = []
	for index in 20:
		var id := StringName("berry_%d" % ((index * 7) % 20))
		_item(id, &"berries", 0)
		_world.bag.add(id)
		in_order.append(StringName("berry_%d" % index))
	assert_array(_world.bag.items(&"berries")).is_not_equal(in_order)
	_world.bag.sort(&"berries")
	assert_array(_world.bag.items(&"berries")).is_equal(in_order)


func test_tms_at_one_position_sort_by_number_tm99_before_tm100() -> void:
	for id: StringName in [&"tm100", &"tm10", &"hm01", &"tm99", &"tm2"]:
		_item(id, &"tms", 0)
		_world.bag.add(id)
	_item(&"tm1", &"tms", -1)
	_world.bag.add(&"tm1")
	_world.bag.sort(&"tms")
	assert_array(_world.bag.items(&"tms")).is_equal(
		[&"tm1", &"hm01", &"tm2", &"tm10", &"tm99", &"tm100"]
	)


func test_a_numbered_pocket_s_ties_go_by_the_items_numbers() -> void:
	var numbers := {&"pecha": 151, &"aguav": 0, &"cheri": 149, &"chesto": 150}
	for id: StringName in numbers:
		var berry := _item(id, &"berries", 0)
		if numbers[id] > 0:
			berry.data["number"] = numbers[id]
		_world.bag.add(id)
	_world.bag.sort(&"berries")
	assert_array(_world.bag.items(&"berries")).is_equal([&"cheri", &"chesto", &"pecha", &"aguav"])


func test_a_pocket_not_numbered_keeps_the_order_received_at_one_position() -> void:
	for id: StringName in [&"repel", &"honey", &"escape_rope"]:
		_item(id, &"items", 0)
		_world.bag.add(id)
	_world.bag.sort(&"items")
	assert_array(_world.bag.items(&"items")).is_equal([&"repel", &"honey", &"escape_rope"])


func test_money_stays_between_zero_and_its_maximum() -> void:
	var bag := _world.bag
	var shown: Array[int] = []
	bag.money_changed.connect(func(money: int) -> void: shown.append(money))
	bag.add_money(500)
	assert_bool(bag.spend(600)).is_false()
	assert_bool(bag.spend(200)).is_true()
	bag.add_money(5000000)
	assert_int(bag.money).is_equal(999999)
	bag.add_money(-2000000)
	assert_array(shown).is_equal([500, 300, 999999, 0])


func test_what_the_player_receives_is_announced_and_a_refusal_left_to_the_caller() -> void:
	var gifts: Array[String] = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: gifts.append("%s %d" % [id, count])
	)
	assert_bool(_world.bag.receive(&"bell")).is_true()
	# A second Bell does not fit; none, nor an unknown item, is received.
	var refused := [
		_world.bag.receive(&"bell"), _world.bag.receive(&"potion", 0), _world.bag.receive(&"none")
	]
	assert_array(refused).is_equal([false, false, false])
	assert_array([_world.bag.count(&"bell"), _world.bag.count(&"potion")]).is_equal([1, 0])
	assert_array(gifts).is_equal(["bell 1"])
	var bag_lines := _world.logged.filter(func(line: String) -> bool: return line.contains("bag"))
	assert_array(bag_lines).is_empty()


func test_items_count_for_quests_and_quest_earnings_come_through_the_bag() -> void:
	var quests := _world.quests
	var quest := WgQuest.new()
	quest.id = &"heal"
	var objective := WgQuestObjective.new()
	objective.kind = &"obtain_item"
	objective.target = "potion"
	objective.amount = 2
	quest.objectives = [objective]
	for earning: Array in [[&"money", [500.0]], [&"item", ["poke_ball", 10.0]]]:
		var written := WgQuestEarning.new()
		written.kind = earning[0]
		written.args = earning[1]
		quest.earnings.append(written)
	quests.register(quest)
	quests.start(&"heal")
	_world.bag.add(&"potion", 2)
	assert_bool(quests.is_finished(&"heal")).is_true()
	_world.bag.add(&"poke_ball", 95)
	assert_bool(quests.claim(&"heal")).is_false()
	assert_int(_world.bag.money).is_equal(0)
	_world.bag.remove(&"poke_ball", 10)
	var gifts: Array[String] = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: gifts.append("%s %d" % [id, count])
	)
	assert_bool(quests.claim(&"heal")).is_true()
	assert_int(_world.bag.money).is_equal(500)
	assert_int(_world.bag.count(&"poke_ball")).is_equal(95)
	assert_array(gifts).is_equal(["poke_ball 10"])


func test_an_item_put_back_is_counted_for_no_quest_and_fits_as_one_added() -> void:
	var quest := WgQuest.new()
	quest.id = &"heal"
	var objective := WgQuestObjective.new()
	objective.kind = &"obtain_item"
	objective.target = "potion"
	quest.objectives = [objective]
	_world.quests.register(quest)
	_world.quests.start(&"heal")
	var bag := _world.bag
	assert_bool(bag.put(&"potion", 98)).is_true()
	assert_bool(_world.quests.is_finished(&"heal")).is_false()
	assert_array(_changes).is_equal(["potion 98"])
	assert_int(bag.room(&"potion")).is_equal(1)
	for refused: int in [2, 0, -1]:
		assert_bool(bag.put(&"potion", refused)).is_false()
	assert_int(bag.room(&"nope")).is_equal(0)
	assert_int(bag.room(&"bell")).is_equal(1)
	bag.put(&"bell")
	assert_int(bag.room(&"bell")).is_equal(0)


func test_conditions_read_the_bag() -> void:
	var story := _world.story
	_world.bag.add(&"potion", 2)
	_world.bag.add_money(300)
	assert_bool(story.check("has:potion, has:potion*2, !has:potion*3, !has:bell")).is_true()
	assert_bool(story.check("money:300, !money:301")).is_true()


func test_using_an_item_does_what_its_use_says_and_takes_a_consumed_one() -> void:
	var bag := _world.bag
	var potion := _world.items.item(&"potion")
	potion.usable = true
	bag.add(&"potion", 2)
	assert_bool(await bag.use(&"potion")).is_false()
	_world.items.add_use(&"potion", func(_id: StringName) -> bool: return true)
	assert_bool(await bag.use(&"potion")).is_true()
	assert_int(bag.count(&"potion")).is_equal(1)
	_world.items.add_use(&"potion", func(_id: StringName) -> bool: return false)
	assert_bool(await bag.use(&"potion")).is_false()
	assert_int(bag.count(&"potion")).is_equal(1)
	_world.items.add_use(&"potion", func(_id: StringName) -> void: await used_up)
	var done := [null]
	var using := func() -> void: done[0] = await bag.use(&"potion")
	using.call()
	assert_that(done[0]).is_null()
	used_up.emit()
	assert_bool(done[0]).is_true()
	assert_int(bag.count(&"potion")).is_equal(0)
	bag.add(&"bell")
	assert_bool(await bag.use(&"bell")).is_false()


func test_the_bag_goes_through_json_and_back() -> void:
	var bag := _world.bag
	bag.add(&"potion", 3)
	bag.add(&"bell")
	bag.add_money(1200)
	var saved: Variant = JSON.parse_string(JSON.stringify(bag.state()))
	bag.reset()
	assert_int(bag.count(&"potion")).is_equal(0)
	bag.restore(saved)
	assert_int(bag.count(&"potion")).is_equal(3)
	assert_array(bag.items(&"key_items")).is_equal([&"bell"])
	assert_int(bag.money).is_equal(1200)


func test_the_places_left_go_through_json_each_mode_its_own() -> void:
	var bag := _world.bag
	assert_dict(bag.place(&"menu")).is_empty()
	bag.set_place(&"menu", &"balls", 4)
	bag.set_place(&"hold", &"medicine", -2)
	assert_dict(bag.place(&"hold")).is_equal({"pocket": &"medicine", "line": 0})
	var saved: Variant = JSON.parse_string(JSON.stringify(bag.state()))
	bag.reset()
	assert_dict(bag.place(&"menu")).is_empty()
	bag.restore(saved)
	assert_dict(bag.place(&"menu")).is_equal({"pocket": &"balls", "line": 4})
	assert_dict(bag.place(&"hold")).is_equal({"pocket": &"medicine", "line": 0})
	assert_int(bag.place(&"menu")["line"]).is_equal(4)
	# A copy: changing it changes nothing kept.
	bag.place(&"menu")["line"] = 9
	assert_int(bag.place(&"menu")["line"]).is_equal(4)


func test_the_last_battle_item_goes_through_json_none_or_unknown_none() -> void:
	var bag := _world.bag
	assert_str(bag.last_battle_item()).is_empty()
	assert_bool(bag.state().has("last_battle_item")).is_false()
	bag.set_last_battle_item(&"potion")
	var saved: Variant = JSON.parse_string(JSON.stringify(bag.state()))
	bag.reset()
	assert_str(bag.last_battle_item()).is_empty()
	bag.restore(saved)
	assert_str(bag.last_battle_item()).is_equal("potion")
	bag.restore({"last_battle_item": "nothing_known"})
	assert_str(bag.last_battle_item()).is_empty()


func test_a_game_saved_before_places_were_kept_loads_with_none() -> void:
	var bag := _world.bag
	bag.set_place(&"menu", &"balls", 4)
	bag.restore({"items": [], "money": 0})
	assert_dict(bag.place(&"menu")).is_empty()
	bag.set_place(&"menu", &"balls", 4)
	bag.restore({"places": {"menu": "balls", "hold": {"line": 2}, "battle": {"pocket": "items"}}})
	assert_dict(bag.place(&"menu")).is_empty()
	assert_dict(bag.place(&"hold")).is_empty()
	assert_dict(bag.place(&"battle")).is_equal({"pocket": &"items", "line": 0})
	bag.restore({"places": ["menu"]})
	assert_dict(bag.place(&"battle")).is_empty()


func _named(id: StringName, item_name: String, position: int) -> void:
	_item(id, &"berries", position).name = item_name
	_world.bag.add(id)


func test_a_pocket_sorted_by_name_reads_the_names_as_shown_accents_and_case_aside() -> void:
	_named(&"zinc", "zinc", 1)
	_named(&"elixir", "Élixir", 2)
	_named(&"tm10", "TM10", 3)
	_named(&"cancel", "wg.cancel", 4)
	_named(&"tm2", "TM2", 5)
	_named(&"oran_b", "Oran", 7)
	_named(&"oran_a", "Oran", 6)
	_named(&"oran_c", "ORAN", 6)
	var told: Array[StringName] = []
	_world.bag.sorted.connect(func(pocket: StringName) -> void: told.append(pocket))
	_world.bag.sort(&"berries", &"name")
	assert_array(_world.bag.items(&"berries")).is_equal(
		[&"cancel", &"elixir", &"oran_a", &"oran_c", &"oran_b", &"tm2", &"tm10", &"zinc"]
	)
	assert_array(told).is_equal([&"berries"])
	_world.bag.sort(&"berries", &"name", true)
	assert_array(_world.bag.items(&"berries")).is_equal(
		[&"zinc", &"tm10", &"tm2", &"oran_b", &"oran_c", &"oran_a", &"elixir", &"cancel"]
	)
	_world.bag.sort(&"berries", &"number")
	assert_array(_world.bag.items(&"berries")).is_equal(
		[&"zinc", &"elixir", &"tm10", &"cancel", &"tm2", &"oran_a", &"oran_c", &"oran_b"]
	)
	# Saved in that order.
	(
		assert_array(
			(_world.bag.state()["items"] as Array).map(
				func(entry: Array) -> String: return entry[0]
			)
		)
		. is_equal(["zinc", "elixir", "tm10", "cancel", "tm2", "oran_a", "oran_c", "oran_b"])
	)


func test_without_texts_a_sort_by_name_reads_the_labels_as_written() -> void:
	_named(&"cancel", "wg.cancel", 1)
	_named(&"bell", "Bell", 2)
	_world.bag.texts = null
	_world.bag.sort(&"berries", &"name")
	assert_array(_world.bag.items(&"berries")).is_equal([&"bell", &"cancel"])


func test_an_unknown_way_to_sort_is_logged_and_sorts_nothing() -> void:
	_named(&"zinc", "Zinc", 2)
	_named(&"bell", "Bell", 1)
	var told: Array[StringName] = []
	_world.bag.sorted.connect(func(pocket: StringName) -> void: told.append(pocket))
	_world.bag.sort(&"berries", &"count")
	assert_array(_world.bag.items(&"berries")).is_equal([&"zinc", &"bell"])
	assert_array(told).is_empty()
	assert_array(_world.logged).contains(
		["WARN cannot sort by 'count': by number, by name or favourites first"]
	)


func test_the_bag_config_keeps_its_keys_known() -> void:
	_world.sandbox.write_json("config/bag.json", {"actions": {"sort": "", "zoom": "x"}})
	var config := _world.bag.config()
	assert_dict(config.actions).is_equal({"sort": "", "info": "ui_focus_next"})
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("unknown key 'zoom'")
			)
		)
		. has_size(1)
	)


func test_a_bag_config_without_keys_keeps_the_engine_s() -> void:
	_world.sandbox.write_json("config/bag.json", {"actions": {}})
	assert_dict(_world.bag.config().actions).is_equal(
		{"sort": "ui_focus_prev", "info": "ui_focus_next"}
	)


func _registering() -> void:
	_item(&"bicycle", &"key_items", 0).consumed = false
	_item(&"repel", &"items", 0)
	for id: StringName in [&"potion", &"antidote", &"bicycle", &"repel", &"bell"]:
		_world.bag.add(id)


func test_an_item_is_registered_on_a_key_or_as_a_favourite_in_one_place() -> void:
	var bag := _world.bag
	_registering()
	var told := [0]
	bag.registered_changed.connect(func() -> void: told[0] += 1)
	assert_bool(bag.register(&"bicycle", &"up")).is_true()
	assert_bool(bag.register(&"repel")).is_true()
	assert_bool(bag.register(&"potion", &"right")).is_true()
	assert_array(bag.registered()).is_equal([&"bicycle", &"potion", &"repel"])
	assert_str(bag.on_key(&"up")).is_equal("bicycle")
	assert_str(bag.key_of(&"potion")).is_equal("right")
	assert_str(bag.key_of(&"repel")).is_empty()
	assert_bool(bag.is_registered(&"repel")).is_true()
	assert_bool(bag.is_registered(&"antidote")).is_false()
	# Moved to another key, it leaves the first; as a favourite, its key.
	bag.register(&"bicycle", &"left")
	assert_str(bag.on_key(&"up")).is_empty()
	assert_str(bag.on_key(&"left")).is_equal("bicycle")
	bag.register(&"potion")
	assert_str(bag.on_key(&"right")).is_empty()
	assert_array(bag.registered()).is_equal([&"bicycle", &"repel", &"potion"])
	# A favourite registered as one again keeps its place.
	bag.register(&"repel")
	assert_array(bag.registered()).is_equal([&"bicycle", &"repel", &"potion"])
	# On a key taken, the item that held it becomes a favourite.
	bag.register(&"repel", &"left")
	assert_str(bag.on_key(&"left")).is_equal("repel")
	assert_array(bag.registered()).is_equal([&"repel", &"potion", &"bicycle"])
	assert_int(told[0]).is_equal(6)


func test_registering_refuses_an_unknown_item_or_key() -> void:
	var bag := _world.bag
	_registering()
	assert_bool(bag.register(&"nope")).is_false()
	assert_bool(bag.register(&"bicycle", &"middle")).is_false()
	assert_array(bag.registered()).is_empty()
	assert_array(_world.logged).contains(
		["WARN cannot register bicycle on 'middle': up, left, down or right"]
	)
	# An item not held may be registered: it shows once held.
	assert_bool(bag.register(&"super_potion", &"down")).is_true()


func test_unregistering_frees_a_key_or_a_favourite() -> void:
	var bag := _world.bag
	_registering()
	bag.register(&"bicycle", &"up")
	bag.register(&"repel")
	var told := [0]
	bag.registered_changed.connect(func() -> void: told[0] += 1)
	assert_bool(bag.unregister(&"bicycle")).is_true()
	assert_str(bag.on_key(&"up")).is_empty()
	assert_bool(bag.unregister(&"repel")).is_true()
	assert_bool(bag.unregister(&"repel")).is_false()
	assert_array(bag.registered()).is_empty()
	assert_int(told[0]).is_equal(2)


func test_the_favourites_pocket_lists_the_items_registered_that_are_held() -> void:
	var bag := _world.bag
	_registering()
	bag.register(&"repel")
	bag.register(&"potion", &"down")
	bag.register(&"bicycle", &"up")
	assert_array(bag.items(&"favourites")).is_equal([&"bicycle", &"potion", &"repel"])
	# Used up, it stays registered, and comes back with the next one.
	bag.remove(&"potion")
	assert_array(bag.items(&"favourites")).is_equal([&"bicycle", &"repel"])
	assert_str(bag.on_key(&"down")).is_equal("potion")
	bag.add(&"potion")
	assert_array(bag.items(&"favourites")).is_equal([&"bicycle", &"potion", &"repel"])
	# Still in its own pocket too.
	assert_array(bag.items(&"medicine")).is_equal([&"antidote", &"potion"])


func test_the_registered_go_through_json_each_item_once() -> void:
	var bag := _world.bag
	_registering()
	bag.register(&"bicycle", &"up")
	bag.register(&"potion", &"right")
	bag.register(&"repel")
	bag.register(&"bell")
	var saved: Variant = JSON.parse_string(JSON.stringify(bag.state()))
	bag.reset()
	assert_array(bag.registered()).is_empty()
	bag.restore(saved)
	assert_array(bag.registered()).is_equal([&"bicycle", &"potion", &"repel", &"bell"])
	assert_str(bag.key_of(&"potion")).is_equal("right")
	# Unknown keys and items, an item twice: each known item once, first place.
	bag.restore(
		{
			"registered":
			{
				"keys": {"middle": "bell", "up": "bicycle", "left": "nope", "down": "bicycle"},
				"favourites": ["bicycle", "repel", "", "repel", 3]
			}
		}
	)
	assert_array(bag.registered()).is_equal([&"bicycle", &"repel"])
	assert_str(bag.key_of(&"bicycle")).is_equal("up")
	# A game saved before, or a broken entry: none.
	bag.restore({"items": [], "money": 0})
	assert_array(bag.registered()).is_empty()
	bag.restore({"registered": ["bicycle"]})
	assert_array(bag.registered()).is_empty()
	bag.restore({"registered": {"keys": ["up"], "favourites": "repel"}})
	assert_array(bag.registered()).is_empty()


func test_favourites_first_puts_the_registered_first_in_the_bag_s_order() -> void:
	var bag := _world.bag
	for id: StringName in [&"potion", &"super_potion", &"antidote"]:
		bag.add(id)
	_item(&"elixir", &"medicine", 0)
	bag.add(&"elixir")
	bag.register(&"elixir")
	bag.register(&"antidote", &"right")
	var told: Array[StringName] = []
	bag.sorted.connect(func(pocket: StringName) -> void: told.append(pocket))
	bag.sort(&"medicine", &"favourites")
	# The keys' first, then the favourites, then the others as they were.
	assert_array(bag.items(&"medicine")).is_equal(
		[&"antidote", &"elixir", &"potion", &"super_potion"]
	)
	assert_array(told).is_equal([&"medicine"])
	# No other way round for it.
	bag.sort(&"medicine", &"favourites", true)
	assert_array(bag.items(&"medicine")).is_equal(
		[&"antidote", &"elixir", &"potion", &"super_potion"]
	)
	(
		assert_array(
			(bag.state()["items"] as Array).map(func(entry: Array) -> String: return entry[0])
		)
		. is_equal(["antidote", "elixir", "potion", "super_potion"])
	)


func test_sorting_the_favourites_keeps_the_keys_items_first() -> void:
	var bag := _world.bag
	_named(&"zinc", "Zinc", 1)
	_named(&"oran", "Oran", 3)
	_named(&"aspear", "Aspear", 2)
	_named(&"cheri", "Cheri", 4)
	bag.register(&"zinc")
	bag.register(&"oran")
	bag.register(&"cheri", &"up")
	bag.register(&"aspear")
	var told: Array[StringName] = []
	bag.sorted.connect(func(pocket: StringName) -> void: told.append(pocket))
	bag.sort(&"favourites", &"name")
	assert_array(bag.items(&"favourites")).is_equal([&"cheri", &"aspear", &"oran", &"zinc"])
	bag.sort(&"favourites", &"number")
	assert_array(bag.items(&"favourites")).is_equal([&"cheri", &"zinc", &"aspear", &"oran"])
	assert_array(told).is_equal([&"favourites", &"favourites"])
	# Favourites first there does nothing.
	bag.sort(&"favourites", &"favourites")
	assert_array(bag.items(&"favourites")).is_equal([&"cheri", &"zinc", &"aspear", &"oran"])
	assert_array(told).has_size(2)
	bag.sort(&"favourites", &"name", true)
	assert_array(bag.items(&"favourites")).is_equal([&"cheri", &"zinc", &"oran", &"aspear"])
	# The berries' own order is not touched.
	assert_array(bag.items(&"berries")).is_equal([&"zinc", &"oran", &"aspear", &"cheri"])


func test_favourites_at_one_position_keep_their_order_sorted_by_number() -> void:
	var bag := _world.bag
	_named(&"pecha", "Pecha", 0)
	_named(&"cheri", "Cheri", 0)
	_world.items.item(&"pecha").data["number"] = 151
	_world.items.item(&"cheri").data["number"] = 149
	bag.register(&"pecha")
	bag.register(&"cheri")
	bag.sort(&"favourites", &"number")
	assert_array(bag.items(&"favourites")).is_equal([&"pecha", &"cheri"])


func test_find_reads_the_names_as_shown_accents_and_case_aside() -> void:
	_named(&"elixir", "Élixir", 1)
	_named(&"max_elixir", "Max Elixir", 2)
	_named(&"cancel", "wg.cancel", 3)
	_named(&"dot", "Dr. Pot", 4)
	_item(&"oran", &"berries", 5).name = "Oran"
	_world.bag.add(&"potion")
	(_world.items.item(&"potion") as WgItem).name = "Elixir Potion"
	var bag := _world.bag
	assert_array(bag.find(PackedStringArray(["e", "L", "i"]))).is_equal(
		[&"potion", &"elixir", &"max_elixir"]
	)
	assert_array(bag.find(PackedStringArray(["c", "a", "n"]))).is_equal([&"cancel"])
	# Letters as they are: a dot is a dot.
	assert_array(bag.find(PackedStringArray(["r", "."]))).is_equal([&"dot"])
	# An empty letter is any one.
	assert_array(bag.find(PackedStringArray(["m", "", "x"]))).is_equal([&"max_elixir"])
	# Held only, in the pockets given.
	assert_array(bag.find(PackedStringArray(["o", "r"]))).is_empty()
	assert_array(bag.find(PackedStringArray(["e"]), [&"medicine"] as Array[StringName])).is_equal(
		[&"potion"]
	)
	assert_array(bag.find(PackedStringArray(["z"]))).is_empty()


func test_find_reads_the_names_again_in_another_language() -> void:
	var translation := Translation.new()
	translation.locale = "fr"
	translation.add_message("Superb Potion", "Potion magnifique")
	TranslationServer.add_translation(translation)
	_named(&"superb", "Superb Potion", 1)
	assert_array(_world.bag.find(PackedStringArray(["m", "a", "g"]))).is_empty()
	_world.texts.language = "fr"
	assert_array(_world.bag.find(PackedStringArray(["m", "a", "g"]))).is_equal([&"superb"])
	TranslationServer.remove_translation(translation)
	_world.texts.language = "en"


func test_a_pocket_s_items_follow_what_is_added_tossed_and_sorted() -> void:
	_named(&"zinc", "Zinc", 2)
	_named(&"aspear", "Aspear", 1)
	assert_array(_world.bag.items(&"berries")).is_equal([&"zinc", &"aspear"])
	_named(&"cheri", "Cheri", 3)
	assert_array(_world.bag.items(&"berries")).is_equal([&"zinc", &"aspear", &"cheri"])
	_world.bag.sort(&"berries", &"number")
	assert_array(_world.bag.items(&"berries")).is_equal([&"aspear", &"zinc", &"cheri"])
	_world.bag.remove(&"zinc")
	assert_array(_world.bag.items(&"berries")).is_equal([&"aspear", &"cheri"])
	_world.bag.restore({"items": [["cheri", 1]]})
	assert_array(_world.bag.items(&"berries")).is_equal([&"cheri"])
	_world.bag.reset()
	assert_array(_world.bag.items(&"berries")).is_empty()


func test_find_leaves_the_favourites_out_unless_asked() -> void:
	_named(&"oran", "Oran", 1)
	_world.bag.register(&"oran")
	assert_array(_world.bag.find(PackedStringArray(["o"]))).is_equal([&"oran"])
	(
		assert_array(
			_world.bag.find(
				PackedStringArray(["o"]), [&"favourites", &"berries"] as Array[StringName]
			)
		)
		. is_equal([&"oran"])
	)


func test_how_the_screen_shows_an_item_is_kept_and_saved_the_config_s_until_turned() -> void:
	var bag := _world.bag
	assert_str(bag.info()).is_equal("wide")
	bag.set_info(&"compact")
	assert_str(bag.info()).is_equal("compact")
	bag.set_info(&"tiny")
	assert_str(bag.info()).is_equal("compact")
	assert_array(_world.logged).contains(["WARN info: compact or wide, got 'tiny'"])
	var saved: Variant = JSON.parse_string(JSON.stringify(bag.state()))
	bag.reset()
	assert_str(bag.info()).is_equal("wide")
	assert_bool(bag.state().has("info")).is_false()
	bag.restore(saved)
	assert_str(bag.info()).is_equal("compact")
	bag.restore({"info": "huge"})
	assert_str(bag.info()).is_equal("wide")


func test_the_config_s_info_is_compact_or_wide() -> void:
	_world.sandbox.write_json("config/bag.json", {"info": "large"})
	assert_str(_world.bag.config().info).is_equal("wide")
	var says_info := func(line: String) -> bool:
		return line.contains("info: compact or wide, got 'large'")
	assert_array(_world.logged.filter(says_info)).has_size(1)


func test_a_locked_bag_reads_empty_keeps_what_is_given_and_takes_nothing_out() -> void:
	var bag := _world.bag
	bag.add(&"potion", 2)
	bag.add_money(500)
	_world.story.set_flag(&"bag_locked")
	assert_bool(bag.is_locked()).is_true()
	(
		assert_array([bag.count(&"potion"), bag.has(&"potion"), bag.held(), bag.items(&"medicine")])
		. is_equal([0, false, [], []])
	)
	# Given while locked: kept, not shown; nothing taken out; the money not locked.
	assert_bool(bag.receive(&"antidote")).is_true()
	assert_bool(bag.remove(&"potion")).is_false()
	assert_array([bag.count(&"antidote"), bag.money]).is_equal([0, 500])
	assert_array(bag.state()["items"]).is_equal([["potion", 2], ["antidote", 1]])
	_world.story.clear_flag(&"bag_locked")
	assert_array([bag.count(&"potion"), bag.count(&"antidote"), bag.held()]).is_equal(
		[2, 1, [&"potion", &"antidote"]]
	)
	assert_array(bag.items(&"medicine")).is_equal([&"potion", &"antidote"])
