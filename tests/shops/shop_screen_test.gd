extends GdUnitTestSuite

# The shop screen (feature 34): its lines, the good under the cursor, and
# buying as the reference: the money checked, how many or Yes and No, the
# money taken, the bonus, a limited shop's counts.

const World := preload("res://tests/support/shop_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Confirms on the good under the cursor and writes what is asked.
func _confirm() -> void:
	_world.press("ui_accept")
	_world.write()


func test_the_shop_shows_its_goods_the_money_and_the_good_under_the_cursor() -> void:
	_world.bag.add_money(12000)
	_world.bag.add(&"poke_ball", 2)
	var screen := _world.shop(
		[&"poke_ball", &"potion", &"bell", &"tm06", &"antidote"], {"prices": {&"antidote": 50}}
	)
	assert_array(_world.goods_rows(screen)).is_equal(
		[["Poké Ball", "$200"], ["Potion", "$300"], ["Bell", "$500"], ["TM06", "$3,000"]]
	)
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("$12,000")
	var lines: Array[String] = []
	for label: String in ["Name", "Description", "Held"]:
		lines.append(_world.text_of(screen, "Box/Details/Lines/" + label))
	assert_array(lines).is_equal(["Poké Ball", "A ball.", "In bag: 2"])
	# Not a limited shop: nothing left to say.
	assert_bool((screen.get_node("Box/Details/Lines/Stock") as Control).visible).is_false()
	assert_bool((screen.get_node("Panel") as Control).visible).is_true()
	# Round the list, the rows following the cursor.
	_world.press("ui_up")
	assert_str(screen.selected()["id"]).is_equal("antidote")
	assert_array(_world.goods_rows(screen)[0]).is_equal(["Potion", "$300"])
	assert_bool((screen.get_node("Box/List/Bar") as Control).visible).is_true()
	assert_str(_world.text_of(screen, "Box/Details/Lines/Name")).is_equal("Antidote")
	_world.press("ui_down")
	assert_str(screen.selected()["id"]).is_equal("poke_ball")
	assert_array(_world.goods_rows(screen)[0]).is_equal(["Poké Ball", "$200"])
	# The money shown follows the bag's.
	_world.bag.add_money(5)
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("$12,005")
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_array([screen.bought, screen.sold_out]).is_equal([[], false])


func test_a_shop_opened_without_its_background_hides_it() -> void:
	var screen := _world.shop([&"potion"], {"background": false})
	assert_bool((screen.get_node("Panel") as Control).visible).is_false()


func test_buying_asks_how_many_with_their_cost_then_yes_the_money_taken_after_thanks() -> void:
	_world.bag.add_money(1000)
	var given: Array[StringName] = []
	_world.bag.given.connect(func(id: StringName, _count: int) -> void: given.append(id))
	var screen := _world.shop([&"poke_ball"])
	_confirm()
	assert_str(_world.box_text()).is_equal("How many Poké Balls?")
	assert_array(_world.number()).is_equal(["1", "$200"])
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_false()
	_world.press("ui_up")
	_world.press("ui_up")
	assert_array(_world.number()).is_equal(["3", "$600"])
	_confirm()
	assert_str(_world.box_text()).is_equal("3 Poké Balls for $600?")
	assert_array(_world.choices()).is_equal(["Yes", "No"])
	_confirm()
	assert_str(_world.box_text()).is_equal("Thank you.")
	# Taken once "thank you" is read.
	assert_int(_world.bag.money).is_equal(1000)
	_world.press("ui_accept")
	assert_array([_world.bag.money, _world.bag.count(&"poke_ball")]).is_equal([400, 3])
	assert_bool(_world.buy_playing()).is_true()
	# Silently: no jingle.
	assert_array(given).is_empty()
	assert_array(screen.bought).is_equal([&"poke_ball"])
	assert_str(_world.text_of(screen, "Box/Details/Lines/Held")).is_equal("In bag: 3")
	assert_bool((screen.get_node("Box/Details") as Control).visible).is_true()


func test_how_many_says_whether_the_name_begins_with_a_vowel_for_an_article() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.shop.how_many", "Combien {vowel?d'|de }{item} ?")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.bag.add_money(1000)
	_world.shop([&"poke_ball", &"antidote"], {"prices": {&"antidote": 50}})
	_confirm()
	var asked := [_world.box_text()]
	_world.press("ui_cancel")
	await get_tree().process_frame
	_world.press("ui_down")
	_confirm()
	asked.append(_world.box_text())
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	assert_array(asked).is_equal(["Combien de Poké Balls ?", "Combien d'Antidote ?"])


func test_the_most_asked_is_what_the_money_pays_for_down_from_1_goes_to_it() -> void:
	_world.bag.add_money(500)
	_world.shop([&"poke_ball"])
	_confirm()
	_world.press("ui_down")
	assert_array(_world.number()).is_equal(["2", "$400"])
	_world.press("ui_up")
	assert_array(_world.number()).is_equal(["1", "$200"])


func test_no_and_cancel_buy_nothing() -> void:
	_world.bag.add_money(1000)
	var screen := _world.shop([&"poke_ball"])
	_confirm()
	_world.press("ui_cancel")
	await get_tree().process_frame
	_confirm()
	_confirm()
	_world.pick(1)
	assert_array([_world.bag.money, _world.bag.count(&"poke_ball"), screen.bought]).is_equal(
		[1000, 0, []]
	)
	assert_bool(_world.buy_playing()).is_false()


func test_a_good_the_money_does_not_pay_for_or_the_bag_cannot_take_is_refused() -> void:
	_world.bag.add_money(100)
	_world.shop([&"poke_ball"])
	_confirm()
	assert_str(_world.box_text()).is_equal("Not enough money.")
	assert_bool((_world.dialogue.box.get_node("Number") as Control).visible).is_false()
	_world.press("ui_accept")
	_world.bag.add_money(900)
	(_world.items.bag_config() as WgBagConfig).max_count = 5
	_world.bag.add(&"poke_ball", 5)
	await get_tree().process_frame
	_confirm()
	assert_str(_world.box_text()).is_equal("The bag takes no more of it.")
	_world.press("ui_accept")
	assert_int(_world.bag.money).is_equal(1000)


func test_an_item_not_consumed_is_bought_one_at_a_time_then_leaves_the_list() -> void:
	_world.bag.add_money(4000)
	var screen := _world.shop([&"bell", &"tm06", &"potion"])
	_confirm()
	assert_str(_world.box_text()).is_equal("1 Bell for $500?")
	assert_array(_world.choices()).is_equal(["Yes", "No"])
	_confirm()
	_world.press("ui_accept")
	assert_array([_world.bag.money, _world.bag.count(&"bell")]).is_equal([3500, 1])
	assert_array(_world.goods_rows(screen)).is_equal([["TM06", "$3,000"], ["Potion", "$300"]])
	# The cursor kept on its line: now the TM's, its number and move asked.
	assert_str(screen.selected()["id"]).is_equal("tm06")
	await get_tree().process_frame
	_confirm()
	assert_str(_world.box_text()).is_equal("TM06 Toxic for $3,000?")
	_confirm()
	_world.press("ui_accept")
	assert_array(screen.bought).is_equal([&"bell", &"tm06"])
	assert_array(_world.goods_rows(screen)).is_equal([["Potion", "$300"]])


func test_ten_balls_bought_at_once_bring_a_premier_ball_for_every_ten() -> void:
	_world.bag.add_money(10000)
	_world.shop([&"poke_ball", &"potion"])
	_confirm()
	_world.press("ui_right")
	_world.press("ui_right")
	assert_array(_world.number()).is_equal(["21", "$4,200"])
	_confirm()
	_confirm()
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("And 2 Premier Balls as a gift.")
	assert_int(_world.bag.count(&"premier_ball")).is_equal(2)
	_world.press("ui_accept")
	# Another kind, or fewer than ten: none.
	await get_tree().process_frame
	_world.press("ui_down")
	_confirm()
	for press in 9:
		_world.press("ui_up")
	_confirm()
	_confirm()
	_world.press("ui_accept")
	assert_int(_world.bag.count(&"premier_ball")).is_equal(2)
	# No bonus in the config: none.
	_world.shops.config().bonus = {}
	await get_tree().process_frame
	_world.press("ui_up")
	_confirm()
	for press in 9:
		_world.press("ui_up")
	_confirm()
	_confirm()
	_world.press("ui_accept")
	assert_array([_world.bag.count(&"poke_ball"), _world.bag.count(&"premier_ball")]).is_equal(
		[31, 2]
	)


func test_a_limited_shop_says_what_is_left_counts_it_down_and_closes_sold_out() -> void:
	_world.bag.add_money(5000)
	_world.shops.stock(&"collector", {&"potion": 1, &"poke_ball": 3})
	var screen := _world.shop(&"collector")
	var stock := screen.get_node("Box/Details/Lines/Stock") as Label
	assert_array([stock.visible, stock.text]).is_equal([true, "Left: 1"])
	_confirm()
	# No more than is left.
	_world.press("ui_up")
	assert_array(_world.number()).is_equal(["1", "$300"])
	_confirm()
	_confirm()
	_world.press("ui_accept")
	assert_dict(_world.shops.stock_of(&"collector")).is_equal({&"poke_ball": 3})
	assert_array(_world.goods_rows(screen)).is_equal([["Poké Ball", "$200"]])
	assert_str(stock.text).is_equal("Left: 3")
	await get_tree().process_frame
	# One Poké Ball, then the two left: bought once.
	_confirm()
	_confirm()
	_confirm()
	_world.press("ui_accept")
	assert_str(stock.text).is_equal("Left: 2")
	await get_tree().process_frame
	_confirm()
	_world.press("ui_down")
	_confirm()
	_confirm()
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_array([screen.bought, screen.sold_out]).is_equal([[&"potion", &"poke_ball"], true])
	assert_dict(_world.shops.stock_of(&"collector")).is_empty()


## An event running `commands` at once, its first page's.
func _event(id: int, commands: Array[WgEventCommand]) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % id
	event.event_id = id
	event.walkers = _world.walkers
	event.pages = [Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN})]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func test_an_event_s_shop_waits_until_it_closes() -> void:
	_world.map({}, Vector2i(8, 8))
	_world.bag.add_money(1000)
	var shop := WgEventShop.new()
	shop.goods = [&"poke_ball", &"potion"]
	shop.prices = {&"potion": 10}
	_event(1, [shop, Events.switch_on(9)] as Array[WgEventCommand])
	_world.events.advance(1.0 / 60.0)
	var screen := _world.screens.top() as WgShopScreen
	assert_array(screen.shown_lines()).is_equal([["Poké Ball", "$200"], ["Potion", "$10"]])
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_world.press("ui_cancel")
	await get_tree().process_frame
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_true()


