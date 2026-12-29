extends GdUnitTestSuite

# A shop, or the bag open to sell, paid in a game's own currency (feature
# 34): the game's service answers for it, the money untouched.

const World := preload("res://tests/support/shop_world.gd")

const TOKENS := {"currency": &"tokens"}

var _world: World
var _shops: TokenShops


## A game's service: tokens beside the money.
class TokenShops:
	extends WgShopsService

	var tokens := 10
	var most_tokens := 50
	## Refuses the payment, whatever the player has.
	var refuses := false
	## Called once paid: what a game does of it.
	var paid := Callable()

	func money() -> int:
		return tokens if currency == &"tokens" else super()

	func pay(amount: int) -> bool:
		if currency != &"tokens":
			return super(amount)
		if refuses or amount > tokens:
			return false
		tokens -= amount
		if paid.is_valid():
			paid.call()
		return true

	func earn(amount: int) -> void:
		if currency == &"tokens":
			tokens += amount
		else:
			super(amount)

	func max_money() -> int:
		return most_tokens if currency == &"tokens" else super()

	func money_text(key: String) -> String:
		if currency != &"tokens":
			return key
		return (
			{
				"wg.money.amount": "{money} tokens",
				"wg.shop.confirm": "{count} {item} for {money} tokens?",
				"wg.shop.one": "One {item} for {money} tokens?",
				"wg.shop.no_money": "Not enough tokens.",
				"wg.shop.sell_confirm": "{money} tokens for it?",
				"wg.shop.sold": "Sold for {money} tokens.",
			}
			. get(key, key)
		)

	func sell_price(id: StringName) -> int:
		return super(id) / 50 if currency == &"tokens" else super(id)


func before_test() -> void:
	_world = World.new(self)
	_shops = TokenShops.new(
		_world.logger, _world.config, _world.items, _world.bag, _world.screens, _world.species
	)
	_world.services.shops = _shops
	_world.bag.add_money(1000)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Confirms what is written, or the number or the answer asked.
func _confirm() -> void:
	_world.press("ui_accept")
	_world.write()


## The shop of the Poké Ball at 3 tokens.
func _token_shop(goods: Variant = [&"poke_ball"], price := 3) -> WgShopScreen:
	return _world.shop(goods, {"prices": {&"poke_ball": price}, "currency": &"tokens"})


## Chooses the good under the cursor, one of it, Yes, up to "thank you".
func _buy_one() -> void:
	_confirm()
	_confirm()
	_confirm()
	assert_str(_world.box_text()).is_equal("Thank you.")


func _what_the_player_has() -> Array[int]:
	return [_shops.tokens, _world.bag.money, _world.bag.count(&"poke_ball")]


func test_a_shop_s_currency_is_shown_asked_and_taken_the_money_untouched() -> void:
	var screen := _token_shop()
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("10 tokens")
	assert_array(_world.goods_rows(screen)).is_equal([["Poké Ball", "3 tokens"]])
	_confirm()
	assert_array(_world.number()).is_equal(["1", "3 tokens"])
	# Down from 1: the most, what 10 tokens pay for.
	_world.press("ui_down")
	assert_array(_world.number()).is_equal(["3", "9 tokens"])
	_confirm()
	assert_str(_world.box_text()).is_equal("3 Poké Balls for 9 tokens?")
	_confirm()
	_world.press("ui_accept")
	assert_array(_what_the_player_has()).is_equal([1, 1000, 3])
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("1 tokens")
	await get_tree().process_frame
	_confirm()
	assert_str(_world.box_text()).is_equal("Not enough tokens.")


func test_once_the_shop_is_closed_or_freed_the_next_one_is_in_money() -> void:
	assert_str(str(_shops.currency)).is_empty()
	var screen := _token_shop()
	assert_str(str(_shops.currency)).is_equal("tokens")
	var on_closed: Array[int] = []
	screen.closed.connect(func() -> void: on_closed.append(_shops.money()))
	screen.close()
	assert_array(on_closed).is_equal([1000])
	_token_shop().free()
	assert_int(_shops.money()).is_equal(1000)
	screen = _world.shop([&"poke_ball"])
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("$1,000")
	_buy_one()
	_world.press("ui_accept")
	assert_array(_what_the_player_has()).is_equal([10, 800, 1])


