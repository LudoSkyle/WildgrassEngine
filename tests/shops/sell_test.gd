extends GdUnitTestSuite

# Selling (feature 34): the selling price, how many may be sold, and the
# bag's `sell` mode: its pockets, each price, how many then Yes or No.

const World := preload("res://tests/support/shop_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Confirms on the item under the cursor and writes what is asked.
func _confirm() -> void:
	_world.press("ui_accept")
	_world.write()


func test_an_item_sells_for_half_its_price_rounded_down() -> void:
	(_world.items.item(&"antidote") as WgItem).price = 51
	var paid := [&"poke_ball", &"potion", &"antidote", &"premier_ball"].map(
		func(id: StringName) -> int: return _world.shops.sell_price(id)
	)
	assert_array(paid).is_equal([100, 150, 25, 0])
	(_world.items.item(&"antidote") as WgItem).price = 1
	assert_int(_world.shops.sell_price(&"antidote")).is_equal(0)
	# Another rate, rounded down without a float's error.
	_world.shops.config().sell_rate = 0.29
	(_world.items.item(&"antidote") as WgItem).price = 100
	assert_int(_world.shops.sell_price(&"antidote")).is_equal(29)
	assert_int(_world.shops.sell_price(&"nugget")).is_equal(0)


func test_the_most_sold_is_what_the_bag_holds_no_more_than_the_money_takes() -> void:
	_world.bag.add(&"potion", 5)
	_world.bag.add(&"antidote", 2)
	assert_int(_world.shops.most_sold(&"potion")).is_equal(5)
	assert_int(_world.shops.most_sold(&"antidote")).is_equal(0)
	_world.bag.add_money(_world.items.bag_config().max_money - 400)
	assert_int(_world.shops.most_sold(&"potion")).is_equal(2)
	# Sold: the items leave, the money comes; more than the most, nothing.
	assert_bool(_world.shops.sell(&"potion", 3)).is_false()
	assert_bool(_world.shops.sell(&"potion", 0)).is_false()
	assert_bool(_world.shops.sell(&"antidote", 1)).is_false()
	assert_bool(_world.shops.sell(&"potion", 2)).is_true()
	assert_array([_world.bag.count(&"potion"), _world.bag.money]).is_equal(
		[3, _world.items.bag_config().max_money - 100]
	)


func test_the_sell_mode_shows_the_pockets_but_the_key_items_and_each_price() -> void:
	var pockets := (_world.items.bag_config() as WgBagConfig).pockets
	pockets[1]["reveal"] = true
	_world.bag.add(&"potion", 2)
	_world.bag.add(&"bell")
	var screen := _world.open_in(&"sell")
	assert_array(screen.pockets).is_equal([&"medicine", &"berries"])
	var price := screen.get_node("Box/Details/Price") as Label
	assert_array([price.visible, price.text]).is_equal([true, "$150"])
	# The Cancel line: none.
	_world.press("ui_down")
	assert_bool(price.visible).is_false()
	screen.close()
	# The pockets given.
	(_world.items.bag_config() as WgBagConfig).sell_pockets = ["key_items"]
	screen = _world.open_in(&"sell")
	assert_array(screen.pockets).is_equal([&"key_items"])
	assert_str((screen.get_node("Box/Details/Price") as Label).text).is_equal("$250")
	screen.close()
	# The pockets asked, the key items' too.
	(_world.items.bag_config() as WgBagConfig).sell_pockets = []
	screen = _world.open_in(&"sell", {"pockets": [&"key_items", &"medicine"]})
	assert_array(screen.pockets).is_equal([&"key_items", &"medicine"])
	screen.close()
	# Another mode shows no price.
	screen = _world.open()
	assert_bool((screen.get_node("Box/Details/Price") as Label).visible).is_false()


func test_selling_asks_how_many_from_1_with_the_money_then_yes_the_money_comes() -> void:
	_world.bag.add(&"potion", 3)
	var screen := _world.open_in(&"sell")
	_confirm()
	assert_str(_world.box_text()).is_equal("How many Potions will you sell?")
	assert_array(_world.number()).is_equal(["1", "$150"])
	_world.press("ui_up")
	assert_array(_world.number()).is_equal(["2", "$300"])
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
	_confirm()
	assert_str(_world.box_text()).is_equal("I can pay $300. Would that be OK?")
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("Turned over the Potions and received $300.")
	assert_array([_world.bag.count(&"potion"), _world.bag.money]).is_equal([1, 300])
	_world.press("ui_accept")
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	assert_array(_world.rows(screen)).is_equal([["Potion", "×1"]])
	# The last one: no more than the bag holds; No sells nothing.
	await get_tree().process_frame
	_confirm()
	_world.press("ui_up")
	assert_array(_world.number()).is_equal(["1", "$150"])
	_confirm()
	_world.pick(1)
	assert_array([_world.bag.count(&"potion"), _world.bag.money]).is_equal([1, 300])
	await get_tree().process_frame
	_confirm()
	_world.press("ui_cancel")
	await get_tree().process_frame
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_how_many_says_whether_the_name_begins_with_a_vowel() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.shop.sell_how_many", "Combien {vowel?d'|de }{item} ?")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	(_world.items.item(&"antidote") as WgItem).price = 50
	_world.bag.add(&"antidote")
	_world.open_in(&"sell")
	_confirm()
	var asked := _world.box_text()
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	assert_str(asked).is_equal("Combien d'Antidote ?")


func test_an_item_at_0_cannot_be_sold_the_money_full_buzzes() -> void:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	# The key's own sound goes through the engine's audio: counted apart.
	var loud: Array[String] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void:
			if not event.has_meta(&"quiet"):
				loud.append(str((event as InputEventAction).action))
	)
	_world.bag.add(&"antidote")
	_world.bag.add(&"potion")
	_world.open_in(&"sell")
	_confirm()
	assert_str(_world.box_text()).is_equal("Antidote? Oh no, I can't buy that.")
	_world.press("ui_accept")
	await get_tree().process_frame
	_world.bag.add_money(_world.items.bag_config().max_money)
	loud.clear()
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	# The buzzer alone: the key taken quietly.
	assert_array([sounds.played, loud]).is_equal([[&"buzzer"], ["ui_down"]])
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_selling_with_no_shops_service_opens_nothing() -> void:
	_world.services.shops = null
	assert_bool(_world.open_in(&"sell").is_closed()).is_true()
	assert_object(_world.screens.top()).is_null()
	assert_array(_world.logged).is_equal(["ERROR no shops service to sell to"])


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)
