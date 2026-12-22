extends GdUnitTestSuite

# The credits (feature 11): the reference's credits scene, read from the
# `credits` config.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The credits with `given` as their config's fields, the others as
## before, not moving by themselves.
func _open(given: Dictionary) -> WgCreditsScreen:
	var settings := _world.config.get_config(&"credits") as WgCreditsConfig
	for field: String in given:
		if field == "leaders":
			settings.leaders.assign(given[field])
		else:
			settings.set(field, given[field])
	var screen := _world.screens.open(&"credits") as WgCreditsScreen
	screen.set_process(false)
	return screen


func _splash_path() -> String:
	var path := _world.sandbox.root + "splash.png"
	Image.create(40, 20, false, Image.FORMAT_RGBA8).save_png(path)
	return path


func _press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return _world.screens.handle_input(event)


func _click() -> bool:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	return _world.screens.handle_input(click)


## The texts of `holder`'s labels, in order.
func _texts(holder: Node) -> Array[String]:
	var shown: Array[String] = []
	for label: Label in holder.find_children("*", "Label", true, false):
		shown.append(label.text)
	return shown


func test_a_line_s_hashes_make_its_title_and_two_bars_its_two_columns() -> void:
	var lines := WgCreditsScreen.parse(
		(
			"# Team\n## Art\n### Maps\n#### More\n  A name  \n\n"
			+ "Left || Right\nOne || Two || Three\n#a# b\n#alone\n#closing"
		)
	)
	var line := WgCreditsScreen.Kind.LINE
	(
		assert_array(lines)
		. is_equal(
			[
				[1, "Team"],
				[2, "Art"],
				[3, "Maps"],
				[3, "More"],
				[line, "A name"],
				[line, ""],
				[line, "Left", "Right"],
				[line, "One", "Three"],
				[2, "b"],
				[1, ""],
				[line, "#closing"],
			]
		)
	)
	# A last line break adds no line; nothing, no line.
	assert_int(WgCreditsScreen.parse("a\nb\n").size()).is_equal(2)
	assert_array(WgCreditsScreen.parse("")).is_empty()
	# A bar at an end, as the reference's split: the same text in both.
	assert_array(WgCreditsScreen.parse("Alone || ")).is_equal([[line, "Alone ||", "Alone ||"]])


func test_the_splash_zooms_in_and_fades_in_stays_then_leaves_after_a_quarter_second() -> void:
	var screen := _open({"splash": _splash_path(), "text": "Thanks"})
	var image := screen.get_node(screen.splash) as TextureRect
	assert_object(image.texture).is_not_null()
	assert_vector(image.size).is_equal(Vector2(40, 20))
	assert_vector(image.position).is_equal(((screen.view_size() - Vector2(40, 20)) / 2.0).floor())
	assert_float(screen.splash_length()).is_equal_approx(2.0, 0.0001)
	assert_float(screen.names_start()).is_equal_approx(2.25, 0.0001)
	var seen: Array[Array] = []
	# A quarter second in, it starts.
	for step: float in [0.0, 0.25, 0.125, 0.125, 1.5, 0.125, 0.125]:
		screen.advance(step)
		seen.append(
			[image.visible, snappedf(image.scale.x, 0.01), snappedf(image.modulate.a, 0.01)]
		)
	(
		assert_array(seen)
		. is_equal(
			[
				[false, 3.0, 0.0],
				[false, 3.0, 0.0],
				[true, 2.0, 0.5],
				[true, 1.0, 1.0],
				[true, 1.0, 1.0],
				[true, 2.0, 0.5],
				[false, 3.0, 0.0],
			]
		)
	)


