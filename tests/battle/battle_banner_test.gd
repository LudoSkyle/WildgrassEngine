extends GdUnitTestSuite

# The banners of an ability or a held item on the battle screen (feature 33,
# step 6a): the Pokémon's name over the ability's or item's, by its bar,
# with the reference's timings and the `ability` sound; the battle goes on
# under it.

const T := preload("res://tests/support/tile_builder.gd")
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


func _banner(screen: WgBattleScreen, side: int, item := false) -> Control:
	return screen.get_node((screen.item_banners if item else screen.banners)[side]) as Control


func _text(screen: WgBattleScreen, side: int, item := false) -> String:
	return (_banner(screen, side, item).get_node(^"Text") as Label).text


## Flamon's name a key the language read names "Flamèche".
func _french_flamon() -> Translation:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("species.flamon.name", "Flamèche")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.species.find(&"flamon").name = "species.flamon.name"
	return french


func test_the_bars_and_banners_name_a_species_in_the_language_read_a_nickname_as_typed() -> void:
	var french := _french_flamon()
	_world.add_party([_world.make(&"flamon", [&"tackle"], 50, {"ability": &"intimidate"})])
	_world.party.at(0).nickname = "Flamon"
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var names: Array[String] = []
	for side in 2:
		var bar := screen.get_node(screen.bars[side]) as WgBattleBar
		bar.battler = battle.sides[side][0]
		bar.refresh()
		names.append((bar.get_node(bar.name_label) as Label).text)
		Banner.show(screen, _event(screen, &"ability", side, &"intimidate"))
		names.append(_text(screen, side))
	TranslationServer.set_locale("en")
	TranslationServer.remove_translation(french)
	assert_array(names).is_equal(
		["Flamon", "Flamon\nIntimidate", "Flamèche", "Flamèche\nIntimidate"]
	)


func test_hidden_until_shown() -> void:
	var screen := _screen()
	for side in 2:
		assert_bool(_banner(screen, side).visible).is_false()
		assert_bool(_banner(screen, side, true).visible).is_false()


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
	assert_str(_text(screen, 0, true)).is_equal("Plainmon\nPotion")
	assert_bool(_banner(screen, 0, true).visible).is_true()
	assert_bool(_banner(screen, 0).visible).is_false()
	Banner.show(screen, _event(screen, &"ability", 1, &"pressure"))
	assert_str(_text(screen, 1)).is_equal("Flamon\npressure")


func test_shown_again_while_up_it_stays_its_full_time_again() -> void:
	var screen := _screen()
	var banner := _banner(screen, 0)
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	_run(screen, 1.0)
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	_run(screen, 1.3)
	assert_bool(banner.visible).is_true()
	_run(screen, 0.15)
	assert_bool(banner.visible).is_false()


func test_an_item_s_banner_over_the_ability_s_each_its_own_time() -> void:
	var screen := _screen()
	var ability := _banner(screen, 0)
	var item := _banner(screen, 0, true)
	# The item's under the ability's in the scene: shown last, it comes over.
	screen.move_child(item, ability.get_index())
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	assert_int(ability.get_index()).is_greater(item.get_index())
	_run(screen, 1.0)
	Banner.show(screen, _event(screen, &"item", 0, &"potion"))
	_run(screen, 0.1)
	assert_array([ability.visible, item.visible]).is_equal([true, true])
	assert_int(item.get_index()).is_greater(ability.get_index())
	assert_array([_text(screen, 0), _text(screen, 0, true)]).is_equal(
		["Plainmon\nIntimidate", "Plainmon\nPotion"]
	)
	_run(screen, 0.35)
	assert_array([ability.visible, item.visible]).is_equal([false, true])
	# The ability's again while the item's is up: over it.
	Banner.show(screen, _event(screen, &"ability", 0, &"intimidate"))
	assert_int(ability.get_index()).is_greater(item.get_index())
	_run(screen, 1.0)
	assert_array([ability.visible, item.visible]).is_equal([true, false])


## The battle screen of a double of a plainmon and an aquamon against a
## flamon and a birdmon, played to the menu.
func _double() -> WgBattleScreen:
	_world.add_party(
		[_world.make(&"plainmon", [&"tackle"], 50), _world.make(&"aquamon", [&"tackle"], 50)]
	)
	var battle := _world.battle(
		_world.party.all(),
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"birdmon", [&"tackle"], 5)]
	)
	battle.setup.double = true
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	screen.run()
	for _step in 2000:
		if screen.phase == &"menu":
			break
		screen.advance(0.05)
	assert_str(screen.phase).is_equal(&"menu")
	return screen


