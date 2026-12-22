extends GdUnitTestSuite

# The Hall of Fame's scene (feature 49): the team one by one, the
# graveyard, then the champion, as the reference's.

const World := preload("res://tests/support/battle_screen_world.gd")
const SCENE := "res://addons/wildgrass/hall_of_fame/hall_of_fame_screen.tscn"
const HALF := WgHallOfFameScreen.HALF

var _world: World
var _fame: WgHallOfFameService


func before_test() -> void:
	_world = World.new(self)
	_world.screens.register(&"hall_of_fame", SCENE)
	_world.screens.register(&"graveyard", "res://addons/wildgrass/battle/graveyard_screen.tscn")
	_fame = _world.services.hall_of_fame
	_fame.now = func() -> int: return 1_766_400_000
	_world.trainer.boy_id = 123_456_789
	_world.clock.advance(3_930.0)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Flamon called Blaze at level 50, then an Aquamon at 30, registered.
func _enter(more: Array = []) -> WgHallOfFameEntry:
	var blaze := _world.make(&"flamon", [&"tackle"], 50)
	blaze.nickname = "Blaze"
	_world.add_party([blaze, _world.make(&"aquamon", [&"tackle"], 30)] + more)
	return _fame.register()


func _open(args := {}) -> WgHallOfFameScreen:
	return _world.screens.open(&"hall_of_fame", args) as WgHallOfFameScreen


## Moves `screen` on to `seconds` into its phase, a tenth at a time, or
## until the phase ends.
func _run_to(screen: WgHallOfFameScreen, seconds: float) -> void:
	var phase := screen.phase
	while screen.phase == phase and screen.clock < seconds:
		screen.advance(maxf(minf(0.1, seconds - screen.clock), 0.0001))


func _x(screen: WgHallOfFameScreen, path: NodePath) -> float:
	return (screen.get_node(path) as Node2D).position.x


func _box_x(screen: WgHallOfFameScreen, path: NodePath) -> float:
	return (screen.get_node(path) as Control).position.x


func _alpha(screen: WgHallOfFameScreen, path: NodePath) -> float:
	return (screen.get_node(path) as CanvasItem).modulate.a


func _text(screen: WgHallOfFameScreen, path: NodePath) -> String:
	return (screen.get_node(path) as Label).text


func test_with_no_victory_it_closes_at_once() -> void:
	var screen := _open()
	assert_bool(screen.is_closed()).is_true()
	assert_array(_world.fake_audio.played).is_empty()


func test_it_shows_the_last_victory_unless_given_one() -> void:
	var first := _enter()
	var second := _fame.register(&"title_defense")
	assert_object(_open().entry).is_same(second)
	assert_object(_open({"entry": first}).entry).is_same(first)


func test_its_music_is_the_role_a_name_given_or_the_one_playing_kept() -> void:
	_enter()
	_open()
	assert_array(_world.fake_audio.played).is_equal(["play hall_of_fame"])
	_world.fake_audio.played.clear()
	_open({"music": &"victory_road"})
	assert_array(_world.fake_audio.played).is_equal(["music victory_road 1.0"])
	_world.fake_audio.played.clear()
	_open({"music": &"victory_road", "keep_music": true})
	assert_array(_world.fake_audio.played).is_empty()


func test_its_words_say_each_pokemon_and_the_trainer() -> void:
	_enter()
	var screen := _open()
	assert_str(_text(screen, screen.welcome_label)).is_equal("Hall of Fame")
	assert_str(_text(screen, screen.name_label)).is_equal("Blaze")
	assert_str(_text(screen, screen.level_label)).is_equal("Lv. 50")
	assert_str(_text(screen, screen.champion_label)).is_equal(
		"Congratulations on becoming Pokémon League Champion!"
	)
	assert_str(_text(screen, screen.info_name_label)).is_equal("Red")
	assert_str(_text(screen, screen.info_id_label)).is_equal("ID No. 56789")
	assert_str(_text(screen, screen.info_time_label)).is_equal("01:05")
	assert_float(screen.team_length()).is_equal_approx(2.0 + 2 * 5.85, 0.001)
	screen.draw_at(2.0 + WgHallOfFameScreen.EACH)
	assert_str(_text(screen, screen.name_label)).is_equal("Aquamon")
	assert_str(_text(screen, screen.level_label)).is_equal("Lv. 30")


