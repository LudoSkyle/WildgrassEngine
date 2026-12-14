extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _box() -> WgMessageBox:
	var box := _world.dialogue.box
	box.set_process(false)
	return box


func _number() -> String:
	return (_box().get_node("Number/Value") as Label).text


func _gift(_value: String) -> void:
	pass


func test_a_message_holding_a_narrating_tag_shows_no_speaker() -> void:
	_world.dialogue.add_tag(&"gift", _gift, true)
	_world.dialogue.add_tag(&"mark", _gift)
	var talk := func() -> void:
		await _world.dialogue.say("Here you go.", {"speaker": "Alix"})
		await _world.dialogue.say("You got a Potion![gift=potion]", {"speaker": "Alix"})
		await _world.dialogue.say("Use it well.[mark=x]", {"speaker": "Alix"})
	talk.call()
	var speaker := _box().get_node("Speaker") as Control
	assert_bool(speaker.visible).is_true()
	_box().advance(10.0)
	_press("ui_accept")
	assert_bool(speaker.visible).is_false()
	_box().advance(10.0)
	_press("ui_accept")
	assert_bool(speaker.visible).is_true()


func test_a_message_s_own_values_fill_its_placeholders_and_may_hold_some() -> void:
	_world.texts.set_value(&"item", "nothing")
	_world.texts.set_value(&"rival", "Gary")
	_world.dialogue.say(
		"Found {item} x{count}!", {"values": {"item": "{rival}'s Potion", "count": 3}}
	)
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Found Gary's Potion x3!")
	_press("ui_accept")
	_world.dialogue.say("Hi {item}, {who}!", {"values": {"who": "[wait]Bob"}})
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Hi nothing, [wait]Bob!")


func test_a_locked_message_once_written_goes_on_only_by_itself() -> void:
	var done := [false]
	var say := func() -> void:
		await _world.dialogue.say("Got it!", {"locked": true, "auto": 1.0})
		done[0] = true
	say.call()
	_box().advance(10.0)
	_press("ui_accept")
	assert_bool(done[0]).is_false()
	_box().advance(0.9)
	assert_bool(done[0]).is_false()
	_box().advance(0.2)
	assert_bool(done[0]).is_true()


func test_a_number_is_asked_once_written_and_moves_round_its_range() -> void:
	var answer := [false]
	var ask := func() -> void:
		answer[0] = await _world.dialogue.ask_number(
			"Toss how many?", {"min": 1, "max": 12, "default": 3}
		)
	ask.call()
	_box().advance(0.01)
	assert_bool((_box().get_node("Number") as Control).visible).is_false()
	_box().advance(10.0)
	assert_bool((_box().get_node("Number") as Control).visible).is_true()
	assert_str(_number()).is_equal("3")
	_press("ui_up")
	assert_str(_number()).is_equal("4")
	_press("ui_right")
	assert_str(_number()).is_equal("2")
	_press("ui_down")
	_press("ui_down")
	assert_str(_number()).is_equal("12")
	_press("ui_left")
	assert_str(_number()).is_equal("2")
	_press("ui_accept")
	assert_int(answer[0]).is_equal(2)
	assert_bool((_box().get_node("Number") as Control).visible).is_false()


func test_a_number_cancelled_or_cut_short_gives_null() -> void:
	var answers: Array = []
	var ask := func() -> void:
		answers.append(await _world.dialogue.ask_number("How many?", {"max": 5}))
	ask.call()
	_box().advance(10.0)
	assert_str(_number()).is_equal("0")
	_press("ui_cancel")
	ask.call()
	_world.dialogue.close()
	assert_array(answers).is_equal([null, null])


