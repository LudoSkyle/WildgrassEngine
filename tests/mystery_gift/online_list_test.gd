extends GdUnitTestSuite

# The mystery gifts of a list on the Internet: read only when asked, with
# nothing about the player, and what keeps a bad answer out. Every request goes
# to a server of this computer.

const World := preload("res://tests/support/gift_world.gd")
const LocalServer := preload("res://tests/support/local_server.gd")
const OnlineList := preload("res://addons/wildgrass/mystery_gift/online_list.gd")

var _world: World
var _gifts: WgMysteryGiftsService
var _server: LocalServer


func before_test() -> void:
	_world = World.new(self)
	_gifts = _world.mystery_gifts
	_server = LocalServer.new()
	add_child(_server)
	_config({"url": _server.url(), "timeout": 5})


func after_test() -> void:
	_gifts.cancel()
	_server.free()
	_world.root.free()
	_world.cleanup()


func _config(values: Dictionary) -> void:
	_world.sandbox.write_json("config/mystery_gifts.json", values)


func _ids(listed: Variant) -> Array:
	var ids := []
	for gift: WgMysteryGift in listed as Array if listed is Array else []:
		ids.append(String(gift.id))
	return ids


## The requests under way.
func _requests() -> int:
	return (
		_world
		. root
		. find_children("*", "HTTPRequest", true, false)
		. filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
		. size()
	)


func test_a_game_without_an_address_never_connects() -> void:
	_config({"gifts": [World.gift("ours")]})
	_server.answer_json([World.gift("one")])
	assert_bool(_gifts.is_online()).is_false()
	assert_object(await _gifts.online_gifts()).is_null()
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)
	assert_int(_requests()).is_equal(0)
	assert_array(_server.asked).is_empty()
	assert_str(WgMysteryGiftsConfig.new().url).is_empty()


func test_an_address_alone_asks_nothing_until_the_player_does() -> void:
	assert_bool(_gifts.is_online()).is_true()
	_gifts.gifts()
	await await_millis(50)
	assert_int(_requests()).is_equal(0)
	assert_array(_server.asked).is_empty()


func test_the_list_at_the_address_is_read_and_a_gift_taken() -> void:
	_server.answer_json([World.gift("one", {"title": "Été"}), World.gift("two")])
	var listed: Array = await _gifts.online_gifts()
	assert_array(_ids(listed)).is_equal(["one", "two"])
	assert_str((listed[0] as WgMysteryGift).title_text()).is_equal("Été")
	assert_int(_requests()).is_equal(0)
	assert_bool(_gifts.take(listed[0]).is_received()).is_true()
	assert_array(_ids(await _gifts.online_gifts())).is_equal(["two"])


func test_a_game_s_config_file_put_online_is_read_too() -> void:
	_server.answer_json({"gifts": [World.gift("one")]})
	assert_array(_ids(await _gifts.online_gifts())).is_equal(["one"])


func test_a_request_says_nothing_of_the_player_nor_of_their_system() -> void:
	_world.trainer.name = "Marguerite"
	_server.answer_json([])
	await _gifts.online_gifts()
	var code := await _gifts.receive_code("spring")
	assert_int(code.status).is_equal(WgMysteryGiftResult.Status.UNKNOWN)
	assert_array(_server.asked).has_size(2)
	var lines := Array(_server.asked[0].strip_edges().split("\r\n"))
	assert_str(lines.pop_front()).is_equal("GET /gifts.json HTTP/1.1")
	lines = lines.filter(func(line: String) -> bool: return not line.begins_with("Host: "))
	assert_array(lines).contains_exactly_in_any_order(
		["User-Agent: Wildgrass", "Accept: application/json"]
	)
	# The code is looked for in the list: it is not sent.
	assert_str(_server.asked[1]).is_equal(_server.asked[0])


func test_a_code_is_found_in_the_list_and_its_gift_never_listed() -> void:
	var secret := World.gift("7", {"code": World.Codes.fingerprint("7", "SPRING")})
	secret["giftId"] = 7
	_server.answer_json([World.gift("one"), secret])
	assert_array(_ids(await _gifts.online_gifts())).is_equal(["one"])
	assert_int((await _gifts.receive_code("summer")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)
	var result := await _gifts.receive_code("spring")
	assert_bool(result.is_received()).is_true()
	assert_str(result.gift["id"]).is_equal("7")
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.ALREADY
	)


func test_a_code_of_the_game_s_files_connects_nowhere() -> void:
	var ours := World.gift("ours", {"code": World.Codes.fingerprint("ours", "SPRING")})
	_config({"url": _server.url(), "gifts": [ours]})
	assert_bool((await _gifts.receive_code("spring")).is_received()).is_true()
	assert_int(_requests()).is_equal(0)
	assert_array(_server.asked).is_empty()