func test_the_chief_then_the_leaders_two_by_two_show_two_seconds_each_in_the_middle() -> void:
	var leaders := [
		{"title": "Art", "name": "Ann"},
		{"title": "Maps", "name": "Bob"},
		{"title": "Music", "name": "Cid"},
	]
	var screen := _open(
		{
			"chief_title": "Chief",
			"chief_name": "Dee",
			"leaders": leaders,
			"line_height": 12,
			"leader_spacing": 40,
			"text": "Thanks",
		}
	)
	assert_int(screen.groups.size()).is_equal(3)
	assert_array(_texts(screen.groups[0])).is_equal(["Chief", "Dee"])
	assert_array(_texts(screen.groups[1])).is_equal(["Art", "Ann", "Maps", "Bob"])
	assert_array(_texts(screen.groups[2])).is_equal(["Music", "Cid"])
	var middle := floorf(screen.view_size().y / 2.0)
	var tops: Array[float] = []
	for label: Label in screen.groups[1].get_children():
		tops.append(label.position.y)
	assert_array(tops).is_equal([middle - 52, middle - 40, middle + 28, middle + 40])
	var chief := screen.groups[0].get_children()
	assert_float((chief[0] as Label).position.y).is_equal(middle - 12)
	assert_float((chief[1] as Label).position.y).is_equal(middle)
	# Titles as the first title's lines, names as the text's.
	var title_1 := screen.get_node(screen.templates[1]) as Label
	assert_object((chief[0] as Label).get_theme_color(&"font_color")).is_equal(
		title_1.get_theme_color(&"font_color")
	)
	# No splash: the names start after a quarter second; each waits 0.1,
	# shows 2, waits 0.15; no wait after the leaders.
	assert_float(screen.names_start()).is_equal_approx(0.25, 0.0001)
	assert_float(screen.scroll_start()).is_equal_approx(0.25 + 3 * 2.25, 0.0001)
	var shown: Array[Array] = []
	for at: float in [0.3, 0.36, 2.34, 2.36, 2.59, 2.61, 4.59, 4.61, 4.86, 6.86]:
		screen.draw_at(at)
		shown.append(screen.groups.map(func(group: Control) -> bool: return group.visible))
	(
		assert_array(shown)
		. is_equal(
			[
				[false, false, false],
				[true, false, false],
				[true, false, false],
				[false, false, false],
				[false, false, false],
				[false, true, false],
				[false, true, false],
				[false, false, false],
				[false, false, true],
				[false, false, false],
			]
		)
	)


func test_the_text_scrolls_up_whole_pixels_until_its_last_line_has_left_then_it_closes() -> void:
	var screen := _open({"text": "# Team\nAnn\nLeft || Right", "line_height": 10, "speed": 20.0})
	var height := screen.view_size().y
	# No leaders: a tenth of a second after the quarter.
	assert_float(screen.scroll_start()).is_equal_approx(0.35, 0.0001)
	assert_float(screen.scroll_length()).is_equal(30 + height)
	assert_float(screen.scroll_seconds()).is_equal_approx((30 + height) / 20.0, 0.0001)
	var holder := screen.get_node(screen.scroll) as Control
	var labels := holder.get_children()
	assert_int(labels.size()).is_equal(4)
	assert_array(_texts(holder)).is_equal(["Team", "Ann", "Left", "Right"])
	assert_float((labels[0] as Label).position.y).is_equal(height)
	assert_float((labels[1] as Label).position.y).is_equal(height + 10)
	var half := screen.view_size().x / 2.0
	var left := labels[2] as Label
	var right := labels[3] as Label
	assert_float(left.position.x + left.size.x).is_equal(half - 10)
	assert_int(left.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_RIGHT)
	assert_float(right.position.x).is_equal(half + 10)
	assert_int(right.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_LEFT)
	assert_int((labels[1] as Label).horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	var title_1 := screen.get_node(screen.templates[1]) as Label
	assert_object((labels[0] as Label).get_theme_color(&"font_color")).is_equal(
		title_1.get_theme_color(&"font_color")
	)
	# Every template stays hidden.
	for template: NodePath in screen.templates:
		assert_bool((screen.get_node(template) as Label).visible).is_false()
	screen.advance(0.35)
	assert_float(holder.position.y).is_equal(0.0)
	screen.advance(0.06)
	assert_float(holder.position.y).is_equal(-1.0)
	screen.advance(0.03)
	assert_float(holder.position.y).is_equal(-1.0)
	screen.advance(screen.scroll_seconds() - 0.1)
	assert_bool(screen.is_closed()).is_false()
	screen.advance(0.02)
	assert_float(holder.position.y).is_equal(-(30 + height))
	assert_bool(screen.is_closed()).is_true()


func test_confirm_or_a_click_closes_it_before_the_text_scrolls_not_after() -> void:
	var screen := _open({"chief_name": "Dee", "text": "Thanks"})
	screen.advance(1.0)
	assert_bool(_press("ui_down")).is_true()
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_press("ui_accept")).is_true()
	assert_bool(screen.is_closed()).is_true()
	var clicked := _open({"text": "Thanks"})
	assert_bool(_click()).is_true()
	assert_bool(clicked.is_closed()).is_true()
	var late := _open({"text": "Thanks"})
	late.advance(late.scroll_start())
	assert_bool(_press("ui_accept")).is_true()
	assert_bool(_click()).is_true()
	assert_bool(late.is_closed()).is_false()