func test_the_number_sits_against_the_frame_and_a_bad_range_is_logged() -> void:
	_world.dialogue.ask_number("How many?", {"min": 4, "max": 2})
	_box().advance(10.0)
	var frame := (_box().get_node("Frame") as Control).get_rect()
	var shown := (_box().get_node("Number") as Control).get_rect()
	assert_float(shown.end.x).is_equal(frame.end.x)
	assert_float(shown.end.y).is_equal(frame.position.y)
	assert_str(_number()).is_equal("4")
	assert_array(_world.logged).is_equal(["WARN max 2 is below min 4; using 4"])


func test_a_number_s_cost_stands_at_its_right_as_money_written_again_as_it_moves() -> void:
	var words := Translation.new()
	words.locale = "en"
	words.add_message("wg.money.amount", "${money}")
	TranslationServer.add_translation(words)
	_world.dialogue.ask_number("How many?", {"min": 1, "max": 20, "cost": 200})
	var cost := _box().get_node("Cost") as Control
	var amount := _box().get_node("Cost/Amount") as Label
	var number := _box().get_node("Number") as Control
	assert_bool(cost.visible).is_false()
	_box().advance(10.0)
	assert_bool(cost.visible).is_true()
	assert_str(amount.text).is_equal("$200")
	for press in 4:
		_press("ui_up")
	assert_str(amount.text).is_equal("$1,000")
	# Against the frame's right edge, the number at its left.
	var frame := (_box().get_node("Frame") as Control).get_rect()
	assert_float(cost.get_rect().end.x).is_equal(frame.end.x)
	assert_float(cost.get_rect().end.y).is_equal(frame.position.y)
	assert_float(number.get_rect().end.x).is_equal(cost.position.x)
	assert_float(number.get_rect().end.y).is_equal(frame.position.y)
	_press("ui_accept")
	assert_bool(cost.visible).is_false()
	# A number with no cost: none shown, the number against the frame.
	_world.dialogue.ask_number("How many?", {"max": 5})
	_box().advance(10.0)
	assert_bool(cost.visible).is_false()
	assert_float(number.get_rect().end.x).is_equal(frame.end.x)
	assert_array(_world.logged).is_empty()


func test_a_message_s_values_are_translated_as_labels() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("Bell", "Clochette")
	french.add_message("item.bell.name", "Clochette")
	french.add_message("item.bell.gender", "f")
	french.add_message("wg.article.definite.f", "la ")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.dialogue.say("{item}!", {"values": {"item": "Bell"}})
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Clochette!")
	# A name key's gender beside it: its article (TXT-021).
	_press("ui_accept")
	_world.dialogue.say("{article:definite:item}{item}!", {"values": {"item": "item.bell.name"}})
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("la Clochette!")
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	# A number stays one: money grouped.
	_press("ui_accept")
	_world.dialogue.say("${money}", {"values": {"money": 1500}})
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("$1,500")
	# A truth stays one: false takes the second form.
	_press("ui_accept")
	_world.dialogue.say("{held?Kept|Gone}", {"values": {"held": false}})
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Gone")


func test_a_number_that_cannot_be_cancelled_waits_for_confirm() -> void:
	var answers: Array = []
	var ask := func() -> void:
		answers.append(
			await _world.dialogue.ask_number("How many?", {"max": 5, "can_cancel": false})
		)
	ask.call()
	_box().advance(10.0)
	_press("ui_up")
	_press("ui_cancel")
	assert_array(answers).is_empty()
	assert_str(_number()).is_equal("1")
	_press("ui_accept")
	assert_array(answers).is_equal([1])


func _places() -> Array[String]:
	var shown: Array[String] = []
	for cell: Node in _box().get_node("Number/Digits").get_children():
		shown.append((cell as Label).text)
	return shown


## The place chosen, by the colour it is written in.
func _chosen() -> int:
	var cells := _box().get_node("Number/Digits").get_children()
	for index in cells.size():
		if (cells[index] as Label).has_theme_color_override(&"font_color"):
			return index
	return -1


