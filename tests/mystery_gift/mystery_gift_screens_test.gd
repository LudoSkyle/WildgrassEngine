extends GdUnitTestSuite

# The mystery gifts' screens: the menu and its codes, the list on the
# Internet, what is said when a gift cannot be received or the game saved,
# and what closes under a question.

const World := preload("res://tests/support/gift_screens_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

const SEARCHING := "Looking for gifts…"
const AGAIN := "Do you want to enter a code again?"
const NONE := "No gift was found."

var _world: World
var _gifts: WgMysteryGiftsService
var _source: World.TestSource


func before_test() -> void:
	_world = World.new(self)
	_gifts = _world.mystery_gifts
	_source = World.TestSource.new()
	var code := World.Codes.fingerprint("spring", "SPRING")
	_world.give([World.gift("spring", {"code": code, "title": "Spring"})])
	_world.save.new_game(1)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _menu() -> WgMysteryGiftScreen:
	return _world.screens.stack()[0] as WgMysteryGiftScreen


func _online() -> WgMysteryGiftOnlineScreen:
	return _world.screens.stack()[1] as WgMysteryGiftOnlineScreen


func _lines(screen: WgScreen) -> Array:
	var shown := []
	for row: Label in screen.get_node("Panel/Rows/List").get_children():
		if row.visible and not row.text.is_empty():
			shown.append(row.text)
	return shown


## Opens the menu on the code's naming screen and types `code`.
func _type(code: String) -> void:
	_world.turn_on()
	_world.press("ui_accept")
	assert_str(_world.top()).is_equal("naming")
	_world.type(code)


## Opens the list of a source of `gifts`, until it is shown and its first
## message read.
func _open_list(gifts: Array) -> void:
	_source.gifts = gifts
	_gifts.source = _source
	_world.turn_on()
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.until_said("Choose the gift you want.")
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift_online")


func test_without_an_address_the_menu_has_no_internet_line() -> void:
	_world.turn_on()
	assert_array(_lines(_menu())).is_equal(["Get with a code", "See your gifts"])
	_world.press("ui_cancel")
	assert_bool(_world.is_left).is_true()
	_gifts.source = _source
	_world.turn_on()
	assert_array(_lines(_menu())).is_equal(
		["Get with a code", "Get via the Internet", "See your gifts"]
	)
	assert_array(_source.asked).is_empty()


func test_the_menu_s_cursor_goes_round_and_opens_the_line() -> void:
	_world.turn_on()
	_world.press("ui_up")
	assert_int(_menu().cursor).is_equal(1)
	_world.press("ui_down")
	assert_int(_menu().cursor).is_equal(0)
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_array(_world.names()).is_equal([&"mystery_gift", &"mystery_gift_received"])
	_world.press("ui_cancel")
	assert_array(_world.names()).is_equal([&"mystery_gift"])


func test_opened_again_meanwhile_the_menu_does_nothing() -> void:
	_world.turn_on()
	await _gifts.open()
	assert_array(_world.names()).is_equal([&"mystery_gift"])


func test_a_code_s_gift_is_received_saved_and_opens_then_the_menu_is_back() -> void:
	_type("spring")
	await _world.until_said(SEARCHING)
	assert_str((_menu().get_node("Panel/Rows/Code") as Label).text).is_equal("SPRING")
	await _world.until_said("Saving…")
	assert_bool(_gifts.has_received(&"spring")).is_true()
	assert_bool(_world.save.has(1)).is_true()
	await _world.until_top(&"mystery_gift_opening")
	(_world.screens.top() as WgMysteryGiftOpeningScreen)._process(10.0)
	await _world.until_said("You received the gift Spring!")
	assert_array(_world.sounds.played).contains([&"item"])
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift_opening")
	_world.press("ui_accept")
	await _world.frames_pass(2)
	assert_array(_world.names()).is_equal([&"mystery_gift"])
	assert_array(_lines(_menu())).has_size(2)
	assert_str(_menu().code).is_empty()
	_world.press("ui_cancel")
	assert_bool(_world.is_left).is_true()


func test_an_empty_code_goes_back_to_the_menu() -> void:
	for typed: String in ["", "  "]:
		_type(typed)
		await _world.frames_pass(2)
		assert_array(_world.names()).is_equal([&"mystery_gift"])
		_world.press("ui_cancel")


func test_a_code_that_opens_nothing_is_said_and_may_be_typed_again() -> void:
	_type("nope")
	await _world.until_said("This code opens nothing. Check it and try again.")
	_world.press("ui_accept")
	await _world.until_said(AGAIN)
	_world.press("ui_accept")
	await _world.until_top(&"naming")
	assert_str((_world.screens.top() as WgNamingScreen).result).is_equal("NOPE")
	_world.type("")
	await _world.until_said("This code opens nothing. Check it and try again.")
	_world.press("ui_accept")
	await _world.until_said(AGAIN)
	_world.press("ui_cancel")
	await _world.until_top(&"mystery_gift")
	assert_str(_menu().code).is_empty()


func test_why_a_code_s_gift_cannot_be_received_is_said() -> void:
	_gifts.receive(&"spring")
	_type("spring")
	await _world.until_said("You have received this gift already.")
	_world.press("ui_accept")
	await _world.until_said(AGAIN)
	_world.press("ui_cancel")
	await _world.until_top(&"mystery_gift")
	_world.press("ui_cancel")
	# Another game: no room for its item.
	_world.save.new_game(2)
	(_world.config.get_config(&"bag") as WgBagConfig).max_count = 1
	_world.bag.add(&"potion")
	_type("spring")
	# Longer than a page: the box writes the rest after a key.
	var page := "Your bag has not enough room for this gift. Make some room, then try"
	await _world.until(
		func() -> bool:
			return page.begins_with(_world.box_said()) and _world.box_said().length() > 40
	)
	assert_bool(_gifts.has_received(&"spring")).is_false()


func test_no_room_for_its_pokemon_is_said_and_nothing_received() -> void:
	var code := World.Codes.fingerprint("two", "TWO")
	_world.give([World.gift("two", {"code": code, "creatures": [{"id": "aquamon"}]})])
	_world.leave_room(0)
	_type("two")
	await _world.until_said(_world.texts.label("wg.shop.no_room"))
	assert_bool(_gifts.has_received(&"two")).is_false()


func test_a_gift_the_game_cannot_save_is_said_received_then_not_saved() -> void:
	_world.story.set_flag(&"save_disabled")
	_type("spring")
	await _world.until_said(SEARCHING)
	await _world.pass_opening()
	await _world.until_said("The game could not be saved.")
	assert_bool(_gifts.has_received(&"spring")).is_true()
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift")


func test_cancel_gives_up_a_code_looked_for_its_late_answer_gives_nothing() -> void:
	_source.is_slow = true
	_source.by_code = {"SUMMER": World.gift("summer")}
	_gifts.source = _source
	_type("summer")
	await _world.until(func() -> bool: return not _source.asked.is_empty())
	_world.press("ui_cancel")
	await _world.until_top(&"mystery_gift")
	assert_array(_source.asked).is_equal(["SUMMER", "cancel"])
	_source.answer()
	await _world.frames_pass(3)
	assert_array(_gifts.received()).is_empty()
	assert_array(_world.names()).is_equal([&"mystery_gift"])


func test_the_menu_closed_as_a_code_is_looked_for_receives_nothing() -> void:
	_source.is_slow = true
	_source.by_code = {"SUMMER": World.gift("summer")}
	_gifts.source = _source
	_type("summer")
	await _world.until(func() -> bool: return not _source.asked.is_empty())
	_menu().close()
	assert_array(_source.asked).is_equal(["SUMMER", "cancel"])
	assert_bool(_world.is_left).is_true()
	_source.answer()
	await _world.frames_pass(3)
	assert_array(_gifts.received()).is_empty()
	assert_array(_world.names()).not_contains([&"mystery_gift_opening"])


func test_a_gift_of_the_list_is_received_then_no_longer_there() -> void:
	await _open_list([World.gift("one", {"title": "One"}), World.gift("two", {"title": "Two"})])
	assert_array(_lines(_online())).is_equal(["One", "Two"])
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.until_said("Receiving your gift…")
	await _world.pass_opening()
	await _world.until_top(&"mystery_gift")
	assert_bool(_gifts.has_received(&"two")).is_true()
	_world.press("ui_accept")
	await _world.until_said("Choose the gift you want.")
	assert_array(_lines(_online())).is_equal(["One"])


func test_a_gift_of_the_list_refused_says_why_and_the_list_closes() -> void:
	await _open_list([World.gift("two", {"creatures": [{"id": "aquamon"}]})])
	_world.leave_room(0)
	_world.press("ui_accept")
	await _world.until_said(_world.texts.label("wg.shop.no_room"))
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift")
	assert_array(_gifts.received()).is_empty()


func test_no_gift_left_or_no_answer_is_said_never_an_empty_list() -> void:
	_gifts.source = _source
	for answer: Array in [
		[[], NONE],
		[null, "No answer. Check your Internet connection and try again."],
	]:
		_source.gifts = answer[0]
		_world.turn_on()
		_world.press("ui_down")
		_world.press("ui_accept")
		await _world.until_said(SEARCHING)
		assert_bool((_online().get_node("Panel") as Control).visible).is_false()
		await _world.until_said(answer[1])
		_world.press("ui_accept")
		await _world.until_top(&"mystery_gift")
		_world.press("ui_cancel")


func test_cancel_gives_up_the_list_looked_for() -> void:
	_source.is_slow = true
	_gifts.source = _source
	_world.turn_on()
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.until(func() -> bool: return not _source.asked.is_empty())
	_world.press("ui_cancel")
	await _world.until_top(&"mystery_gift")
	assert_array(_source.asked).is_equal(["list", "cancel"])


func test_leaving_the_list_is_asked_no_under_the_cursor() -> void:
	await _open_list([World.gift("one")])
	_world.press("ui_cancel")
	await _world.until_said("Do you want to stop here?")
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift_online")
	_world.press("ui_cancel")
	await _world.until_said("Do you want to stop here?")
	_world.press("ui_up")
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift")
	assert_array(_gifts.received()).is_empty()


func test_the_list_shows_six_gifts_and_follows_the_cursor() -> void:
	var many := []
	for number in 8:
		many.append(World.gift("g%d" % number, {"title": "G%d" % number}))
	await _open_list(many)
	var screen := _online()
	_world.press("ui_up")
	assert_int(screen.cursor).is_equal(0)
	for _step in 6:
		_world.press("ui_down")
	assert_array([screen.cursor, screen.offset]).is_equal([6, 1])
	assert_array(_lines(screen)).is_equal(["G1", "G2", "G3", "G4", "G5", "G6"])
	for _step in 3:
		_world.press("ui_down")
	assert_array([screen.cursor, screen.offset]).is_equal([7, 2])
	_world.press("ui_up")
	assert_array([screen.cursor, screen.offset]).is_equal([6, 2])


func test_the_pointer_moves_the_cursor_and_takes_a_line() -> void:
	_gifts.source = _source
	_world.turn_on()
	await _world.frames_pass(2)
	var rows := _menu().get_node("Panel/Rows/List").get_children()
	Mouse.move_onto(rows[2] as Control)
	assert_int(_menu().cursor).is_equal(2)
	assert_array(_world.sounds.played).is_equal([&"cursor"])
	Mouse.press_on(rows[1] as Control)
	assert_str(_world.names()[1]).is_equal("mystery_gift_online")


func test_a_title_is_shown_as_written() -> void:
	# From a saved game someone changed: a gift's own is refused as it is read.
	var title := "[give=potion*5]"
	_gifts.restore({"received": [{"id": "one", "title": title, "pokemon": [], "items": []}]})
	_world.turn_on()
	_world.press("ui_down")
	_world.press("ui_accept")
	var screen := _world.screens.top() as WgMysteryGiftReceivedScreen
	assert_array(_lines(screen)).is_equal([title])
	_world.screens.open(&"mystery_gift_opening", {"gift": _gifts.received()[0]})
	(_world.screens.top() as WgMysteryGiftOpeningScreen)._process(10.0)
	await _world.until_said("You received the gift %s!" % title)
	assert_int(_world.bag.count(&"potion")).is_equal(0)