func test_in_a_double_each_place_shows_its_own_the_player_s_from_the_left() -> void:
	var screen := _double()
	Banner.show(screen, _event_of(&"ability", screen.battle.sides[0][1], &"intimidate"))
	Banner.show(screen, _event_of(&"item", screen.battle.sides[1][0], &"potion"))
	var own := screen.get_node(screen.banners[2]) as Control
	var foe := screen.get_node(screen.item_banners[1]) as Control
	assert_float(own.position.x).is_equal(-own.size.x)
	assert_float(foe.position.x).is_equal(screen.size.x)
	assert_str((own.get_node(^"Text") as Label).text).is_equal("Aquamon\nIntimidate")
	assert_str((foe.get_node(^"Text") as Label).text).is_equal("Flamon\nPotion")
	_run(screen, 0.1)
	assert_array([own.position, foe.position]).is_equal(
		[screen.double_banners[2], screen.double_banners[1]]
	)
	for slot: int in [0, 3]:
		assert_bool((screen.get_node(screen.banners[slot]) as Control).visible).is_false()
		assert_bool((screen.get_node(screen.item_banners[slot]) as Control).visible).is_false()
	assert_bool((screen.get_node(screen.banners[1]) as Control).visible).is_false()
	assert_bool((screen.get_node(screen.item_banners[2]) as Control).visible).is_false()
	# Each item banner at its place too.
	var places := []
	for slot in 4:
		places.append((screen.get_node(screen.item_banners[slot]) as Control).position)
	assert_array(places).is_equal(screen.double_banners)
	_run(screen, 1.4)
	assert_bool(own.visible).is_false()
	assert_float(own.position.x).is_equal(-own.size.x)


func test_a_place_without_its_banner_only_sounds() -> void:
	var screen := _double()
	screen.banners.resize(2)
	screen.item_banners.resize(2)
	Banner.show(screen, _event_of(&"ability", screen.battle.sides[0][1], &"intimidate"))
	Banner.show(screen, _event_of(&"item", screen.battle.sides[0][1], &"potion"))
	assert_array(_world.fake_audio.played.slice(-2)).is_equal(["play ability", "play ability"])
	assert_bool((screen.get_node(^"OwnBanner2") as Control).visible).is_false()
	assert_bool((screen.get_node(^"OwnItemBanner2") as Control).visible).is_false()
	# A place's node that is no banner, or none: no banner either.
	screen.banners.assign([^"OwnBanner", ^"FoeBanner", ^"Ball", ^"None"])
	screen.double_banners.resize(2)
	Banner.setup(screen)
	Banner.show(screen, _event_of(&"ability", screen.battle.sides[0][1], &"intimidate"))
	assert_array(_world.fake_audio.played.slice(-2)).is_equal(["play ability", "play ability"])
	assert_bool((screen.get_node(^"OwnBanner") as Control).visible).is_false()


func test_it_comes_from_the_edge_nearer_its_middle_the_engine_s_smoothly() -> void:
	var screen := _screen()
	var banner := _banner(screen, 1)
	# Its left edge left of the middle, its middle right of it.
	banner.position.x = 101.0
	Banner.show(screen, _event(screen, &"ability", 1, &"intimidate"))
	assert_float(banner.position.x).is_equal(screen.size.x)
	screen.advance(0.025)
	assert_float(banner.position.x).is_equal_approx(
		screen.size.x - (screen.size.x - 101.0) / 4.0, 0.001
	)


func _event_of(kind: StringName, battler: WgBattler, what: StringName) -> WgBattleEvent:
	var event := WgBattleEvent.of(kind, battler)
	event.what = what
	return event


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


func test_a_battle_played_takes_the_place_under_the_player_unless_one_is_given() -> void:
	_world.map({Vector2i(1, 1): T.GRASS})
	_world.maps.traveller = _world.walker(Vector2i(1, 1))
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_str(String(battle.setup.place)).is_equal("grass")
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var given := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	given.setup.place = &"cave"
	assert_str(await _world.play(given)).is_equal("won")
	assert_str(String(given.setup.place)).is_equal("cave")


func test_a_battle_played_on_a_map_in_the_rain_starts_in_the_rain_unsaid() -> void:
	var map := WgMap.new()
	map.outside = true
	var rain := WgWeather.new()
	rain.id = &"downpour"
	rain.category = &"rain"
	_world.weather.register(rain)
	map.weather = &"downpour"
	_world.maps.current = map
	_world.add_party([_world.make(&"plainmon", [&"sunny_day", &"tackle"], 100)])
	# Sunny Day, then Tackle.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_str(await _world.play(battle)).is_equal("won")
	assert_str(String(battle.setup.weather)).is_equal("rain")
	assert_array(_world.heard).not_contains(["It started to rain!"])
	assert_str(battle.weather.name if battle.weather != null else &"").is_equal("sunny")
	# The map keeps its own weather after the battle, and the weather on.
	assert_str(map.weather).is_equal("downpour")
	assert_str(_world.weather.current).is_equal("none")
	assert_str(_world.weather.weather().id).is_equal("downpour")
	_world.maps.current = null
	map.free()