func test_a_number_by_digit_moves_its_chosen_place_and_holds_within_its_range() -> void:
	var answers: Array = []
	var ask := func() -> void:
		answers.append(await _world.dialogue.ask_number("How many?", {"max": 250, "default": 7}))
	ask.call()
	_box().number_by_digit = true
	_box().advance(10.0)
	assert_bool((_box().get_node("Number/Value") as Control).visible).is_false()
	assert_bool((_box().get_node("Number/Digits") as Control).visible).is_true()
	assert_array(_places()).is_equal(["0", "0", "7"])
	assert_int(_chosen()).is_equal(2)
	_press("ui_up")
	assert_array(_places()).is_equal(["0", "0", "8"])
	_press("ui_left")
	assert_int(_chosen()).is_equal(1)
	_press("ui_up")
	assert_array(_places()).is_equal(["0", "1", "8"])
	_press("ui_left")
	_press("ui_left")
	assert_int(_chosen()).is_equal(0)
	_press("ui_up")
	_press("ui_up")
	assert_array(_places()).is_equal(["2", "1", "8"])
	_press("ui_up")
	assert_array(_places()).is_equal(["2", "5", "0"])
	_press("ui_down")
	_press("ui_down")
	_press("ui_down")
	assert_array(_places()).is_equal(["0", "0", "0"])
	_press("ui_right")
	_press("ui_right")
	_press("ui_right")
	assert_int(_chosen()).is_equal(2)
	_press("ui_up")
	_press("ui_accept")
	assert_array(answers).is_equal([1])


func test_a_number_by_digit_cancelled_gives_null_or_goes_back_to_its_default() -> void:
	var answers: Array = []
	var ask := func(can_cancel: bool) -> void:
		answers.append(
			await _world.dialogue.ask_number(
				"How many?", {"max": 99, "default": 4, "can_cancel": can_cancel}
			)
		)
	ask.call(false)
	_box().number_by_digit = true
	_box().advance(10.0)
	_press("ui_left")
	_press("ui_up")
	assert_array(_places()).is_equal(["1", "4"])
	_press("ui_cancel")
	assert_array(answers).is_empty()
	assert_array(_places()).is_equal(["0", "4"])
	_press("ui_accept")
	ask.call(true)
	_box().advance(10.0)
	_press("ui_cancel")
	assert_array(answers).is_equal([4, null])


func test_a_number_by_digit_has_its_highest_s_places_its_cells_kept_in_the_box() -> void:
	var ask := func(top: int) -> void: await _world.dialogue.ask_number("How many?", {"max": top})
	ask.call(1234)
	_box().number_by_digit = true
	_box().advance(10.0)
	assert_array(_places()).is_equal(["0", "0", "0", "0"])
	_press("ui_left")
	_press("ui_accept")
	ask.call(99)
	_box().advance(10.0)
	# The units chosen again.
	assert_array(_places()).is_equal(["0", "0"])
	assert_int(_chosen()).is_equal(1)
	var row := _box().get_node("Number/Digits")
	await get_tree().process_frame
	assert_int(row.get_child_count()).is_equal(2)
	_press("ui_accept")


func test_a_number_by_digit_below_0_is_entered_whole_and_logged() -> void:
	_world.dialogue.ask_number("How many?", {"min": -5, "max": 5})
	_box().number_by_digit = true
	_box().advance(10.0)
	assert_bool((_box().get_node("Number/Value") as Control).visible).is_true()
	assert_bool((_box().get_node("Number/Digits") as Control).visible).is_false()
	assert_str(_number()).is_equal("-5")
	_press("ui_up")
	assert_str(_number()).is_equal("-4")
	assert_array(_world.logged).is_equal(
		["WARN a number below 0 is entered whole, not a digit at a time"]
	)


func test_a_number_by_digit_repeats_up_and_down_held_not_left_and_right() -> void:
	_world.dialogue.ask_number("How many?", {"max": 999})
	_box().number_by_digit = true
	_box().advance(10.0)
	for action: String in ["ui_left", "ui_up"]:
		Input.action_press(action)
		_press(action)
		_world.dialogue.repeat_keys(1.0)
		Input.action_release(action)
	assert_int(_chosen()).is_equal(1)
	assert_array(_places()).is_equal(["0", "2", "0"])