func test_an_event_s_shop_with_nothing_to_show_opens_nothing_the_list_going_on() -> void:
	_world.map({}, Vector2i(8, 8))
	var none := WgEventShop.new()
	none.goods = [&"antidote"]
	_event(2, [none, Events.switch_on(10)] as Array[WgEventCommand])
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_10")).is_true()
	assert_array(_world.screens.stack()).is_empty()


## The middle of the list's row `slot`, in the list.
func _row_point(screen: WgShopScreen, slot: int) -> Vector2:
	var tree := screen.get_node("Box/List") as Tree
	return tree.get_item_area_rect(tree.get_root().get_child(slot)).get_center()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


# Feature 45: hover a line, a click buys it, the wheel moves, the right
# button leaves.
func test_the_pointer_puts_the_cursor_on_a_line_a_click_buys_it() -> void:
	var sounds := Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	_world.bag.add_money(1000)
	var screen := _world.shop(
		[&"poke_ball", &"potion", &"bell", &"tm06", &"antidote"], {"prices": {&"antidote": 50}}
	)
	await get_tree().process_frame
	var tree := screen.get_node("Box/List") as Tree
	Mouse.move_onto(tree, _row_point(screen, 2))
	assert_str(screen.selected()["id"]).is_equal("bell")
	Mouse.move_onto(tree, _row_point(screen, 2))
	assert_array(sounds.played).is_equal([&"cursor"])
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_str(screen.selected()["id"]).is_equal("antidote")
	# The rows scrolled a line: the first row shows the second good.
	Mouse.move_onto(tree, _row_point(screen, 0))
	assert_str(screen.selected()["id"]).is_equal("potion")
	Mouse.press_on(tree, _row_point(screen, 0))
	_world.write()
	assert_str(_world.box_text()).is_equal("How many Potions?")
	assert_bool(sounds.played.has(&"confirm")).is_true()
	Mouse.move_onto(tree, _row_point(screen, 3))
	screen.point_at(3)
	assert_str(screen.selected()["id"]).is_equal("potion")


func test_a_click_buys_the_line_under_it_none_past_the_list() -> void:
	_world.bag.add_money(1000)
	var screen := _world.shop([&"poke_ball", &"potion", &"bell"])
	await get_tree().process_frame
	screen.point_at(3)
	screen.click_on(-1)
	assert_str(screen.selected()["id"]).is_equal("poke_ball")
	assert_bool(_world.dialogue.is_open()).is_false()
	Mouse.press_on(screen.get_node("Box/List") as Tree, _row_point(screen, 1))
	_world.write()
	assert_str(_world.box_text()).is_equal("How many Potions?")


func test_the_right_button_leaves_the_shop() -> void:
	var screen := _world.shop([&"poke_ball", &"potion"])
	assert_bool(_button(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(screen.is_closed()).is_true()
