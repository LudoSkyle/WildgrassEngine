extends GdUnitTestSuite

# The banner over the map that tells a quest started, finished or failed
# (feature 7): its phases tick by tick, its lines stacked, its look from the
# `quest_banner` config; and what makes it wait for the map to show.

const World := preload("res://tests/support/walking_world.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const TICK := WgQuestBanner.TICK

var _world: World
var _audio: FakeAudio


func before_test() -> void:
	_world = World.new(self)
	_audio = FakeAudio.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.quest_informer.audio = _audio
	_world.screens.register(&"plain", _world.sandbox.scene("plain.tscn", RecordingScreen))
	for id: StringName in [&"bell", &"race"]:
		var quest := WgQuest.new()
		quest.id = id
		quest.name = "The %s" % id
		var objective := WgQuestObjective.new()
		objective.kind = &"custom"
		quest.objectives = [objective]
		_world.quests.register(quest)


func after_test() -> void:
	for screen in _world.screens.stack():
		screen.close()
	_world.root.free()
	_world.cleanup()


func _banner() -> WgQuestBanner:
	var banner := _world.services.quest_informer.banner
	if banner != null:
		banner.set_process(false)
	return banner


## Each line: its picture, its words, the quest's name.
func _line(index: int) -> Array[Control]:
	var line := _banner().get_child(index)
	var parts: Array[Control] = []
	parts.assign(line.get_children())
	return parts


func _ticks(count: int) -> void:
	for _i in count:
		_banner().advance(TICK)


func test_a_line_fades_in_slides_until_the_name_is_centred_stays_then_fades_out() -> void:
	_world.map()
	_world.quests.start(&"bell")
	var parts := _line(0)
	var back := parts[0]
	var words := parts[1] as Label
	var named := parts[2] as Label
	assert_array([words.text, named.text]).is_equal(
		[_world.texts.label("wg.quests.started"), "The bell"]
	)
	var max_x := (_banner().size.x - named.size.x) / 2.0
	var gap := words.size.x + 4
	assert_float(named.position.x).is_equal_approx(-max_x * 2.0, 0.01)
	assert_float(words.position.x).is_equal_approx(-max_x * 2.0 - gap, 0.01)
	assert_float(back.modulate.a).is_equal(0.0)
	_ticks(1)
	assert_float(back.modulate.a).is_equal_approx(1.0 / 30.0, 0.0001)
	_ticks(29)
	assert_float(back.modulate.a).is_equal(1.0)
	assert_float(named.position.x).is_equal_approx(-max_x * 2.0, 0.01)
	_ticks(1)
	assert_float(named.position.x).is_equal_approx(-max_x * 2.0 + max_x * 0.1, 0.01)
	_ticks(29)
	assert_float(named.position.x).is_equal_approx(max_x, 0.01)
	assert_float(words.position.x).is_equal_approx(max_x - gap, 0.01)
	_ticks(90)
	assert_array([back.modulate.a, words.modulate.a, named.modulate.a]).is_equal([1.0, 1.0, 1.0])
	# As the reference counts: tick 150 still whole, then down to nothing on
	# tick 180, gone once it is.
	_ticks(1)
	assert_float(named.modulate.a).is_equal(1.0)
	_ticks(1)
	assert_float(named.modulate.a).is_equal_approx(29.0 / 30.0, 0.0001)
	_ticks(28)
	assert_float(back.modulate.a).is_equal_approx(1.0 / 30.0, 0.0001)
	assert_bool(_banner().is_showing()).is_true()
	_ticks(1)
	assert_array([back.modulate.a, words.modulate.a, named.modulate.a]).is_equal([0.0, 0.0, 0.0])
	assert_bool(_banner().is_showing()).is_false()
	assert_array(_audio.played).is_equal(["quest_progression"])


func test_a_line_shown_while_another_shows_stands_below_and_they_go_together() -> void:
	_world.map()
	_world.quests.start(&"bell")
	_ticks(100)
	_world.quests.add(&"bell", 0)
	assert_int(_banner().get_child_count()).is_equal(2)
	var first := _banner().get_child(0) as Control
	var second := _banner().get_child(1) as Control
	assert_array([first.position.y, second.position.y]).is_equal([34.0, 58.0])
	assert_str((_line(1)[1] as Label).text).is_equal(_world.texts.label("wg.quests.finished"))
	assert_str((_line(1)[2] as Label).text).is_equal("The bell")
	_ticks(81)
	assert_bool(_banner().is_showing()).is_true()
	_ticks(100)
	assert_bool(_banner().is_showing()).is_false()
	await get_tree().process_frame
	assert_int(_banner().get_child_count()).is_equal(0)
	# The sound for the first of a burst only.
	assert_array(_audio.played).is_equal(["quest_progression"])
	_world.quests.start(&"race")
	assert_float((_banner().get_child(0) as Control).position.y).is_equal(34.0)
	assert_array(_audio.played).is_equal(["quest_progression", "quest_progression"])


func test_its_look_comes_from_its_config() -> void:
	(
		_world
		. sandbox
		. write_json(
			"config/quest_banner.json",
			{
				"colors": {"failed": "#ff0000", "bogus": "#000000", "started": "nope"},
				"shadows": {"failed": "#00ff00"},
				"name_color": "#0000ff",
				"name_shadow": "#101010",
				"top": 10,
				"spacing": 0,
				"gap": 6,
				"text_top": 5,
				"font_size": 20,
				"sound": "",
			}
		)
	)
	_world.map()
	_world.quests.start(&"bell")
	_world.quests.fail(&"bell")
	var words := _line(1)[1] as Label
	var named := _line(1)[2] as Label
	assert_that(words.get_theme_color(&"font_color")).is_equal(Color("#ff0000"))
	assert_that(words.get_theme_color(&"font_shadow_color")).is_equal(Color("#00ff00"))
	assert_that(named.get_theme_color(&"font_color")).is_equal(Color("#0000ff"))
	assert_that(named.get_theme_color(&"font_shadow_color")).is_equal(Color("#101010"))
	assert_int(named.get_theme_constant(&"shadow_offset_x")).is_equal(1)
	assert_int(named.get_theme_font_size(&"font_size")).is_equal(20)
	assert_float(named.position.y).is_equal(5.0)
	# The started line: no colour of its own, white and no shadow.
	var started := _line(0)[1] as Label
	assert_that(started.get_theme_color(&"font_color")).is_equal(Color.WHITE)
	assert_bool(started.has_theme_color_override(&"font_shadow_color")).is_false()
	# A spacing below 1 is 24.
	(
		assert_array(
			[
				(_line(0)[0].get_parent() as Control).position.y,
				(_line(1)[0].get_parent() as Control).position.y
			]
		)
		. is_equal([10.0, 34.0])
	)
	var max_x := (_banner().size.x - named.size.x) / 2.0
	assert_float(words.position.x).is_equal_approx(-max_x * 2.0 - words.size.x - 6, 0.01)
	assert_array(_audio.played).is_empty()
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return "json" in line))
		. is_equal(
			[
				"WARN quest_banner.json: colors: no state 'bogus'; left out",
				"WARN quest_banner.json: colors: 'nope' is not a colour; left out",
				"WARN quest_banner.json: spacing must be 1 or more, got 0; using 24",
			]
		)
	)


