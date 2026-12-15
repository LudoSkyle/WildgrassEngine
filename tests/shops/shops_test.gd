extends GdUnitTestSuite

# The shops service (feature 34): the lines a shop shows, how many may be
# bought, the limited shops' stocks and their save.

const World := preload("res://tests/support/shop_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _ids(lines: Array[Dictionary]) -> Array:
	return lines.map(func(line: Dictionary) -> Array: return [line["id"], line["price"]])


func test_a_shop_shows_its_known_goods_at_their_prices_or_those_given() -> void:
	var goods := [&"poke_ball", &"antidote", &"nugget", &"potion", &"bell", &"tm06"]
	# Unknown: logged and left out; no price: left out.
	assert_array(_ids(_world.shops.lines(goods))).is_equal(
		[[&"poke_ball", 200], [&"potion", 300], [&"bell", 500], [&"tm06", 3000]]
	)
	assert_array(_world.logged).is_equal(["ERROR unknown item 'nugget'"])
	# A price given over the item's, by id or text; 0 or less: left out.
	(
		assert_array(_ids(_world.shops.lines(goods, {&"antidote": 50, "potion": 0, &"tm06": -1})))
		. is_equal([[&"poke_ball", 200], [&"antidote", 50], [&"bell", 500]])
	)
	# An item not consumed the bag holds is left out; a consumed one stays.
	_world.bag.add(&"bell")
	_world.bag.add(&"potion")
	assert_array(_ids(_world.shops.lines([&"potion", &"bell"]))).is_equal([[&"potion", 300]])
	assert_int(_world.shops.lines([&"potion"])[0]["count"]).is_equal(WgShopsService.UNLIMITED)


func test_the_most_one_may_buy_is_what_the_money_pays_for_the_bag_takes_and_is_left() -> void:
	var ball := {"id": &"poke_ball", "price": 200, "count": WgShopsService.UNLIMITED}
	assert_int(_world.shops.most(ball)).is_equal(0)
	_world.bag.add_money(1000)
	assert_int(_world.shops.most(ball)).is_equal(5)
	# The bag's limit, less what it holds.
	(_world.items.bag_config() as WgBagConfig).max_count = 7
	_world.bag.add(&"poke_ball", 4)
	assert_int(_world.shops.most(ball)).is_equal(3)
	_world.bag.add(&"poke_ball", 3)
	assert_int(_world.shops.most(ball)).is_equal(0)
	# What is left in a limited shop.
	(_world.items.bag_config() as WgBagConfig).max_count = 0
	ball["count"] = 2
	assert_int(_world.shops.most(ball)).is_equal(2)
	# An item not consumed: one at most.
	assert_int(_world.shops.most({"id": &"bell", "price": 100, "count": -1})).is_equal(1)
	assert_int(_world.shops.most({"id": &"bell", "price": 2000, "count": -1})).is_equal(0)
	# Held already: none.
	_world.bag.add(&"bell")
	assert_int(_world.shops.most({"id": &"bell", "price": 100, "count": -1})).is_equal(0)


func test_a_limited_shop_adds_counts_one_when_none_and_one_for_an_item_not_consumed() -> void:
	assert_bool(_world.shops.has(&"collector")).is_false()
	var changed: Array[StringName] = []
	_world.shops.changed.connect(func(shop: StringName) -> void: changed.append(shop))
	_world.shops.stock(&"collector", {&"potion": 3, "poke_ball": 10, &"bell": 4})
	_world.shops.stock(&"collector", [&"potion", &"bell", &"nugget"])
	assert_bool(_world.shops.has(&"collector")).is_true()
	assert_dict(_world.shops.stock_of(&"collector")).is_equal(
		{&"potion": 4, &"poke_ball": 10, &"bell": 1}
	)
	assert_array(_world.logged).is_equal(["ERROR unknown item 'nugget'"])
	# Its lines say what is left, in the order stocked.
	(
		assert_array(
			_world.shops.lines(&"collector").map(
				func(line: Dictionary) -> int: return line["count"]
			)
		)
		. is_equal([4, 10, 1])
	)
	# Replaced: emptied first.
	_world.shops.stock(&"collector", {&"poke_ball": 2}, true)
	assert_dict(_world.shops.stock_of(&"collector")).is_equal({&"poke_ball": 2})
	assert_array(changed).is_equal([&"collector", &"collector", &"collector"])


func test_unstocking_takes_counts_away_all_of_an_id_alone_an_item_at_0_leaves() -> void:
	_world.shops.stock(&"collector", {&"potion": 3, &"poke_ball": 10, &"bell": 1})
	_world.shops.unstock(&"collector", {&"potion": 1, &"poke_ball": 10, &"nugget": 2})
	assert_dict(_world.shops.stock_of(&"collector")).is_equal({&"potion": 2, &"bell": 1})
	_world.shops.unstock(&"collector", [&"potion"])
	assert_dict(_world.shops.stock_of(&"collector")).is_equal({&"bell": 1})
	# A shop never made: nothing.
	_world.shops.unstock(&"nowhere", [&"bell"])
	assert_bool(_world.shops.has(&"nowhere")).is_false()


func test_opening_a_shop_unknown_or_with_nothing_to_show_opens_nothing() -> void:
	assert_object(_world.shop(&"collector")).is_null()
	assert_array(_world.logged).is_equal(["ERROR no shop 'collector' to open: stock() makes it"])
	_world.shops.stock(&"collector", {&"antidote": 1})
	assert_object(_world.shop(&"collector")).is_null()
	assert_object(_world.shop([&"antidote"])).is_null()
	assert_array(_world.screens.stack()).is_empty()
	var opened := _world.shop([&"potion"], {"prices": {&"potion": 10}})
	assert_object(opened).is_same(_world.screens.top())
	assert_array(opened.shown_lines()).is_equal([["Potion", "$10"]])


func test_the_stocks_are_saved_and_restored_an_old_save_has_none() -> void:
	_world.shops.stock(&"collector", {&"potion": 3, &"bell": 1})
	var saved := _world.shops.state()
	assert_dict(saved).is_equal({"stocks": {"collector": {"potion": 3, "bell": 1}}, "pokemon": {}})
	var written := JSON.parse_string(JSON.stringify(saved)) as Dictionary
	_world.shops.reset()
	assert_bool(_world.shops.has(&"collector")).is_false()
	_world.shops.restore(written)
	assert_dict(_world.shops.stock_of(&"collector")).is_equal({&"potion": 3, &"bell": 1})
	_world.shops.restore({})
	assert_bool(_world.shops.has(&"collector")).is_false()
	_world.shops.restore({"stocks": "broken"})
	assert_bool(_world.shops.has(&"collector")).is_false()


func test_nothing_may_be_bought_while_the_bag_is_locked() -> void:
	var ball := {"id": &"poke_ball", "price": 200, "count": WgShopsService.UNLIMITED}
	_world.bag.add_money(1000)
	_world.story.set_flag(&"bag_locked")
	assert_int(_world.shops.most(ball)).is_equal(0)
	_world.story.clear_flag(&"bag_locked")
	assert_int(_world.shops.most(ball)).is_equal(5)