func test_the_game_s_source_takes_the_address_s_place() -> void:
	var source := World.TestSource.new()
	source.gifts = [World.gift("mine")]
	_gifts.source = source
	assert_array(_ids(await _gifts.online_gifts())).is_equal(["mine"])
	assert_array(_server.asked).is_empty()


func test_an_answer_that_is_not_a_list_is_no_answer() -> void:
	for body: String in ["", "<html>", "4", '{"error": 1}', '[{"giftId": "one"']:
		_server.body = body.to_utf8_buffer()
		_world.logged.clear()
		assert_object(await _gifts.online_gifts()).is_null()
		assert_array(_world.warnings()).has_size(1)
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.NO_ANSWER
	)


func test_a_page_not_found_is_no_answer() -> void:
	_server.status = "404 Not Found"
	_server.answer_json([World.gift("one")])
	assert_object(await _gifts.online_gifts()).is_null()


func test_an_address_that_sends_elsewhere_is_not_followed() -> void:
	var other := LocalServer.new()
	add_child(other)
	other.answer_json([World.gift("one")])
	_server.status = "302 Found"
	_server.headers = ["Location: " + other.url()]
	var listed: Variant = await _gifts.online_gifts()
	var asked := other.asked.size()
	other.free()
	assert_object(listed).is_null()
	assert_int(asked).is_equal(0)


func test_a_list_past_256_kilobytes_is_refused() -> void:
	var text := JSON.stringify([World.gift("one")])
	_server.body = text.rpad(256 * 1024).to_utf8_buffer()
	assert_array(_ids(await _gifts.online_gifts())).is_equal(["one"])
	_server.body = text.rpad(256 * 1024 + 1).to_utf8_buffer()
	assert_object(await _gifts.online_gifts()).is_null()


func test_no_server_or_a_silent_one_is_no_answer() -> void:
	_config({"url": _server.url(), "timeout": 1})
	_server.is_silent = true
	var start := Time.get_ticks_msec()
	assert_object(await _gifts.online_gifts()).is_null()
	assert_int(Time.get_ticks_msec() - start).is_between(800, 4000)
	assert_int(_requests()).is_equal(0)
	_server.stop()
	assert_object(await _gifts.online_gifts()).is_null()


## Asks for the list, not waiting; it is added to `found` once known.
func _ask(found: Array) -> void:
	found.append(await _gifts.online_gifts())


func test_given_up_the_request_ends_and_another_may_be_made() -> void:
	_server.is_silent = true
	var found := []
	_ask(found)
	assert_int(_requests()).is_equal(1)
	_gifts.cancel()
	assert_array(found).is_equal([null])
	assert_int(_requests()).is_equal(0)
	_server.is_silent = false
	_server.answer_json([World.gift("one")])
	assert_array(_ids(await _gifts.online_gifts())).is_equal(["one"])
	assert_array(found).has_size(1)


func test_an_address_is_https_or_this_computer_s() -> void:
	for right: String in [
		"https://example.com/gifts.json",
		"https://example.com",
		"https://example.com:8443/a?b=c",
		"http://localhost:8000/gifts.json",
		"http://127.0.0.1/gifts.json",
		"http://[::1]:80/gifts.json",
	]:
		assert_str(OnlineList.address_problem(right)).override_failure_message(right).is_empty()
	for wrong: String in [
		"http://example.com/gifts.json",
		"http://localhost.example.com/",
		"http://127.0.0.1.example.com/",
		"http://localhost@example.com/",
		"https://user:word@example.com/",
		"https://user@example.com/",
		"http://127.0.0.2/",
		"https://",
		"https:///gifts.json",
		"https://a b.com/",
		"https://example.com\\@localhost/",
		"https://example.com/\nX-Header: 1",
		"https://éxample.com/",
		"https://example.com:port/",
		"ftp://example.com/",
		"file:///etc/hosts",
		"example.com/gifts.json",
	]:
		assert_str(OnlineList.address_problem(wrong)).override_failure_message(wrong).is_not_empty()


func test_a_wrong_address_or_timeout_is_logged_and_the_default_kept() -> void:
	_config({"url": "http://example.com/gifts.json", "timeout": 0, "gifts": [World.gift("ours")]})
	assert_bool(_gifts.is_online()).is_false()
	assert_float(_gifts.config().timeout).is_equal(10.0)
	assert_array(_world.warnings()).has_size(2)
	assert_object(_gifts.gift(&"ours")).is_not_null()