func test_the_currency_holds_under_a_message_and_a_screen_the_purchase_opens() -> void:
	var opened: Array[WgScreen] = []
	_shops.paid = func() -> void: opened.append(_world.open())
	var screen := _token_shop()
	_buy_one()
	assert_bool(_world.screens.top() is WgMessageBox).is_true()
	assert_str(str(_shops.currency)).is_equal("tokens")
	_world.press("ui_accept")
	assert_int(opened.size()).is_equal(1)
	assert_object(_world.screens.top()).is_same(opened[0])
	assert_str(str(_shops.currency)).is_equal("tokens")
	assert_array(_what_the_player_has()).is_equal([7, 1000, 1])
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("7 tokens")
	opened[0].close()
	assert_str(str(_shops.currency)).is_equal("tokens")
	screen.close()
	assert_str(str(_shops.currency)).is_empty()


func test_a_shop_over_another_has_its_own_currency_then_the_first_s_is_back() -> void:
	_token_shop()
	var over := _world.shop([&"poke_ball"])
	assert_array([str(_shops.currency), _shops.money()]).is_equal(["", 1000])
	over.close()
	assert_array([str(_shops.currency), _shops.money()]).is_equal(["tokens", 10])


func test_the_money_changing_under_a_shop_in_tokens_still_shows_the_tokens() -> void:
	var screen := _token_shop()
	_world.bag.add_money(50)
	assert_str(_world.text_of(screen, "Box/Money")).is_equal("10 tokens")


func test_a_payment_refused_at_the_last_moment_gives_nothing_and_keeps_the_stock() -> void:
	_shops.stock(&"booth", {&"poke_ball": 2})
	var screen := _token_shop(&"booth")
	_shops.refuses = true
	_buy_one()
	_confirm()
	assert_str(_world.box_text()).is_equal("Not enough tokens.")
	_world.press("ui_accept")
	assert_array(_what_the_player_has()).is_equal([10, 1000, 0])
	assert_dict(_shops.stock_of(&"booth")).is_equal({&"poke_ball": 2})
	assert_array(screen.bought).is_empty()
	assert_bool(_world.buy_playing()).is_false()


func test_a_pokemon_is_paid_in_the_shop_s_currency_or_refused() -> void:
	_world.pokemon_species()
	var goods := [{"species": &"eevee", "price": 6}]
	_shops.open_pokemon(goods, TOKENS)
	_confirm()
	assert_str(_world.box_text()).is_equal("One Eevee for 6 tokens?")
	_confirm()
	_world.press("ui_accept")
	assert_array([_shops.tokens, _world.bag.money, _world.party.size()]).is_equal([4, 1000, 1])
	await get_tree().process_frame
	_confirm()
	assert_str(_world.box_text()).is_equal("Not enough tokens.")


func test_the_bag_sells_in_its_currency_up_to_its_most() -> void:
	_world.bag.add(&"potion", 9)
	_shops.most_tokens = 17
	var screen := _world.open_in(&"sell", TOKENS)
	assert_str((screen.get_node(screen.price) as Label).text).is_equal("3 tokens")
	_confirm()
	# Down from 1: the most, 7 tokens more.
	_world.press("ui_down")
	assert_array(_world.number()).is_equal(["2", "6 tokens"])
	_confirm()
	assert_str(_world.box_text()).is_equal("6 tokens for it?")
	_confirm()
	assert_str(_world.box_text()).is_equal("Sold for 6 tokens.")
	assert_array([_shops.tokens, _world.bag.money, _world.bag.count(&"potion")]).is_equal(
		[16, 1000, 7]
	)
	_world.press("ui_accept")
	await get_tree().process_frame
	# At its most: nothing asked, as with the money.
	_world.press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	screen.close()
	assert_int(_shops.sell_price(&"potion")).is_equal(150)


func test_an_event_s_shop_opens_in_its_currency() -> void:
	_world.events.shops = _shops
	var command := WgEventShop.new()
	command.goods = [&"poke_ball"]
	command.currency = &"tokens"
	command.run(_world.events.main)
	assert_str(str(_shops.currency)).is_equal("tokens")


func test_the_engine_s_own_service_takes_money_for_a_currency_told_once() -> void:
	_world.services.shops = WgShopsService.new(
		_world.logger, _world.config, _world.items, _world.bag, _world.screens, _world.species
	)
	_world.shop([&"poke_ball"]).close()
	assert_array(_told()).is_empty()
	for _time in 2:
		var screen := _world.shop([&"poke_ball"], TOKENS)
		assert_str(_world.text_of(screen, "Box/Money")).is_equal("$1,000")
		screen.close()
	assert_array(_told()).has_size(1)
	# A game's service answers for itself.
	_world.services.shops = _shops
	_world.shop([&"poke_ball"], {"currency": &"tickets"})
	assert_array(_told()).has_size(1)


func _told() -> Array:
	return _world.logged.filter(func(line: String) -> bool: return line.contains("currency '"))
