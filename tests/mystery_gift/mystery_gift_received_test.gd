extends GdUnitTestSuite

# The screens of what a gift held: the gifts received, the newest first, and a
# gift opening.

const World := preload("res://tests/support/gift_screens_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

const MANY := {
	"title": "Many",
	"items": [{"id": "potion", "count": 3}, {"id": "antidote"}, {"id": "rare_candy"}],
	"creatures": [{"id": "aquamon", "given_name": "Bubbles"}],
	"eggs": [{"id": "leafmon"}],
}

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.save.new_game(1)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _receive(gifts: Array) -> void:
	_world.give(gifts)
	for gift: Dictionary in gifts:
		(
			assert_bool(_world.mystery_gifts.receive(StringName(gift["giftId"])).is_received())
			. is_true()
		)


func _open() -> WgMysteryGiftReceivedScreen:
	return _world.screens.open(&"mystery_gift_received") as WgMysteryGiftReceivedScreen


func _lines(screen: WgScreen) -> Array:
	var shown := []
	for row: Label in screen.get_node("Panel/Rows/List").get_children():
		if row.visible:
			shown.append(row.text)
	return shown


## What the page of `held` shows.
func _things(held: WgMysteryGiftContents) -> Array:
	var shown := []
	for at in WgMysteryGiftContents.SHOWN:
		var slot := held.get_node("Slot%d" % at)
		var name_shown := (slot.get_node("Name") as Label).text
		if not name_shown.is_empty():
			shown.append([(slot.get_node("Count") as Label).text, name_shown])
	return shown


func test_the_gifts_received_show_the_newest_first() -> void:
	_receive([World.gift("a", {"title": "A"}), World.gift("b", {"title": "B"})])
	var screen := _open()
	assert_array(_lines(screen)).is_equal(["B", "A"])
	assert_bool((screen.get_node(screen.none) as Label).visible).is_false()
	_world.press("ui_up")
	assert_int(screen.cursor).is_equal(0)
	_world.press("ui_down")
	_world.press("ui_down")
	assert_int(screen.cursor).is_equal(1)
	assert_array(_lines(screen)).is_equal(["A"])


func test_with_none_received_it_says_so_and_opens_nothing() -> void:
	var screen := _open()
	var said := screen.get_node(screen.none) as Label
	assert_array([said.visible, said.text]).is_equal([true, "No gift was found."])
	_world.press("ui_accept")
	assert_bool(screen.is_unfolded).is_false()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_a_gift_opens_on_its_pokemon_its_eggs_then_its_items_four_a_page() -> void:
	_receive([World.gift("many", MANY)])
	var screen := _open()
	_world.press("ui_accept")
	assert_bool(screen.is_unfolded).is_true()
	var held := screen.get_node(screen.contents) as WgMysteryGiftContents
	var first := [["x1", "Aquamon"], ["x1", "Egg"], ["x3", "Potion"], ["x1", "antidote"]]
	first[3][1] = _world.texts.label(_world.items.item(&"antidote").name)
	assert_array(_things(held).slice(0, 3)).is_equal(first.slice(0, 3))
	assert_int(held.things.size()).is_equal(5)
	assert_int(held.pages()).is_equal(2)
	_world.press("ui_right")
	assert_int(held.page).is_equal(1)
	_world.press("ui_right")
	assert_int(held.page).is_equal(0)
	_world.press("ui_left")
	assert_int(held.page).is_equal(1)
	# Its first drawing alone.
	var icon: Texture2D = held.things[0]["icon"]
	assert_vector(icon.get_size()).is_equal(Vector2(16, 16))
	assert_object(held.things[2]["icon"]).is_same(_world.potion_icon)
	# Drawn a pixel for a pixel, whatever its size.
	var drawn := held.get_node(^"Slot0/Icon") as TextureRect
	assert_int(drawn.stretch_mode).is_equal(TextureRect.STRETCH_KEEP_CENTERED)
	assert_vector(drawn.custom_minimum_size).is_equal(Vector2(32, 32))
	_world.press("ui_cancel")
	assert_array([screen.is_unfolded, screen.is_closed()]).is_equal([false, false])
	_world.press("ui_accept")
	assert_int(held.page).is_equal(0)


func test_the_page_s_number_shows_with_several_pages_only() -> void:
	_receive([World.gift("many", MANY), World.gift("b")])
	var screen := _open()
	var mark := (screen.get_node(screen.contents) as WgMysteryGiftContents).page_mark()
	_world.press("ui_accept")
	assert_bool(mark.is_visible_in_tree()).is_false()
	_world.press("ui_cancel")
	_world.press("ui_down")
	_world.press("ui_accept")
	assert_array([mark.is_visible_in_tree(), mark.text]).is_equal([true, "1/2"])
	_world.press("ui_right")
	assert_str(mark.text).is_equal("2/2")
	_world.press("ui_right")
	assert_str(mark.text).is_equal("1/2")


func test_the_longest_name_stops_before_the_page_s_number() -> void:
	_world.items.item(&"potion").name = "W".repeat(40)
	_receive([World.gift("many", MANY)])
	var screen := _open()
	_world.press("ui_accept")
	await _world.frames_pass(2)
	var held := screen.get_node(screen.contents) as WgMysteryGiftContents
	var mark := held.page_mark().get_global_rect()
	assert_bool(Rect2(0, 0, 320, 240).encloses(mark)).is_true()
	for at in WgMysteryGiftContents.SHOWN:
		var written := (held.get_node("Slot%d/Name" % at) as Control).get_global_rect()
		assert_float(written.end.x).is_less_equal(mark.position.x)


func test_what_the_game_has_no_more_shows_its_id() -> void:
	var entry := {
		"pokemon":
		[
			{"species": "gone", "form": 0, "shiny": false, "female": false, "egg": false},
			{"species": "gone", "form": 0, "shiny": false, "female": false, "egg": true}
		],
		"items": [["lost", 2]]
	}
	var things := WgMysteryGiftContents.things_of(entry, _world.services)
	(
		assert_array(
			things.map(func(each: Dictionary) -> Array: return [each["name"], each["count"]])
		)
		. is_equal([["gone", 1], ["Egg", 1], ["lost", 2]])
	)


func test_the_pointer_opens_a_gift_and_turns_its_pages() -> void:
	_receive([World.gift("many", MANY), World.gift("b")])
	var screen := _open()
	await _world.frames_pass(2)
	Mouse.press_on(screen.get_node("Panel/Rows/List").get_child(1) as Control)
	assert_array([screen.cursor, screen.is_unfolded]).is_equal([1, true])
	var held := screen.get_node(screen.contents) as WgMysteryGiftContents
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(held.page).is_equal(1)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_UP)
	assert_int(held.page).is_equal(0)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_RIGHT)
	assert_array([screen.is_unfolded, screen.is_closed()]).is_equal([false, false])
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_UP)
	assert_int(screen.cursor).is_equal(0)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()