func test_each_pokemon_comes_on_after_two_seconds_of_music_and_leaves() -> void:
	_enter()
	var screen := _open()
	var at := func(seconds: float) -> void: screen.draw_at(2.0 + seconds)
	assert_float(_x(screen, screen.back)).is_equal(368.0)
	assert_float(_x(screen, screen.front)).is_equal(-48.0)
	assert_float(_box_x(screen, screen.welcome_box)).is_equal(-184.0)
	assert_float(_box_x(screen, screen.name_box)).is_equal(320.0)
	assert_float(_alpha(screen, screen.type_front)).is_equal(0.0)
	at.call(0.25)
	assert_float(_x(screen, screen.back)).is_equal_approx(160.0, 0.001)
	at.call(0.61)
	assert_float(_box_x(screen, screen.welcome_box)).is_equal(-82.0)
	at.call(0.81)
	assert_float(_box_x(screen, screen.name_box)).is_equal(218.0)
	assert_float(_alpha(screen, screen.type_front)).is_equal_approx(HALF * 0.55, 0.001)
	assert_float(_alpha(screen, screen.type_echo)).is_equal_approx(HALF * 0.55, 0.001)
	at.call(1.0)
	assert_float(_x(screen, screen.front)).is_equal_approx(15.0, 0.001)
	assert_float(_alpha(screen, screen.type_front)).is_equal_approx(HALF + (1 - HALF) * 0.2, 0.001)
	at.call(1.9)
	assert_float(_x(screen, screen.silhouette)).is_equal_approx(-4.0, 0.001)
	assert_float(_box_x(screen, screen.type_echo)).is_equal_approx(-5.0, 0.001)
	at.call(3.15)
	assert_float(_alpha(screen, screen.type_echo)).is_equal_approx(HALF * 0.5, 0.001)
	assert_float(_box_x(screen, screen.type_echo)).is_equal_approx(-17.5, 0.001)
	at.call(4.65)
	assert_float(_alpha(screen, screen.type_front)).is_equal_approx(0.5, 0.001)
	at.call(5.0)
	assert_float(_x(screen, screen.front)).is_equal_approx(15.0, 0.001)
	assert_float(_x(screen, screen.silhouette)).is_equal_approx(33.6, 0.001)
	at.call(5.26)
	assert_float(_box_x(screen, screen.name_box)).is_equal(237.0)
	at.call(5.46)
	assert_float(_box_x(screen, screen.welcome_box)).is_equal(-101.0)
	assert_int(screen.shown_at(2.0 + 5.84)).is_equal(0)
	assert_int(screen.shown_at(2.0 + 5.86)).is_equal(1)


func test_each_one_s_silhouette_is_its_first_type_s_colour_its_background_tinted() -> void:
	_world.types.find(&"fire").color = Color(0.9, 0.2, 0.1)
	_enter()
	var screen := _open()
	var fill := (screen.get_node(screen.silhouette) as Sprite2D).material as ShaderMaterial
	assert_object(fill.get_shader_parameter(&"fill")).is_equal(Color(0.9, 0.2, 0.1))
	var front := screen.get_node(screen.type_front) as TextureRect
	assert_object(front.self_modulate).is_equal(Color(0.9, 0.2, 0.1))
	assert_object(front.texture).is_not_null()
	var picture := screen.get_node(screen.front) as Sprite2D
	assert_object(picture.texture).is_same(_world.picture)
	assert_object((screen.get_node(screen.back) as Sprite2D).texture).is_same(_world.picture)
	assert_float(picture.offset.y).is_equal(-48.0)


func test_a_flying_one_s_background_has_no_echo() -> void:
	_world.add_party([_world.make(&"birdmon", [&"tackle"], 20)])
	_fame.register()
	var screen := _open()
	screen.draw_at(2.8)
	assert_float(_alpha(screen, screen.type_front)).is_greater(0.0)
	assert_float(_alpha(screen, screen.type_echo)).is_equal(0.0)


