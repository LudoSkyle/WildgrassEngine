extends GdUnitTestSuite

# Studio's quest book (feature 27): the engine's quest book drawn as the
# reference draws it; pictures made by the test, their sizes Studio's, and
# a bitmap font whose ascent the test knows. Time is stepped by the test.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const FieldMove := preload("res://addons/wildgrass/studio/look/studio_field_move_screen.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const FRAME := 1.0 / 60.0

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["quest/frame", 320, 240],
		["quest/win_active", 282, 107],
		# Studio's is as large as the active one; this one told apart.
		["quest/win_finished", 280, 107],
		["quest/win_border", 282, 8],
		["quest/win_cat", 98, 28],
		["quest/arrow_frame_l", 8, 15],
		["quest/arrow_frame_r", 8, 15],
		["quest/scroll", 6, 169],
		["quest/button_scroll", 8, 8],
		["quest/arrow", 16, 14],
		["quest/arrow_choice", 6, 10],
		["quest/prize_back", 270, 66],
		["quest/prize_button", 131, 32],
	]:
		var path := folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(32, 3, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/_colors.png"
	)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(
		&"quests", "res://addons/wildgrass/studio/look/studio_quest_book_screen.tscn"
	)
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var font_path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % font_path] = _bitmap_font()
	for spec: Array in [[&"amulet_coin", 223], [&"potion", 18]]:
		var item := WgItem.new()
		item.id = spec[0]
		item.name = String(spec[0]).capitalize()
		item.data = {"number": spec[1]}
		# Told apart by their widths.
		item.icon = ImageTexture.create_from_image(
			Image.create(30 + spec[1] % 2, 32, false, Image.FORMAT_RGBA8)
		)
		_world.items.register(item)


func after_test() -> void:
	Input.action_release("ui_down")
	Input.action_release("ui_up")
	_world.root.free()
	_world.cleanup()


