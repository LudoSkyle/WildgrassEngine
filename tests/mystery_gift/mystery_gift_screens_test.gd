extends GdUnitTestSuite

# The mystery gifts' menu and its codes: what is said when a gift cannot be
# received or the game saved, and the screens closed at any moment.

const World := preload("res://tests/support/gift_screens_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

const SEARCHING := "Looking for gifts…"
const AGAIN := "Do you want to enter a code again?"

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
	var ended := []
	var again := func() -> void:
		await _gifts.open()
		ended.append(true)
	again.call()
	assert_array(ended).is_equal([true])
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
	var said := []
	var opened := func() -> bool:
		said.append(_world.box_said())
		return _world.top() == &"mystery_gift_opening"
	await _world.until(opened)
	assert_array(said).not_contains(["Saving…"])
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
	assert_array(_world.names()).is_empty()


func test_the_menu_closed_as_the_wait_is_still_being_written_leaves_no_message() -> void:
	_world.dialogue.config().letters_per_second = 200.0
	_source.by_code = {"SUMMER": World.gift("summer")}
	_gifts.source = _source
	_type("summer")
	await _world.until(func() -> bool: return _world.dialogue.is_open())
	_menu().close()
	await _world.until(func() -> bool: return _world.names().is_empty())
	assert_array(_source.asked).is_empty()
	assert_array(_gifts.received()).is_empty()


func test_closed_or_freed_at_any_moment_nothing_is_stuck_and_the_menu_opens_again(
	stage: String,
	is_freed: bool,
	_test_parameters := [
		["wait", false],
		["wait", true],
		["writing", true],
		["refusal", false],
		["refusal", true],
		["opening", false],
		["opening", true],
		["received", true],
		["list wait", false],
		["list wait", true],
		["list", true]
	]
) -> void:
	_gifts.source = _source
	_source.gifts = [World.gift("one")]
	_source.is_slow = stage in ["wait", "list wait"]
	if stage == "writing":
		_world.dialogue.config().letters_per_second = 200.0
	if stage.begins_with("list"):
		_world.turn_on()
		_world.press("ui_down")
		_world.press("ui_accept")
	else:
		_type("spring" if stage in ["opening", "received"] else "nope")
	match stage:
		"wait", "list wait":
			await _world.until(func() -> bool: return not _source.asked.is_empty())
		"writing":
			await _world.until(func() -> bool: return _world.dialogue.is_open())
		"refusal":
			await _world.until_said("This code opens nothing. Check it and try again.")
		"opening", "received":
			await _world.until_top(&"mystery_gift_opening")
		"list":
			await _world.until_said("Choose the gift you want.")
	if stage == "received":
		(_world.screens.top() as WgMysteryGiftOpeningScreen)._process(10.0)
		await _world.until_said("You received the gift Spring!")
	for screen in _world.screens.stack():
		if String(screen.screen_name).begins_with("mystery_gift"):
			if is_freed:
				screen.free()
			else:
				screen.close()
	_source.answer()
	# A message under way is read as any other.
	var free := func() -> bool:
		if _world.dialogue.is_busy():
			_world.press("ui_accept")
		return _world.names().is_empty() and not _world.dialogue.is_busy()
	await _world.until(free)
	await _world.frames_pass(3)
	assert_array(_world.names()).is_empty()
	assert_bool(_world.is_left).is_true()
	assert_int(_gifts.received().size()).is_equal(1 if stage in ["opening", "received"] else 0)
	_source.is_slow = false
	_world.dialogue.config().letters_per_second = 0.0
	_type("nope")
	await _world.until_said("This code opens nothing. Check it and try again.")


func test_the_right_button_cancels_and_the_wheel_steps() -> void:
	var gifts := [World.gift("one"), World.gift("two")]
	await _open_list(gifts)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(_online().cursor).is_equal(1)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_UP)
	assert_int(_online().cursor).is_equal(0)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_RIGHT)
	await _world.until_said("Do you want to stop here?")
	_world.press("ui_up")
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift")
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(_menu().cursor).is_equal(2)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_RIGHT)
	assert_bool(_world.is_left).is_true()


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