func test_its_stars_twinkle_one_after_the_other_from_the_cry() -> void:
	_enter()
	var screen := _open()
	var stars := screen.get_node(screen.stars).get_children()
	assert_int(stars.size()).is_equal(6)
	screen.draw_at(2.0 + 1.4 + 0.05)
	assert_bool((stars[0] as Sprite2D).visible).is_true()
	assert_int((stars[0] as Sprite2D).frame).is_equal(2)
	assert_bool((stars[1] as Sprite2D).visible).is_false()
	screen.draw_at(2.0 + 1.4 + 0.2)
	assert_int((stars[0] as Sprite2D).frame).is_equal(3)
	assert_bool((stars[1] as Sprite2D).visible).is_true()
	screen.draw_at(2.0 + 1.4 + 0.34)
	assert_bool((stars[0] as Sprite2D).visible).is_false()


func test_each_one_s_sound_then_its_cry_an_egg_has_none() -> void:
	var egg := _world.make(&"plainmon", [&"tackle"], 1)
	egg.steps_left = 100
	_enter([egg])
	var screen := _open()
	_world.fake_audio.played.clear()
	_run_to(screen, 2.0 + 1.35)
	assert_array(_world.fake_audio.played).is_equal(["play hall_of_fame_sound"])
	_run_to(screen, screen.team_length())
	(
		assert_array(_world.fake_audio.played)
		. is_equal(
			[
				"play hall_of_fame_sound",
				"cry flamon",
				"play hall_of_fame_sound",
				"cry aquamon",
				"play hall_of_fame_sound",
			]
		)
	)


func test_the_graveyard_comes_between_and_the_scene_waits_for_it() -> void:
	var nuzlocke := _world.services.nuzlocke
	nuzlocke.config().on_flag = "switch_16"
	_world.story.set_flag(&"switch_16")
	nuzlocke.graveyard.assign([_world.make(&"leafmon", [&"tackle"], 9)])
	_enter()
	var screen := _open()
	_run_to(screen, screen.team_length())
	var graveyard := _world.screens.top() as WgGraveyardScreen
	assert_object(graveyard).is_not_null()
	assert_str(str(screen.phase)).is_equal("graveyard")
	assert_bool(screen.visible).is_false()
	var clock := screen.clock
	screen.advance(1.0)
	assert_float(screen.clock).is_equal(clock)
	graveyard.advance(graveyard.length())
	assert_bool(graveyard.is_closed()).is_true()
	assert_str(str(screen.phase)).is_equal("champion")
	assert_bool(screen.visible).is_true()
	assert_float(screen.clock).is_equal(0.0)


func test_with_nobody_buried_the_champion_follows_the_team_at_once() -> void:
	_enter()
	var screen := _open()
	_run_to(screen, screen.team_length())
	assert_str(str(screen.phase)).is_equal("champion")
	assert_bool(screen.visible).is_true()
	assert_object(_world.screens.top()).is_same(screen)
	_run_to(screen, 0.35)
	assert_float((screen.get_node(screen.trainer) as Node2D).position.y).is_equal_approx(3.0, 0.001)


func test_the_champion_drops_in_then_the_words_then_the_team_flies_to_its_places() -> void:
	_enter()
	var screen := _open()
	var team := screen.get_node(screen.team).get_children()
	assert_int(team.size()).is_equal(2)
	screen.draw_champion_at(0.05)
	assert_float(_alpha(screen, screen.ball)).is_equal_approx(0.5, 0.001)
	screen.draw_champion_at(0.35)
	assert_float((screen.get_node(screen.trainer) as Node2D).position.y).is_equal_approx(3.0, 0.001)
	screen.draw_champion_at(0.86)
	assert_float((screen.get_node(screen.champion_box) as Control).position.y).is_equal(-8.0)
	screen.draw_champion_at(1.1)
	assert_float(rad_to_deg((screen.get_node(screen.ball) as Node2D).rotation)).is_equal_approx(
		60.0, 0.001
	)
	screen.draw_champion_at(1.46)
	assert_float((screen.get_node(screen.info_box) as Control).position.y).is_equal(220.0)
	screen.draw_champion_at(2.25)
	assert_float(_alpha(screen, screen.champion_label)).is_equal_approx(0.5, 0.001)
	assert_float(_alpha(screen, screen.info_name_label)).is_equal(0.0)
	screen.draw_champion_at(3.0)
	assert_float(_alpha(screen, screen.info_name_label)).is_equal(1.0)
	assert_float(_alpha(screen, screen.info_time_label)).is_equal(0.0)
	assert_object(screen.from_place(0)).is_equal(Vector2(368, 180))
	assert_object(screen.from_place(1)).is_equal(Vector2(-48, 180))
	var near := Vector2(0.01, 0.01)
	screen.draw_champion_at(4.0)
	assert_vector((team[0] as Node2D).position).is_equal_approx(Vector2(233.5, 180), near)
	screen.draw_champion_at(4.9)
	assert_vector((team[0] as Node2D).position).is_equal_approx(Vector2(99, 180), near)
	assert_vector((team[1] as Node2D).position).is_equal_approx(Vector2(86.5, 180), near)
	assert_float(screen.champion_length()).is_equal_approx(5.6, 0.001)