func test_a_click_on_the_page_s_number_turns_the_page_on_both_screens() -> void:
	_receive([World.gift("many", MANY)])
	var screen := _open()
	_world.press("ui_accept")
	await _world.frames_pass(2)
	var held := screen.get_node(screen.contents) as WgMysteryGiftContents
	Mouse.press_on(held.page_mark())
	assert_int(held.page).is_equal(1)
	Mouse.press_on(held.page_mark())
	assert_int(held.page).is_equal(0)
	screen.close()
	_world.screens.advance(1.0)
	var opening := (
		_world.screens.open(&"mystery_gift_opening", {"gift": _world.mystery_gifts.received()[0]})
		as WgMysteryGiftOpeningScreen
	)
	_world.screens.advance(1.0)
	opening._process(10.0)
	await _world.until_said("You received the gift Many!")
	var shown := opening.get_node(opening.contents) as WgMysteryGiftContents
	assert_str(shown.page_mark().text).is_equal("1/2")
	# The message first: it is read, then the number takes a click.
	Mouse.press_on(shown.page_mark())
	assert_int(shown.page).is_equal(0)
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift_opening")
	await _world.frames_pass(2)
	assert_int(shown.page).is_equal(0)
	Mouse.press_on(shown.page_mark())
	assert_array([shown.page, opening.is_closed()]).is_equal([1, false])
	Mouse.press_on(opening, Vector2(20, 20))
	assert_bool(opening.is_closed()).is_true()


func test_a_gift_opens_step_by_step_no_key_taken() -> void:
	_receive([World.gift("many", MANY)])
	var gift := _world.mystery_gifts.received()[0]
	var screen := (
		_world.screens.open(&"mystery_gift_opening", {"gift": gift}) as WgMysteryGiftOpeningScreen
	)
	screen.set_process(false)
	var picture := screen.get_node(screen.gift_picture) as Control
	var white := screen.get_node(screen.white) as CanvasItem
	assert_bool(picture.visible).is_false()
	screen.draw_at(1.0)
	assert_array([picture.visible, picture.position.y]).is_equal([true, -60.0])
	screen.draw_at(1.5)
	assert_float(picture.position.y).is_equal(20.0)
	screen.draw_at(3.0)
	assert_array([picture.position.y, white.modulate.a]).is_equal([100.0, 0.0])
	screen.draw_at(3.3)
	assert_float(white.modulate.a).is_equal_approx(0.5, 0.01)
	screen.draw_at(3.5)
	assert_float(white.modulate.a).is_equal(1.0)
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	assert_bool((screen.get_node(screen.summary) as CanvasItem).visible).is_false()
	screen._process(3.95)
	assert_bool((screen.get_node(screen.summary) as CanvasItem).visible).is_true()
	assert_array(_world.sounds.played).is_equal([&"item"])
	await _world.until_said("You received the gift Many!")
	_world.press("ui_accept")
	await _world.until_top(&"mystery_gift_opening")
	var held := screen.get_node(screen.contents) as WgMysteryGiftContents
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(held.page).is_equal(1)
	Mouse.key(_world.screens, _world.dialogue, MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()


func test_opened_without_a_gift_it_closes() -> void:
	for args: Dictionary in [{}, {"gift": null}, {"gift": {}}]:
		var screen := _world.screens.open(&"mystery_gift_opening", args)
		assert_bool(screen == null or screen.is_closed()).is_true()
	assert_array(_world.names()).is_empty()