## Letters each 6 wide; its ascent 10.
func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		font.set_glyph_advance(0, 13, code, Vector2(6, 0))
		font.set_glyph_offset(0, size, code, Vector2(0, -10))
		font.set_glyph_size(0, size, code, Vector2(6, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, 6, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


## Quests `Q0`… started, main ones unless `primary` is false; each a goal
## to do.
func _start(count: int, primary := true, prefix := "q") -> void:
	for at in count:
		var quest := WgQuest.new()
		var goal := WgQuestObjective.new()
		goal.kind = &"speak_to"
		goal.target = "ann"
		quest.objectives.append(goal)
		quest.id = StringName("%s%d" % [prefix, at])
		quest.name = "%s%d" % [prefix.to_upper(), at]
		quest.description = "About " + quest.name
		quest.primary = primary
		_world.quests.register(quest)
		_world.quests.start(quest.id)


func _open() -> WgStudioQuestBookScreen:
	return _world.screens.open(&"quests", {}) as WgStudioQuestBookScreen


## Presses `action`, then the frame it is pressed in passes; true if it was
## taken quietly.
func _press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	var book := _world.screens.top() as WgStudioQuestBookScreen
	if book != null:
		book._process(FRAME)
	return event.has_meta(&"quiet")


## `seconds` of frames.
static func _pass(screen: WgStudioQuestBookScreen, seconds: float) -> void:
	_frames(screen, roundi(seconds / FRAME))


## `count` frames; the time they took.
static func _frames(screen: WgStudioQuestBookScreen, count: int) -> float:
	var spent := 0.0
	for at in count:
		screen._process(FRAME)
		spent += FRAME
	return spent


## How far an animation `length` long, after `wait`, is once `spent`
## passed, eased as the reference's smooth moves.
static func _eased(spent: float, wait: float, length: float) -> float:
	return FieldMove.smooth(clampf((spent - wait) / length, 0.0, 1.0))


static func _ys(buttons: Array[Control]) -> Array[int]:
	var found: Array[int] = []
	for button in buttons:
		found.append(int(button.position.y))
	return found


static func _titles(buttons: Array[Control]) -> Array[String]:
	var found: Array[String] = []
	for button in buttons:
		found.append((button.get_node("Title") as Label).text if button.visible else "")
	return found


static func _height(button: Control) -> int:
	var cut := (button.get_node("Frame") as TextureRect).texture as AtlasTexture
	return int(cut.region.size.y)


static func _keys(screen: Node) -> Array[String]:
	var words: Array[String] = []
	for at in 4:
		var button := screen.get_node("Keys/Key%d" % at) as Control
		words.append((button.get_node("Word") as Label).text if button.visible else "")
	return words


## Where a text's top stands for a box `height` high at `y`, font 0's size
## 13 and ascent 10.
static func _top(y: float, height: int) -> float:
	return Frame.text_top(y, height, 13, 10)


func test_the_parts_stand_where_the_reference_puts_them() -> void:
	_start(3)
	var screen := _open()
	assert_vector((screen.part("Frame") as Control).position).is_equal(Vector2.ZERO)
	assert_vector((screen.part("Category") as Control).position).is_equal(Vector2(28, 4))
	var category := screen.part("CategoryName") as Label
	assert_str(category.text).is_equal("Main Quests")
	# Centred by its ink in 88 from x 33; its box 0 high.
	var ink := Text.width_of(screen.look, "Main Quests")
	assert_vector(category.position).is_equal(Vector2(Text.centred_x(33, 88, ink), _top(17, 0)))
	assert_bool((screen.part("Left") as Control).visible).is_false()
	assert_vector((screen.part("Right") as Control).position).is_equal(Vector2(128, 10))
	assert_bool((screen.part("Right") as Control).visible).is_true()
	assert_vector((screen.part("Scroll") as Control).position).is_equal(Vector2(310, 38))
	assert_vector((screen.part("Scroll/Button") as Control).position).is_equal(Vector2(-1, 4))
	assert_vector((screen.part("Arrow") as Control).position).is_equal(Vector2(3, 46))
	var buttons := screen.rows()
	assert_array(_ys(buttons)).is_equal([41, 69, 97, 125, 153, 181, 209])
	assert_float(buttons[0].position.x).is_equal(19.0)
	assert_array(_titles(buttons)).is_equal(["Q0", "Q1", "Q2", "", "", "", ""])
	assert_int(_height(buttons[0])).is_equal(20)
	assert_float((buttons[0].get_node("Border") as Control).position.y).is_equal(17.0)
	var title := buttons[0].get_node("Title") as Label
	assert_vector(title.position).is_equal(Vector2(26, _top(5, 13)))
	assert_array(_keys(screen)).is_equal(["Select", "", "", "Quit"])
	# Nothing unfolded shows: cut at y 61, the goals' window shut.
	assert_vector((screen.part("Details") as Control).size).is_equal(Vector2(320, 61))
	assert_bool((screen.part("Goals") as Control).visible).is_false()


func test_eight_quests_show_seven_the_seventh_s_top_under_the_frame() -> void:
	_start(8)
	var screen := _open()
	assert_array(_titles(screen.rows())).is_equal(["Q0", "Q1", "Q2", "Q3", "Q4", "Q5", "Q6"])
	assert_bool((screen.part("Scroll") as Control).visible).is_true()


func test_one_quest_shows_no_scroll_bar() -> void:
	_start(1)
	var screen := _open()
	assert_bool((screen.part("Scroll") as Control).visible).is_false()
	assert_bool((screen.part("Arrow") as Control).visible).is_true()


func test_the_finished_quests_on_their_window_the_failed_on_the_active_one() -> void:
	var goal := WgQuestObjective.new()
	goal.kind = &"speak_to"
	goal.target = "ann"
	for id: StringName in [&"done", &"lost"]:
		var quest := WgQuest.new()
		quest.id = id
		quest.name = String(id)
		quest.objectives.append(goal)
		_world.quests.register(quest)
		_world.quests.start(id)
	_world.quests.complete(&"done", 0)
	_world.quests.fail(&"lost")
	var screen := _open()
	assert_object(screen.deck(&"primary")).is_null()
	assert_bool((screen.part("Arrow") as Control).visible).is_false()
	for pair: Array in [[&"finished", 280], [&"failed", 282]]:
		var cut := (
			(screen.rows(pair[0])[0].get_node("Frame") as TextureRect).texture as AtlasTexture
		)
		assert_int(cut.atlas.get_width()).is_equal(pair[1])
		# Each list but the one shown waits, see-through.
		assert_float(screen.deck(pair[0]).modulate.a).is_equal(0.0)
	# On the failed quests, the left arrow alone.
	for at in 3:
		_press("ui_right")
		_pass(screen, 1.6)
	assert_str(String(screen.category)).is_equal("failed")
	var left := screen.part("Left") as Control
	assert_array([left.position, left.visible]).is_equal([Vector2(18, 10), true])
	assert_bool((screen.part("Right") as Control).visible).is_false()


func test_down_slides_each_button_up_the_first_fading_out_to_the_last_place() -> void:
	_start(9)
	var screen := _open()
	var before := screen.rows()
	assert_bool(_press("ui_down")).is_true()
	assert_int(screen.index()).is_equal(1)
	# At once: the seventh, given Q6 again, see-through.
	assert_float(before[6].modulate.a).is_equal(0.0)
	assert_bool(screen.busy).is_true()
	var at := _eased(_frames(screen, 6), 0.0, 0.25)
	assert_int(int(before[1].position.y)).is_equal(int(69 - 28 * at))
	assert_float(before[0].modulate.a).is_equal_approx(int(255 - 255 * at) / 255.0, 0.0001)
	_frames(screen, 8)
	assert_bool(screen.busy).is_true()
	_frames(screen, 1)
	assert_bool(screen.busy).is_false()
	assert_array(_ys(screen.rows())).is_equal([41, 69, 97, 125, 153, 181, 209])
	assert_array(_titles(screen.rows())).is_equal(["Q1", "Q2", "Q3", "Q4", "Q5", "Q6", ""])
	assert_object(screen.rows()[6]).is_same(before[0])
	assert_float(before[6].modulate.a).is_equal(1.0)
	# Its button 153 × 1 / 8 down.
	assert_float((screen.part("Scroll/Button") as Control).position.y).is_equal(4.0 + 19)
	# The next, the eighth coming in from see-through.
	_press("ui_down")
	assert_bool(before[0].visible).is_true()
	assert_str((before[0].get_node("Title") as Label).text).is_equal("Q7")
	_pass(screen, 0.25)
	assert_array(_titles(screen.rows())).is_equal(["Q2", "Q3", "Q4", "Q5", "Q6", "Q7", ""])


func test_up_brings_the_quest_before_down_from_above_the_sixth_fading_out() -> void:
	_start(9)
	var screen := _open()
	_press("ui_down")
	_pass(screen, 0.25)
	var before := screen.rows()
	assert_bool(_press("ui_up")).is_true()
	# At once: the last above the first's place, given Q0, see-through.
	assert_float(before[6].position.y).is_equal(13.0)
	assert_float(before[6].modulate.a).is_equal(0.0)
	_pass(screen, 0.25)
	assert_array(_ys(screen.rows())).is_equal([41, 69, 97, 125, 153, 181, 209])
	assert_array(_titles(screen.rows())).is_equal(["Q0", "Q1", "Q2", "Q3", "Q4", "Q5", ""])
	assert_object(screen.rows()[0]).is_same(before[6])
	assert_bool(before[5].visible).is_false()
	# Up at the top, down at the bottom: nothing.
	_press("ui_up")
	assert_bool(screen.busy).is_false()


func test_held_down_the_list_goes_on_faster_from_the_third_and_sixth_steps() -> void:
	_start(12)
	var screen := _open()
	Input.action_press("ui_down")
	_press("ui_down")
	var paces: Array[float] = [screen.pace()]
	var steps := [screen.index()]
	for at in 300:
		screen._process(FRAME)
		if screen.index() != steps.back():
			steps.append(screen.index())
			paces.append(screen.pace())
		if screen.index() == 8:
			break
	assert_array(steps).is_equal([1, 2, 3, 4, 5, 6, 7, 8])
	assert_array(paces).is_equal([0.25, 0.25, 0.15, 0.15, 0.15, 0.05, 0.05, 0.05])
	# The scroll bar's button 153 × 8 / 11 down.
	assert_float((screen.part("Scroll/Button") as Control).position.y).is_equal(4.0 + 111)
	# Held, up and down are the frame's to repeat, not the keys'.
	assert_bool(screen._repeats("down")).is_false()
	# Released, the steps counted start again.
	Input.action_release("ui_down")
	_pass(screen, 0.1)
	_press("ui_down")
	assert_float(screen.pace()).is_equal(0.25)


func test_a_press_moves_the_list_once_its_frame_not_again_held() -> void:
	_start(1)
	var screen := _open()
	Input.action_press("ui_down")
	# At the list's end: nothing moves, the press counted once.
	_press("ui_down")
	assert_int(screen.held_steps).is_equal(0)
	screen._process(FRAME)
	assert_int(screen.held_steps).is_equal(1)


func test_left_and_right_slide_the_list_out_a_wait_then_the_next_in() -> void:
	_start(2)
	_start(1, false, "s")
	var screen := _open()
	var main := screen.deck(&"primary")
	var side := screen.deck(&"secondary")
	assert_bool(_press("ui_right")).is_true()
	# At once, the name, its arrows, the scroll bar.
	assert_str((screen.part("CategoryName") as Label).text).is_equal("Side Quests")
	assert_bool((screen.part("Left") as Control).visible).is_true()
	assert_bool((screen.part("Scroll") as Control).visible).is_false()
	var spent := _frames(screen, 16)
	assert_float(main.position.x).is_equal(float(int(-320 * _eased(spent, 0.01, 0.5))))
	spent += _frames(screen, 15)
	assert_vector(main.position).is_equal(Vector2(-320, 0))
	assert_float(main.modulate.a).is_equal(0.0)
	# The wait: the side list where it waits, see-through.
	spent += _frames(screen, 29)
	assert_float(side.position.x).is_equal(0.0)
	assert_float(side.modulate.a).is_equal(0.0)
	# Keys do nothing meanwhile.
	_press("ui_left")
	spent += FRAME
	assert_str(String(screen.category)).is_equal("secondary")
	spent += _frames(screen, 15)
	assert_float(side.position.x).is_equal(float(int(320 - 320 * _eased(spent, 1.01, 0.5))))
	spent += _frames(screen, 15)
	assert_vector(side.position).is_equal(Vector2.ZERO)
	assert_float(side.modulate.a).is_equal(1.0)
	assert_bool(screen.busy).is_false()
	# Back left: the side list out to the right.
	_press("ui_left")
	_pass(screen, 0.51)
	assert_vector(side.position).is_equal(Vector2(320, 0))


func test_into_a_category_without_quests_the_list_goes_out_the_wait_kept() -> void:
	_start(1, false, "s")
	var screen := _open()
	# None of the main ones: the side list comes in at once.
	_press("ui_right")
	_pass(screen, 0.51)
	assert_bool(screen.busy).is_false()
	_press("ui_right")
	assert_bool((screen.part("Arrow") as Control).visible).is_false()
	_pass(screen, 1.0)
	assert_bool(screen.busy).is_true()
	_pass(screen, 0.02)
	assert_bool(screen.busy).is_false()


func test_confirm_unfolds_the_first_button_the_others_and_the_seventh_moving_down() -> void:
	_start(8)
	var screen := _open()
	var buttons := screen.rows()
	assert_bool(_press("ui_accept")).is_true()
	var details := screen.part("Details") as Control
	var goals := screen.part("Goals") as Control
	var spent := _frames(screen, 7)
	assert_bool(goals.visible).is_false()
	spent += _frames(screen, 8)
	var at := _eased(spent, 0.0, 0.5)
	assert_int(_height(buttons[0])).is_equal(int(20 + 87 * at))
	assert_float(details.size.y).is_equal(float(int(61 + 87 * at)))
	assert_bool(goals.visible).is_true()
	assert_float(goals.size.y).is_equal(float(int(1 + 63 * _eased(spent, 0.12, 0.28))))
	_pass(screen, 0.25)
	assert_bool(screen.busy).is_false()
	assert_int(_height(buttons[0])).is_equal(107)
	assert_float((buttons[0].get_node("Border") as Control).position.y).is_equal(104.0)
	assert_array(_ys(buttons)).is_equal([41, 156, 184, 212, 240, 268, 296])
	assert_float(details.size.y).is_equal(148.0)
	assert_vector(goals.size).is_equal(Vector2(272, 64))
	assert_vector(goals.position).is_equal(Vector2(27, 62))
	var described := screen.part("Details/Description") as Label
	assert_str(described.text).is_equal("About Q0")
	assert_vector(described.position).is_equal(Vector2(27, _top(62, 16)))
	assert_vector((screen.part("Details/Next") as Control).position).is_equal(
		Vector2(27, _top(129, 16))
	)
	assert_array(_keys(screen)).is_equal(["", "Earnings", "", "Back"])


func test_the_view_key_turns_the_description_the_earnings_the_goals() -> void:
	_start(1)
	var screen := _open()
	_press("ui_accept")
	_pass(screen, 0.5)
	var shown: Array = []
	for at in 3:
		(
			shown
			. append(
				[
					(screen.part("Details/Description") as Control).visible,
					(screen.part("Details/Earnings") as Control).visible,
					(screen.part("Goals/Text") as Control).visible,
					_keys(screen)[1],
				]
			)
		)
		assert_bool(_press("ui_focus_next")).is_true()
	(
		assert_array(shown)
		. is_equal(
			[
				[true, false, false, "Earnings"],
				[false, true, false, "Goals"],
				[false, false, true, "Description"],
			]
		)
	)


func test_the_earnings_four_a_page_money_with_item_223_s_icon() -> void:
	var quest := WgQuest.new()
	quest.id = &"paid"
	quest.name = "Paid"
	var goal := WgQuestObjective.new()
	goal.kind = &"speak_to"
	goal.target = "ann"
	quest.objectives.append(goal)
	for at in 5:
		var earning := WgQuestEarning.new()
		earning.kind = &"money" if at == 0 else &"item"
		earning.args = [500] if at == 0 else [&"potion", at]
		quest.earnings.append(earning)
	_world.quests.register(quest)
	_world.quests.start(&"paid")
	var screen := _open()
	_press("ui_accept")
	_pass(screen, 0.5)
	_press("ui_focus_next")
	assert_vector((screen.part("Details/Earnings") as Control).position).is_equal(Vector2(25, 63))
	var cases: Array[Vector2] = []
	for at in 4:
		cases.append((screen.part("Details/Earnings/Case%d" % at) as Control).global_position)
	assert_array(cases).is_equal(
		[Vector2(28, 64), Vector2(162, 64), Vector2(28, 99), Vector2(162, 99)]
	)
	var first := screen.part("Details/Earnings/Case0")
	assert_str((first.get_node("Count") as Label).text).is_equal("x500")
	assert_str((first.get_node("Name") as Label).text).is_equal("Money")
	var icon := (first.get_node("Icon") as TextureRect).texture
	assert_int(icon.get_width()).is_equal(31)
	assert_vector((first.get_node("Count") as Control).position).is_equal(Vector2(35, _top(3, 10)))
	assert_vector((first.get_node("Name") as Control).position).is_equal(Vector2(34, _top(17, 10)))
	_press("ui_right")
	var second := screen.part("Details/Earnings/Case0")
	assert_str((second.get_node("Count") as Label).text).is_equal("x4")
	assert_str((second.get_node("Name") as Label).text).is_equal("Potion")
	# The cases past the last: their windows, nothing in them.
	var empty := screen.part("Details/Earnings/Case1")
	assert_bool((empty as Control).visible).is_true()
	assert_str((empty.get_node("Count") as Label).text).is_empty()
	assert_str((empty.get_node("Name") as Label).text).is_empty()
	assert_object((empty.get_node("Icon") as TextureRect).texture).is_null()


func test_the_goals_lines_move_a_line_at_a_time_their_arrows_while_they_can() -> void:
	var quest := WgQuest.new()
	quest.id = &"talk"
	quest.name = "Talk"
	for at in 6:
		var goal := WgQuestObjective.new()
		goal.kind = &"speak_to"
		goal.target = "p%d" % at
		quest.objectives.append(goal)
	_world.quests.register(quest)
	_world.quests.start(&"talk")
	var screen := _open()
	_press("ui_accept")
	_pass(screen, 0.5)
	_press("ui_focus_next")
	_press("ui_focus_next")
	var text := screen.part("Goals/Text") as Label
	var lines: Array[String] = []
	for at in 6:
		lines.append("Speak to p%d" % at)
	assert_str(text.text).is_equal("\n".join(lines))
	var up := screen.part("Goals/Up") as TextureRect
	var down := screen.part("Goals/Down") as TextureRect
	# Turned about the reference's corners: ▲ over (257, 3), ▼ over (257, 59).
	(
		assert_bool((up.get_global_transform() * Vector2.ZERO).is_equal_approx(Vector2(284, 71)))
		. is_true()
	)
	(
		assert_bool((down.get_global_transform() * Vector2.ZERO).is_equal_approx(Vector2(294, 121)))
		. is_true()
	)
	assert_array([up.visible, down.visible]).is_equal([false, true])
	_press("ui_down")
	assert_float(text.position.y).is_equal(_top(0, 16) - 16)
	assert_array([up.visible, down.visible]).is_equal([true, true])
	_press("ui_down")
	_press("ui_down")
	assert_float(text.position.y).is_equal(_top(0, 16) - 32)
	assert_array([up.visible, down.visible]).is_equal([true, false])


func test_cancel_folds_it_back_the_part_kept_then_closes_with_its_sound() -> void:
	_start(2)
	var screen := _open()
	_press("ui_accept")
	_pass(screen, 0.5)
	_press("ui_focus_next")
	assert_bool(_press("ui_cancel")).is_true()
	_pass(screen, 0.39)
	assert_bool((screen.part("Goals") as Control).visible).is_true()
	_pass(screen, 0.12)
	assert_bool(screen.busy).is_false()
	assert_bool((screen.part("Goals") as Control).visible).is_false()
	assert_int(_height(screen.rows()[0])).is_equal(20)
	assert_array(_ys(screen.rows())).is_equal([41, 69, 97, 125, 153, 181, 209])
	assert_float((screen.part("Details") as Control).size.y).is_equal(61.0)
	assert_bool((screen.part("Details/Earnings") as Control).visible).is_true()
	assert_array(_keys(screen)).is_equal(["Select", "", "", "Quit"])
	assert_bool(_press("ui_cancel")).is_false()
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


func test_the_arrow_steps_two_pixels_left_and_back_each_half_second() -> void:
	_start(1)
	var screen := _open()
	var xs: Array[int] = []
	for at in 8:
		xs.append(int((screen.part("Arrow") as Control).position.x))
		screen._process(1.0 / 16)
	assert_array(xs).is_equal([3, 2, 2, 1, 1, 1, 2, 2])


# Feature 45: the pointer reaches the buttons of the list shown, not the
# see-through others; a button further down jumps the list there at rest,
# the next one slides as the key; a click on the first unfolds it.
func test_the_mouse_reaches_the_list_shown_a_jump_at_rest_a_step_slides() -> void:
	_start(14)
	_start(3, false, "s")
	var screen := _open()
	_world.screens.advance(1.0)
	await get_tree().process_frame
	# The chosen quest heads the list: over another, nothing.
	Mouse.move_onto(screen.rows()[3].get_node("Frame") as Control)
	assert_array([screen.selected(), screen.busy]).is_equal(["q0", false])
	# Resting at the list's bottom edge: a step, sliding.
	var last := screen.rows()[6]
	Mouse.move_onto(last, Vector2(4, last.size.y - 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_array([screen.selected(), screen.busy]).is_equal(["q1", true])
	Mouse.press_on(screen.rows()[0].get_node("Frame") as Control)
	assert_bool(screen.unfolded).is_false()
	_pass(screen, 1.0)
	# A click further down, at rest: a jump there, unfolded; the step left
	# the last button faded out, the jump shows it again.
	Mouse.press_on(screen.rows()[2].get_node("Frame") as Control)
	assert_array([screen.selected(), screen.unfolded]).is_equal(["q3", true])
	# Unfolded, up and down move the goals: the list's edges step nothing.
	assert_bool(screen._can_step(1)).is_false()
	assert_array(_titles(screen.rows())).is_equal(["Q3", "Q4", "Q5", "Q6", "Q7", "Q8", "Q9"])
	assert_array(_ys(screen.rows())).is_equal([41, 69, 97, 125, 153, 181, 209])
	assert_float(screen.rows()[6].modulate.a).is_equal(1.0)
	_pass(screen, 1.0)
	_press("ui_cancel")
	_pass(screen, 1.0)
	assert_bool(screen._can_step(1)).is_true()
	Mouse.press_on(screen.part("Right") as Control)
	assert_str(screen.category).is_equal("secondary")
	Mouse.press_on(screen.part("Left") as Control)
	assert_str(screen.category).is_equal("secondary")
	_pass(screen, 2.0)
	Mouse.move_onto(screen.rows()[2].get_node("Frame") as Control)
	assert_str(screen.selected()).is_equal("s0")
	Mouse.press_on(screen.part("Left") as Control)
	assert_str(screen.category).is_equal("primary")


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_quit_s_key_button_closes_the_book() -> void:
	var screen := _open()
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
