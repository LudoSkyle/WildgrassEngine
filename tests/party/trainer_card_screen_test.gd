extends GdUnitTestSuite

# The engine's trainer card (feature 35): who the player is, since when,
# for how long, their money and their badges, written as it opens.

const World := preload("res://tests/support/walking_world.gd")

## 15 March 2026, noon UTC.
const STARTED := 1773576000

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.random.seed = 3
	_world.trainer.now = func() -> int: return STARTED
	_world.trainer.time_zone = func() -> int: return 0
	_world.trainer.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _open() -> WgTrainerCardScreen:
	return _world.screens.open(&"trainer_card") as WgTrainerCardScreen


func _text(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


func test_the_card_writes_the_name_the_id_the_money_the_badges_the_time_and_the_start() -> void:
	_world.trainer.boy_id = 123456789
	_world.trainer.name = "Remi"
	_world.bag.add_money(950)
	_world.clock.restore({"seconds": 3725.0})
	_world.trainer.give_badge(&"badge_2")
	var screen := _open()
	assert_str(_text(screen, "Box/Name")).is_equal("Remi")
	assert_str(_text(screen, "Box/Id")).is_equal("ID No. 56789")
	assert_str(_text(screen, "Box/Money")).is_equal("Money: 950")
	assert_str(_text(screen, "Box/Badges")).is_equal("Badges: 1")
	# An hour, a minute and five seconds: h:mm.
	assert_str(_text(screen, "Box/Time")).is_equal("Time: 1:02")
	assert_str(_text(screen, "Box/Started")).is_equal("Started on 15/3/2026")
	assert_bool((screen.get_node("Box/Started") as Label).visible).is_true()


func test_a_short_id_keeps_its_five_digits() -> void:
	_world.trainer.boy_id = 42
	assert_str(_text(_open(), "Box/Id")).is_equal("ID No. 00042")


func test_card_gives_what_the_card_shows() -> void:
	_world.trainer.boy_id = 123456789
	_world.bag.add_money(70)
	_world.clock.restore({"seconds": 61.0})
	_world.trainer.give_badge(&"badge_1")
	var shown := _open().card()
	assert_str(str(shown["name"])).is_equal("Alex")
	assert_int(int(shown["id"])).is_equal(56789)
	assert_int(int(shown["money"])).is_equal(70)
	assert_int(int(shown["badges"])).is_equal(1)
	assert_int(int(shown["seconds"])).is_equal(61)
	assert_dict(shown["started"]).is_equal({"day": 15, "month": 3, "year": 2026})
	var won: Dictionary = shown["won"]
	assert_array(won.keys()).is_equal(
		[
			&"badge_1",
			&"badge_2",
			&"badge_3",
			&"badge_4",
			&"badge_5",
			&"badge_6",
			&"badge_7",
			&"badge_8"
		]
	)
	assert_array(won.values()).is_equal([true, false, false, false, false, false, false, false])
	assert_object(shown["picture"]).is_null()


func test_a_game_saved_before_the_start_was_kept_writes_no_date() -> void:
	var saved := _world.trainer.state()
	saved.erase("started")
	_world.trainer.restore(saved)
	var screen := _open()
	assert_dict(screen.card()["started"]).is_empty()
	assert_str(_text(screen, "Box/Started")).is_empty()
	assert_bool((screen.get_node("Box/Started") as Label).visible).is_false()


func test_each_badge_of_the_config_has_a_slot_a_won_one_showing_its_picture() -> void:
	_world.trainer.config().badges = ["boulder", "cascade", "thunder"]
	_world.trainer.give_badge(&"cascade")
	_world.trainer.give_badge(&"thunder")
	var screen := _open()
	var boulder := PlaceholderTexture2D.new()
	var cascade := PlaceholderTexture2D.new()
	screen.badge_pictures = {&"boulder": boulder, &"cascade": cascade}
	screen._show()
	var row := screen.get_node("BadgeRow")
	(
		assert_array(row.get_children().map(func(slot: Node) -> String: return slot.name))
		. is_equal(["boulder", "cascade", "thunder"])
	)
	# Boulder not won; thunder won, but with no picture.
	assert_object((row.get_child(0) as TextureRect).texture).is_null()
	assert_object((row.get_child(1) as TextureRect).texture).is_same(cascade)
	assert_object((row.get_child(2) as TextureRect).texture).is_null()


func test_the_player_s_picture_is_the_look_s_card_a_boy_s_or_a_girl_s() -> void:
	var boy := PlaceholderTexture2D.new()
	var girl := PlaceholderTexture2D.new()
	var look := WgPlayerLook.new()
	look.boy = {&"walk": PlaceholderTexture2D.new(), &"card": boy}
	look.girl = {&"walk": PlaceholderTexture2D.new(), &"card": girl}
	_world.player_look.set_look(look)
	var screen := _open()
	assert_object((screen.get_node("Picture") as TextureRect).texture).is_same(boy)
	screen.close()
	_world.trainer.girl = true
	screen = _open()
	assert_object((screen.get_node("Picture") as TextureRect).texture).is_same(girl)
	screen.close()
	# A look without a card: no picture, not the walking sheet.
	look.girl.erase(&"card")
	assert_object(_open().card()["picture"]).is_null()


func test_cancel_closes_it() -> void:
	var screen := _open()
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


# Feature 45: the right button closes the card; the wheel is not its.
func test_the_right_button_closes_the_card() -> void:
	var screen := _open()
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_button(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(screen.is_closed()).is_true()