func test_keys_wait_until_all_is_shown_then_close_it_and_stop_the_music() -> void:
	_enter()
	var screen := _open()
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	# As long into the team's phase as the champion's lasts: still not.
	_run_to(screen, screen.champion_length() + 0.5)
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	_run_to(screen, screen.team_length())
	_run_to(screen, screen.champion_length() - 0.1)
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	_run_to(screen, screen.champion_length())
	_world.fake_audio.played.clear()
	_world.press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_array(_world.fake_audio.played).is_equal(["music  1.0"])


func test_then_twenty_stars_twinkle_again_and_again_each_somewhere_else() -> void:
	_enter()
	var screen := _open()
	screen.star_seed = 7
	var stars := screen.get_node(screen.end_stars).get_children()
	assert_int(stars.size()).is_equal(20)
	var end := screen.champion_length()
	screen.draw_champion_at(end + 0.01)
	var first := stars[0] as Sprite2D
	assert_bool(first.visible).is_true()
	assert_int(first.frame).is_equal(1)
	assert_object(first.position).is_equal(screen.end_star_place(0, 0))
	assert_bool((stars[1] as Sprite2D).visible).is_false()
	screen.draw_champion_at(end + 9.5 / 12.0)
	assert_bool(first.visible).is_false()
	screen.draw_champion_at(end + 10.5 / 12.0)
	assert_bool(first.visible).is_true()
	assert_object(first.position).is_equal(screen.end_star_place(0, 1))
	assert_object(screen.end_star_place(0, 1)).is_equal(screen.end_star_place(0, 1))
	assert_object(screen.end_star_place(0, 1)).is_not_equal(screen.end_star_place(0, 0))
	screen.star_seed = 8
	assert_object(screen.end_star_place(0, 1)).is_not_equal(first.position)
	var place := screen.end_star_place(3, 4)
	assert_bool(place.x >= 0 and place.x < 320 and place.y >= 0 and place.y < 240).is_true()


func test_a_short_id_takes_five_digits_a_third_pokemon_the_row_above() -> void:
	_world.trainer.boy_id = 1_000_042
	_enter([_world.make(&"leafmon", [&"tackle"], 9)])
	var screen := _open()
	assert_str(_text(screen, screen.info_id_label)).is_equal("ID No. 00042")
	assert_object(screen.team_place(2)).is_equal(Vector2(69, 150))
	assert_object(screen.from_place(0)).is_equal(Vector2(-48, 150))


func test_the_champion_s_words_are_the_girl_s_when_she_was_played() -> void:
	_enter()
	assert_str(_open().champion_words()).is_equal("wg.hall_of_fame.champion")
	_world.trainer.girl = true
	_world.trainer.name = "Leaf"
	_fame.register()
	# Words that tell the two apart, as French's do.
	var words := Translation.new()
	words.locale = "fr"
	words.add_message("wg.hall_of_fame.champion", "Maître")
	words.add_message("wg.hall_of_fame.champion_girl", "Maîtresse")
	TranslationServer.add_translation(words)
	var locale := TranslationServer.get_locale()
	TranslationServer.set_locale("fr")
	var screen := _open()
	TranslationServer.set_locale(locale)
	TranslationServer.remove_translation(words)
	assert_str(screen.champion_words()).is_equal("wg.hall_of_fame.champion_girl")
	assert_str(_text(screen, screen.champion_label)).is_equal("Maîtresse")
	assert_str(_text(screen, screen.info_name_label)).is_equal("Leaf")
