extends GdUnitTestSuite

# The banners of an ability or a held item on the battle screen (feature 33,
# step 6a): the Pokémon's name over the ability's or item's, by its bar,
# with the reference's timings and the `ability` sound; the battle goes on
# under it.

const World := preload("res://tests/support/battle_screen_world.gd")
const Banner := preload("res://addons/wildgrass/battle/battle_screen_banner.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var intimidate := WgAbility.new()
	intimidate.id = &"intimidate"
	intimidate.name = "Intimidate"
	_world.abilities.register(intimidate)
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.name = "Potion"
	_world.items.register(potion)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The battle screen open on a battle of a plainmon against a flamon.
func _screen() -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50, {"ability": &"intimidate"})])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


func _event(screen: WgBattleScreen, kind: StringName, side: int, what: StringName) -> WgBattleEvent:
	var event := WgBattleEvent.of(kind, screen.battle.sides[side][0])
	event.what = what
	return event


func _banner(screen: WgBattleScreen, side: int) -> Control:
	return screen.get_node(screen.banners[side]) as Control


func _text(screen: WgBattleScreen, side: int) -> String:
	return (_banner(screen, side).get_node(^"Text") as Label).text


func test_hidden_until_shown() -> void:
	var screen := _screen()
	for side in 2:
		assert_bool(_banner(screen, side).visible).is_false()


func test_an_ability_slides_in_stays_and_slides_out_with_its_sound() -> void:
	var screen := _screen()
	var banner := _banner(screen, 0)
	var rest := banner.position.x
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	assert_array(_world.fake_audio.played).is_equal(["play ability"])
	assert_bool(banner.visible).is_true()
	assert_str(_text(screen, 0)).is_equal("Plainmon\nIntimidate")
	# The player's slides in from the right.
	assert_float(banner.position.x).is_equal(screen.size.x)
	screen.advance(0.05)
	assert_float(banner.position.x).is_equal_approx((screen.size.x + rest) / 2.0, 0.01)
	screen.advance(0.05)
	assert_float(banner.position.x).is_equal_approx(rest, 0.01)
	screen.advance(1.15)
	assert_bool(banner.visible).is_true()
	assert_float(banner.position.x).is_equal_approx(rest, 0.01)
	# It slides out the way it came.
	screen.advance(0.1)
	assert_bool(banner.visible).is_true()
	assert_float(banner.position.x).is_equal_approx((screen.size.x + rest) / 2.0, 0.01)
	screen.advance(0.1)
	assert_bool(banner.visible).is_false()
	assert_float(banner.position.x).is_equal_approx(screen.size.x, 0.01)
	# Shown again, from its place.
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	screen.advance(0.1)
	assert_float(banner.position.x).is_equal_approx(rest, 0.01)


func test_a_foe_s_slides_in_from_the_left() -> void:
	var screen := _screen()
	var banner := _banner(screen, 1)
	Banner.show(screen, _event(screen, &"ability", 1, &"intimidate"))
	assert_float(banner.position.x).is_equal(-banner.size.x)
	assert_str(_text(screen, 1)).is_equal("Flamon\nIntimidate")
	assert_bool(_banner(screen, 0).visible).is_false()


func test_an_item_s_names_the_item_an_unknown_ability_its_symbol() -> void:
	var screen := _screen()
	Banner.show(screen, _event(screen, &"item", 0, &"potion"))
	assert_str(_text(screen, 0)).is_equal("Plainmon\nPotion")
	Banner.show(screen, _event(screen, &"ability", 1, &"pressure"))
	assert_str(_text(screen, 1)).is_equal("Flamon\npressure")


func test_shown_again_while_up_it_stays_its_full_time_again() -> void:
	var screen := _screen()
	var banner := _banner(screen, 0)
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	_run(screen, 1.0)
	Banner.show(screen, _event(screen, &"item", 0, &"potion"))
	_run(screen, 1.3)
	assert_bool(banner.visible).is_true()
	_run(screen, 0.15)
	assert_bool(banner.visible).is_false()


## `seconds` on the screen's clock, a 20th at a time.
func _run(screen: WgBattleScreen, seconds: float) -> void:
	for _step in roundi(seconds * 20.0):
		screen.advance(0.05)


func test_intimidate_in_a_battle_played_shows_its_banner_and_the_battle_goes_on() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100, {"ability": &"intimidate"})])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	var played: Array = _world.fake_audio.played
	assert_int(played.find("play ability")).is_greater(played.find("play ball_open"))
	assert_int(played.find("play stat_fall")).is_greater(played.find("play ability"))
	assert_array(_world.heard.slice(0, 3)).is_equal(
		["A wild Flamon appeared!", "Go! Plainmon!", "The wild Flamon's Attack fell!"]
	)


func test_a_battle_played_on_a_map_in_the_rain_starts_in_the_rain_unsaid() -> void:
	var map := WgMap.new()
	map.outside = true
	var rain := WgWeather.new()
	rain.id = &"downpour"
	rain.category = &"rain"
	_world.weather.register(rain)
	map.weather = &"downpour"
	_world.maps.current = map
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_str(String(battle.setup.weather)).is_equal("rain")
	assert_array(_world.heard).not_contains(["It started to rain!"])
	_world.maps.current = null
	map.free()