func _money_words() -> Array:
	var money := _box().get_node("Money") as Control
	return [
		money.visible,
		(_box().get_node("Money/Lines/Title") as Label).text,
		(_box().get_node("Money/Lines/Amount") as Label).text
	]


func test_a_message_asking_the_money_shows_it_beside_the_box_written_as_it_opens() -> void:
	var words := Translation.new()
	words.locale = "en"
	words.add_message("wg.money.title", "Money")
	words.add_message("wg.money.amount", "${money}")
	TranslationServer.add_translation(words)
	_world.bag.add_money(1250)
	_world.dialogue.say("Here.[money]")
	assert_str(_box().shown_text()).is_empty()
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Here.")
	assert_array(_money_words()).is_equal([true, "Money", "$1,250"])
	# In its corner: the top right, the box's margin away.
	await get_tree().process_frame
	var shown := (_box().get_node("Money") as Control).get_rect()
	var margin := _box().margin
	assert_that(Vector2(shown.end.x, shown.position.y)).is_equal(
		Vector2(_box().size.x - margin, margin)
	)
	# The next message does not ask it; one asking it by its option does,
	# its amount written again.
	_press("ui_accept")
	_world.dialogue.say("Bye.")
	assert_bool((_box().get_node("Money") as Control).visible).is_false()
	_box().advance(10.0)
	_press("ui_accept")
	_world.bag.add_money(5)
	_world.dialogue.say("Again.", {"money": true})
	assert_array(_money_words()).is_equal([true, "Money", "$1,255"])
	# An option of the box's: nothing logged.
	assert_array(_world.logged).is_empty()
	TranslationServer.remove_translation(words)


func test_the_money_fades_in_with_the_text() -> void:
	_world.dialogue.say("One.")
	var box := _box()
	_world.dialogue.close()
	box.fade_in = 0.2
	_world.dialogue.say("Two.[money]")
	box.set_process(false)
	assert_float((box.get_node("Money") as CanvasItem).modulate.a).is_equal(0.0)
	box.advance(0.1)
	assert_float((box.get_node("Money") as CanvasItem).modulate.a).is_equal(0.5)


## A picture `width` wide saved in the sandbox's graphics folder at `relative`.
func _graphic(relative: String, width: int) -> Texture2D:
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	var path := _world.sandbox.root + "graphics/" + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var made := ImageTexture.create_from_image(Image.create(width, 10, false, Image.FORMAT_RGBA8))
	ResourceSaver.save(made, path)
	return load(path) as Texture2D


func _portrait(at: int) -> TextureRect:
	return _box().get_node("Portrait" if at == 1 else "Portrait%d" % at) as TextureRect


func test_portraits_named_in_the_words_add_up_each_at_its_x_opacity_and_mirror() -> void:
	var ann := _graphic("faces/ann.tres", 10)
	var bob := _graphic("faces/bob.tres", 7)
	_world.dialogue.say("Hi.[portrait=faces/ann.tres,100,51,mirror][portrait=faces/bob.tres, -20]")
	assert_str(_box().shown_text()).is_empty()
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Hi.")
	var frame_top := (_box().get_node("Frame") as Control).get_rect().position.y
	var first := _portrait(1)
	var second := _portrait(2)
	assert_array([first.visible, first.texture, first.flip_h]).is_equal([true, ann, true])
	assert_float(first.self_modulate.a).is_equal_approx(0.2, 0.0001)
	assert_array([second.visible, second.texture, second.flip_h, second.self_modulate.a]).is_equal(
		[true, bob, false, 1.0]
	)
	# Their middles at x, the second from the right; on the frame, as one
	# without x. The box's portraits are 48 wide.
	assert_that(first.get_rect().end).is_equal(Vector2(100 - 24 + 48, frame_top))
	assert_that(second.get_rect().end).is_equal(Vector2(_box().size.x - 20 - 24 + 48, frame_top))
	# The next message shows its own only, beside the frame.
	_press("ui_accept")
	_world.dialogue.say("Bye.[portrait=faces/bob]", {"portrait": ann})
	assert_array([_portrait(1).texture, _portrait(1).has_meta(&"x")]).is_equal([ann, false])
	assert_bool(_portrait(2).visible).is_false()
	assert_that(_portrait(1).position.x).is_equal(_box().margin * 2)
	# `bob` with no extension: `bob.png`, which there is not; reported.
	var missing := _world.sandbox.root + "graphics/faces/bob.png"
	assert_bool(_world.paths.report_missing(missing, "test")).is_false()
	assert_array(_world.logged).is_empty()


