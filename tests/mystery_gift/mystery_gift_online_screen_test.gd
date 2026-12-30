extends GdUnitTestSuite

# The mystery gifts' list on the Internet: shown, chosen from, left, and what
# is said without a gift or an answer.

const World := preload("res://tests/support/gift_screens_world.gd")

const SEARCHING := "Looking for gifts…"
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


func _online() -> WgMysteryGiftOnlineScreen:
	return _world.screens.stack()[1] as WgMysteryGiftOnlineScreen


func _lines(screen: WgScreen) -> Array:
	var shown := []
	for row: Label in screen.get_node("Panel/Rows/List").get_children():
		if row.visible and not row.text.is_empty():
			shown.append(row.text)
	return shown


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