func test_opened_to_be_left_confirm_cancel_or_a_click_closes_it_at_any_time() -> void:
	(_world.config.get_config(&"credits") as WgCreditsConfig).text = "One\nTwo"
	for leave: Callable in [_press.bind("ui_accept"), _press.bind("ui_cancel"), _click]:
		var screen := _world.screens.open(&"credits", {"can_leave": true}) as WgCreditsScreen
		screen.set_process(false)
		screen.advance(screen.scroll_start() + 0.5)
		assert_bool(screen.is_closed()).is_false()
		leave.call()
		assert_bool(screen.is_closed()).is_true()
	var held := _open({})
	_press("ui_cancel")
	assert_bool(held.is_closed()).is_false()


func test_the_music_stops_after_a_quarter_second_and_the_config_s_plays() -> void:
	_world.audio.play_music(&"town")
	var screen := _open({"music": &"credits_theme", "text": "Thanks"})
	screen.advance(0.2)
	assert_str(String(_world.audio.music_name())).is_equal("town")
	screen.advance(0.05)
	assert_str(String(_world.audio.music_name())).is_equal("credits_theme")
	# None given: the music stops.
	screen.close()
	_world.audio.play_music(&"town")
	var quiet := _open({"music": &""})
	quiet.advance(0.25)
	assert_str(String(_world.audio.music_name())).is_empty()


func test_with_nothing_to_show_it_closes_at_once_the_music_left_as_it_is() -> void:
	_world.audio.play_music(&"town")
	var screen := _open({})
	assert_bool(screen.shows_nothing()).is_true()
	assert_bool(screen.is_closed()).is_true()
	assert_str(String(_world.audio.music_name())).is_equal("town")
	# A music alone shows nothing either.
	assert_bool(_open({"music": &"credits_theme"}).is_closed()).is_true()
	assert_str(String(_world.audio.music_name())).is_equal("town")
	# A splash that cannot be read is left out, reported.
	var reported := []
	_world.paths.asset_missing.connect(
		func(path: String, requester: String) -> void: reported.append([path, requester])
	)
	var missing := _open({"splash": "res://nowhere/splash.png"})
	assert_bool(missing.is_closed()).is_true()
	assert_array(reported).is_equal([["res://nowhere/splash.png", "credits splash"]])
	# A chief alone, or a splash alone, shows.
	assert_bool(_open({"chief_name": "Dee"}).is_closed()).is_false()
	assert_bool(_open({"chief_name": "", "splash": _splash_path()}).is_closed()).is_false()
	# One line is enough: a quarter second, the wait for no leaders, then it.
	var one := _open({"splash": "", "text": "Thanks"})
	assert_bool(one.shows_nothing()).is_false()
	assert_float(one.scroll_start()).is_equal_approx(0.35, 0.0001)
	assert_bool(one.is_closed()).is_false()


func test_each_text_may_be_a_key_of_the_game_s_translations() -> void:
	var translation := Translation.new()
	translation.locale = "en"
	translation.add_message("credits.chief", "Game by")
	translation.add_message("credits.text", "# Thanks\nAnn")
	TranslationServer.add_translation(translation)
	var screen := _open(
		{
			"chief_title": "credits.chief",
			"chief_name": "Dee",
			"leaders": [{"title": "credits.chief", "name": "Ann"}],
			"text": "credits.text",
		}
	)
	TranslationServer.remove_translation(translation)
	assert_array(_texts(screen.groups[0])).is_equal(["Game by", "Dee"])
	assert_array(_texts(screen.groups[1])).is_equal(["Game by", "Ann"])
	assert_array(_texts(screen.get_node(screen.scroll))).is_equal(["Thanks", "Ann"])


func test_a_line_height_or_a_speed_not_above_zero_is_reported_and_the_default_used() -> void:
	var settings := WgCreditsConfig.new()
	var problems := settings.load_data({"line_height": 0, "speed": 0.0}, "credits.json")
	(
		assert_array(problems)
		. is_equal(
			[
				"credits.json: line_height must be 1 or more, got 0; using 16",
				"credits.json: speed must be more than 0, got 0.0; using 30",
			]
		)
	)
	assert_int(settings.line_height).is_equal(16)
	assert_float(settings.speed).is_equal(30.0)
	assert_array(settings.load_data({"line_height": 1, "speed": 0.5}, "credits.json")).is_empty()