func test_portraits_given_as_options_one_picture_or_a_list_of_several() -> void:
	var ann := _graphic("faces/ann.tres", 10)
	var bob := _graphic("faces/bob.tres", 7)
	_world.dialogue.say("Hi.", {"portrait": "faces/bob.tres"})
	assert_object(_portrait(1).texture).is_same(bob)
	_press("ui_accept")
	_press("ui_accept")
	_world.dialogue.say(
		"Hi.", {"portrait": [{"picture": "faces/bob.tres"}, {"picture": ann, "x": 50}]}
	)
	assert_array([_portrait(1).texture, _portrait(2).texture]).is_equal([bob, ann])
	assert_float(_portrait(2).get_meta(&"x")).is_equal(50.0)
	# A third, once: a copy of the portrait after the others.
	_press("ui_accept")
	_press("ui_accept")
	_world.dialogue.say(
		"Three.", {"portrait": [{"picture": ann}, {"picture": bob}, {"picture": &"faces/ann.tres"}]}
	)
	assert_array([_portrait(1).texture, _portrait(2).texture, _portrait(3).texture]).is_equal(
		[ann, bob, ann]
	)
	assert_int(_portrait(3).get_index()).is_equal(_portrait(2).get_index() + 1)
	# Side by side beside the frame, each 48 wide, `margin` apart.
	var step := 48 + _box().margin
	assert_array([_portrait(2).position.x, _portrait(3).position.x]).is_equal(
		[_portrait(1).position.x + step, _portrait(1).position.x + 2 * step]
	)
	assert_array(_world.logged).is_empty()


func test_a_portrait_wrongly_asked_is_logged_and_left_out() -> void:
	var ann := _graphic("faces/ann.tres", 10)
	_world.dialogue.say(
		(
			"Hi.[portrait=,left][portrait=faces/ann.tres,left][portrait=faces/ann.tres,1,256]"
			+ "[portrait=faces/ann.tres,1,-1][portrait=faces/ann.tres,1,2,flip]"
		),
		{"portrait": [{"picture": 3}, ann]}
	)
	assert_str(_box().shown_text()).is_empty()
	_box().advance(10.0)
	assert_str(_box().shown_text()).is_equal("Hi.")
	var warned := [
		"WARN portrait %s in a list is not a dictionary" % [ann],
		"WARN portrait 3 is not a picture",
		"WARN portrait ,left has no picture",
		"WARN portrait faces/ann.tres,left: x left is not a number",
		"WARN portrait faces/ann.tres,1,256: opacity 256 is not 0 to 255",
		"WARN portrait faces/ann.tres,1,-1: opacity -1 is not 0 to 255",
		"WARN portrait faces/ann.tres,1,2,flip: flip is not mirror",
	]
	assert_array(_world.logged).is_equal(warned)
	# What is right of each kept: the picture, then x and opacity; the
	# option's 3 shows nothing.
	var kept := [
		_portrait(1).texture,
		_portrait(1).has_meta(&"x"),
		_portrait(2).get_meta(&"x"),
		_portrait(2).self_modulate.a,
		_portrait(4).get_meta(&"x"),
		_portrait(4).flip_h,
		_box().has_node("Portrait5"),
	]
	assert_array(kept).is_equal([ann, false, 1.0, 1.0, 1.0, false, false])
	assert_float(_portrait(4).self_modulate.a).is_equal_approx(2.0 / 255.0, 0.0001)