func test_its_picture_stands_behind_each_line() -> void:
	var image := Image.create(200, 20, false, Image.FORMAT_RGBA8)
	image.save_png(_world.sandbox.root + "quest_bg.png")
	_world.sandbox.write_json(
		"config/quest_banner.json", {"background": _world.sandbox.root + "quest_bg.png"}
	)
	_world.map()
	_world.quests.start(&"bell")
	var back := _line(0)[0] as TextureRect
	assert_object(back).is_not_null()
	assert_vector(back.texture.get_size()).is_equal(Vector2(200, 20))


func test_nothing_shows_but_over_the_map_and_what_waited_shows_once_it_does() -> void:
	var informer := _world.services.quest_informer
	_world.quests.start(&"bell")
	assert_int(informer.waiting()).is_equal(1)
	assert_object(_banner()).is_null()
	_world.map()
	_world.maps.is_changing = true
	_world.maps.map_changed.emit(_world.maps.current)
	assert_int(informer.waiting()).is_equal(1)
	_world.maps.is_changing = false
	var screen := _world.screens.open(&"plain")
	_world.quests.start(&"race")
	_world.maps.map_changed.emit(_world.maps.current)
	assert_int(informer.waiting()).is_equal(2)
	screen.close()
	assert_int(informer.waiting()).is_equal(0)
	assert_int(_banner().get_child_count()).is_equal(2)
	assert_str((_line(1)[2] as Label).text).is_equal("The race")
	# Under every screen.
	assert_int(_banner().get_index()).is_equal(0)


func test_what_waited_shows_as_the_map_shows() -> void:
	_world.quests.start(&"bell")
	_world.map()
	_world.maps.map_changed.emit(_world.maps.current)
	assert_int(_world.services.quest_informer.waiting()).is_equal(0)
	assert_bool(_banner().is_showing()).is_true()


func test_what_waits_shows_when_asked_once_the_map_shows() -> void:
	var informer := _world.services.quest_informer
	_world.map()
	_world.maps.is_changing = true
	_world.quests.start(&"bell")
	_world.quests.check_up()
	assert_int(informer.waiting()).is_equal(1)
	_world.maps.is_changing = false
	_world.quests.check_up()
	assert_int(informer.waiting()).is_equal(0)
	assert_bool(_banner().is_showing()).is_true()


func test_a_message_does_not_make_it_wait() -> void:
	_world.map()
	_world.screens.open(&"message_box")
	_world.quests.start(&"bell")
	assert_int(_world.services.quest_informer.waiting()).is_equal(0)
	assert_bool(_banner().is_showing()).is_true()