func _lines() -> int:
	return int(_box().get(&"_lines"))


## Reads the message shown to its end, page after page.
func _read_through() -> void:
	var done := [false]
	_world.dialogue.message_finished.connect(func() -> void: done[0] = true, CONNECT_ONE_SHOT)
	for _step in 20:
		if done[0]:
			return
		_box().advance(10.0)
		_press("ui_accept")


func test_an_inset_stands_in_the_frame_the_text_beside_it_then_goes() -> void:
	# The graphics folder set before the box opens.
	_graphic("city/none.tres", 1)
	var words := "Where books teach you how to write them, page after page. ".repeat(3)
	_world.dialogue.say(words)
	var plain := _lines()
	_read_through()
	var text := _box().get_node("Frame/Margin/Text") as RichTextLabel
	var width := int(text.size.x / 2)
	var map := _graphic("city/library.tres", width)
	_world.dialogue.say(words, {"inset": "city/library.tres"})
	var inset := _box().get_node("Inset") as TextureRect
	assert_bool(inset.visible).is_true()
	assert_object(inset.texture).is_same(map)
	assert_that(inset.get_global_rect()).is_equal(
		Rect2(text.get_global_rect().position, Vector2(width, 10))
	)
	assert_float(text.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)).is_equal(
		width + _box().inset_gap
	)
	# Its lines counted at the narrower width.
	assert_int(_lines()).is_greater(plain)
	_read_through()
	_world.dialogue.say(words)
	assert_bool(inset.visible).is_false()
	assert_bool(text.has_theme_stylebox_override(&"normal")).is_false()
	assert_int(_lines()).is_equal(plain)
	assert_array(_world.logged).is_empty()


func test_an_inset_widens_the_text_s_own_style_its_scene_s_kept() -> void:
	var scene := (
		(load("res://addons/wildgrass/dialogue/message_box.tscn") as PackedScene).instantiate()
	)
	var own := StyleBoxEmpty.new()
	own.content_margin_left = 5
	(scene.get_node("Frame/Margin/Text") as Control).add_theme_stylebox_override(&"normal", own)
	var packed := PackedScene.new()
	packed.pack(scene)
	scene.free()
	var path := _world.sandbox.root + "own_box.tscn"
	ResourceSaver.save(packed, path)
	_world.screens.set_scene(&"message_box", path)
	var map := _graphic("city/library.tres", 20)
	_world.dialogue.say("Library.", {"inset": map})
	var text := _box().get_node("Frame/Margin/Text") as Control
	assert_float(text.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)).is_equal(
		5 + 20 + _box().inset_gap
	)
	_box().advance(10.0)
	_press("ui_accept")
	_world.dialogue.say("Plain.")
	assert_float(text.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)).is_equal(5.0)


func test_an_inset_named_in_the_words_and_one_wrongly_asked() -> void:
	var map := _graphic("city/library.tres", 20)
	_world.dialogue.say("Library.[inset=city/library.tres]")
	var inset := _box().get_node("Inset") as TextureRect
	assert_object(inset.texture).is_same(map)
	_box().advance(10.0)
	_press("ui_accept")
	_world.dialogue.say("Hi.[inset=]", {"inset": 3})
	assert_bool(inset.visible).is_false()
	_box().advance(10.0)
	_press("ui_accept")
	_world.dialogue.say("Lost.", {"inset": "city/lost"})
	assert_bool(inset.visible).is_false()
	var text := _box().get_node("Frame/Margin/Text") as Control
	assert_bool(text.has_theme_stylebox_override(&"normal")).is_false()
	assert_array(_world.logged.slice(0, 2)).is_equal(
		["WARN inset 3 is not a picture", "WARN inset has no picture"]
	)