func test_back_to_the_title_what_waited_is_forgotten() -> void:
	var informer := _world.services.quest_informer
	_world.quests.start(&"bell")
	_world.maps.clear()
	assert_int(informer.waiting()).is_equal(0)
	_world.map()
	_world.maps.map_changed.emit(_world.maps.current)
	assert_object(_banner()).is_null()


func test_a_scene_that_is_no_banner_is_logged_and_nothing_waits() -> void:
	_world.screens.register(&"quest_banner", _world.sandbox.scene("odd.tscn"))
	_world.map()
	_world.quests.start(&"bell")
	assert_object(_banner()).is_null()
	assert_int(_world.services.quest_informer.waiting()).is_equal(0)
	assert_array(_world.logged).is_equal(
		["ERROR quest_banner: no WgQuestBanner at '%sodd.tscn'" % _world.sandbox.root]
	)


## The audio service, its sounds recorded instead of played.
class FakeAudio:
	extends WgAudioService
	var played: Array[String] = []

	func play(role: StringName) -> void:
		played.append(String(role))


func _window_style() -> void:
	_world.sandbox.write_json("config/quest_banner.json", {"style": "window"})


func test_a_window_slides_down_at_the_top_stays_then_slides_up() -> void:
	_window_style()
	_world.map()
	_world.quests.start(&"bell")
	var window := _banner().get_child(0) as Control
	var words := window.get_node("Words") as Label
	var named := window.get_node("Name") as Label
	assert_array([words.text, named.text]).is_equal(
		[_world.texts.label("wg.quests.window_started"), "The bell"]
	)
	# Its rows centred, the widest 16 pixels from each side, 160 at least.
	var width := maxf(160.0, maxf(words.size.x, named.size.x) + 32.0)
	assert_vector(window.size).is_equal(Vector2(width, 40))
	assert_float(window.position.x).is_equal(roundf((_banner().size.x - width) / 2.0))
	(
		assert_array([words.position, named.position])
		. is_equal(
			[
				Vector2(roundf((width - words.size.x) / 2.0), 7),
				Vector2(roundf((width - named.size.x) / 2.0), 23),
			]
		)
	)
	assert_float(window.position.y).is_equal(-40.0)
	_ticks(15)
	assert_float(window.position.y).is_equal(-18.0)
	_ticks(15)
	assert_float(window.position.y).is_equal(4.0)
	_ticks(120)
	assert_float(window.position.y).is_equal(4.0)
	_ticks(15)
	assert_float(window.position.y).is_equal(-18.0)
	assert_bool(_banner().is_showing()).is_true()
	_ticks(15)
	assert_bool(_banner().is_showing()).is_false()
	assert_int(_banner().get_child_count()).is_equal(0)
	assert_array(_audio.played).is_equal(["quest_progression"])


func test_windows_come_one_after_another_each_with_its_sound() -> void:
	_window_style()
	_world.map()
	_world.quests.start(&"bell")
	_world.quests.start(&"race")
	assert_int(_banner().get_child_count()).is_equal(1)
	_ticks(180)
	assert_int(_banner().get_child_count()).is_equal(1)
	var window := _banner().get_child(0) as Control
	assert_str((window.get_node("Words") as Label).text).is_equal(
		_world.texts.label("wg.quests.window_started")
	)
	assert_str((window.get_node("Name") as Label).text).is_equal("The race")
	assert_float(window.position.y).is_equal(-40.0)
	assert_array(_audio.played).is_equal(["quest_progression", "quest_progression"])
	_ticks(180)
	assert_bool(_banner().is_showing()).is_false()


func test_a_window_stops_below_the_place_s_banner_while_it_shows() -> void:
	_window_style()
	_world.map()
	var place := (
		(load("res://addons/wildgrass/maps/location_banner.tscn") as PackedScene).instantiate()
		as WgLocationBanner
	)
	place.set_process(false)
	_world.root.add_child(place)
	_world.zones.banner = place
	place.show_zone("Route 1", &"")
	var box := place.get_node("Panel") as Control
	assert_float(place.rest_bottom()).is_equal(place.margin + box.size.y)
	_world.quests.start(&"bell")
	_ticks(30)
	var window := _banner().get_child(0) as Control
	assert_float(window.position.y).is_equal(roundf(place.rest_bottom() + 2.0))
	# Once it has gone, the next stops at the top.
	place.advance(10.0)
	place.advance(10.0)
	place.advance(10.0)
	assert_bool(place.is_showing()).is_false()
	_world.quests.start(&"race")
	_ticks(150)
	_ticks(30)
	assert_float((_banner().get_child(0) as Control).position.y).is_equal(4.0)


func test_a_style_it_does_not_know_is_lines() -> void:
	_world.sandbox.write_json("config/quest_banner.json", {"style": "scroll"})
	_world.map()
	_world.quests.start(&"bell")
	assert_str((_line(0)[1] as Label).text).is_equal(_world.texts.label("wg.quests.started"))
	assert_str(_banner().settings().style).is_equal("lines")
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return "quest_banner.json" in line)
		)
		. is_equal(["WARN quest_banner.json: style: no style 'scroll'; using lines"])
	)
