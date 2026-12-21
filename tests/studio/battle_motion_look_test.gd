extends GdUnitTestSuite

# How Studio's battle screen moves (feature 33, step 9), as the
# reference's: the buttons and the moves go out to the right edge in 0.1 s
# once chosen on, their arrow still, before what the choice does; the bars
# slide in and out in 0.2 s; the message window's words fade in, the whole
# window out; a status's tint goes and comes back on the picture.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Fade := preload("res://addons/wildgrass/studio/look/studio_battle_fade.gd")

var _world: World
var _said: Array[String] = []


func before_test() -> void:
	_said.clear()
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The screen on the menu of a wild battle against Flamon (and Birdmon in
## a double), the buttons in and their arrow swaying.
func _choosing(double := false) -> WgStudioBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var foes := [_world.make(&"flamon", [&"tackle"], 5)]
	if double:
		_world.add_party([_world.make(&"aquamon", [&"tackle"], 30)])
		foes.append(_world.make(&"birdmon", [&"tackle"], 5))
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = double
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	screen.said.connect(func(text: String) -> void: _said.append(text))
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	screen.advance(0.3)
	return screen


func _x(screen: WgStudioBattleScreen, panel: NodePath) -> float:
	return (screen.get_node(panel) as Control).position.x


func test_fight_the_buttons_go_out_their_arrow_still_then_the_moves_come_in() -> void:
	var screen := _choosing()
	var arrow := screen.get_node(screen.menu_cursor) as Control
	var swayed := arrow.position
	var swaying: float = screen._arrows[screen.menu_cursor].time
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"playing")
	screen.advance(0.0)
	assert_float(_x(screen, screen.menu)).is_equal(0.0)
	screen.advance(0.0123)
	# A whole pixel at a time, cut down.
	assert_float(_x(screen, screen.menu)).is_equal(39.0)
	screen.advance(0.0377)
	assert_float(_x(screen, screen.menu)).is_equal(160.0)
	assert_that(arrow.position).is_equal(swayed)
	assert_float(screen._arrows[screen.menu_cursor].time).is_equal(swaying)
	assert_bool(screen._node(screen.moves_panel).visible).is_false()
	screen.advance(0.05)
	assert_bool(screen._node(screen.menu).visible).is_false()
	assert_str(screen.phase).is_equal(&"moves")
	assert_float(_x(screen, screen.moves_panel)).is_equal(320.0)
	screen.advance(0.1)
	assert_float(_x(screen, screen.moves_panel)).is_equal(0.0)


func test_the_moves_go_out_chosen_or_not_then_the_buttons_come_back_in() -> void:
	var screen := _choosing()
	_world.press("ui_accept")
	screen.advance(0.2)
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"playing")
	screen.advance(0.05)
	assert_float(_x(screen, screen.moves_panel)).is_equal(160.0)
	assert_bool(screen._node(screen.menu).visible).is_false()
	screen.advance(0.05)
	assert_bool(screen._node(screen.moves_panel).visible).is_false()
	assert_str(screen.phase).is_equal(&"menu")
	assert_float(_x(screen, screen.menu)).is_equal(320.0)
	screen.advance(0.1)
	_world.press("ui_accept")
	screen.advance(0.2)
	_world.press("ui_accept")
	screen.advance(0.05)
	assert_float(_x(screen, screen.moves_panel)).is_equal(160.0)
	assert_array(_said).not_contains(["Plainmon used Tackle!"])
	screen.advance(0.05)
	assert_array(_said).contains(["Plainmon used Tackle!"])


func test_bag_the_buttons_go_out_hidden_then_the_bag_opens_and_they_come_back_in() -> void:
	var screen := _choosing()
	_world.press("ui_right")
	screen.advance(0.2)
	_world.press("ui_accept")
	screen.advance(0.05)
	assert_object(_world.screens.top()).is_same(screen)
	screen.advance(0.05)
	assert_bool(screen._node(screen.menu).visible).is_false()
	assert_object(_world.screens.top()).is_not_same(screen)
	_world.press("ui_cancel")
	for _step in 20:
		screen.advance(0.05)
		if screen.phase == &"menu":
			break
	assert_str(screen.phase).is_equal(&"menu")
	assert_float(_x(screen, screen.menu)).is_greater(0.0)


func test_run_waits_for_the_buttons_to_go_out() -> void:
	var screen := _choosing()
	_world.press("ui_right")
	_world.press("ui_down")
	screen.advance(0.2)
	var heard := _said.size()
	_world.press("ui_accept")
	screen.advance(0.05)
	assert_int(_said.size()).is_equal(heard)
	assert_bool(screen._node(screen.menu).visible).is_true()
	screen.advance(0.05)
	assert_int(_said.size()).is_greater(heard)
	assert_bool(screen._node(screen.menu).visible).is_false()


func test_cancel_goes_out_only_as_it_takes_back_the_one_before_s_choice() -> void:
	var screen := _choosing(true)
	# Nothing to take back: the buttons stay.
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"menu")
	screen.advance(0.05)
	assert_float(_x(screen, screen.menu)).is_equal(0.0)
	# The first's Tackle on the first foe; then back to it.
	for key: String in ["ui_accept", "ui_accept", "ui_accept"]:
		_world.press(key)
		screen.advance(0.2)
	assert_object(screen._choosing).is_same(screen.battle.sides[0][1])
	_world.fake_audio.played.clear()
	_world.press("ui_cancel")
	assert_array(_world.fake_audio.played).is_equal(["play cancel"])
	screen.advance(0.05)
	assert_float(_x(screen, screen.menu)).is_equal(160.0)
	assert_str(screen.phase).is_equal(&"playing")
	screen.advance(0.05)
	assert_object(screen._choosing).is_same(screen.battle.sides[0][0])
	assert_float(_x(screen, screen.menu)).is_equal(320.0)


## The height of `bar`'s background.
func _height(bar: WgBattleBar) -> int:
	return (bar.get_node(^"Background") as TextureRect).texture.get_height()


func test_y_the_player_s_bar_slides_up_from_the_bottom_and_back_from_where_it_is() -> void:
	var screen := _choosing()
	var own := screen._bar(0)
	var bottom := 240 + _height(own)
	assert_bool(own.visible).is_false()
	_world.press(screen.battle.config.bars_action)
	assert_bool(own.shown).is_true()
	# From the bottom edge, at once.
	assert_that(own.position).is_equal(Vector2(2, bottom))
	screen.advance(0.05)
	# A whole pixel at a time, cut down.
	assert_that(own.position).is_equal(Vector2(2, int(lerpf(bottom, 198, 0.25))))
	screen.advance(0.05)
	assert_that(own.position).is_equal(Vector2(2, int(lerpf(bottom, 198, 0.5))))
	# Back on its way: from where it is.
	_world.press(screen.battle.config.bars_action)
	assert_bool(own.shown).is_false()
	screen.advance(0.05)
	assert_that(own.position).is_equal(Vector2(2, int(lerpf(bottom, 198, 0.25))))
	_world.press(screen.battle.config.bars_action)
	screen.advance(0.16)
	# In: at its place, bouncing (BTL-230).
	assert_that(own.position).is_equal(Vector2(2, 198 + own.bounce))
	_world.press(screen.battle.config.bars_action)
	screen.advance(0.1)
	assert_bool(own.visible).is_true()
	screen.advance(0.1)
	# Out: hidden at its place.
	assert_bool(own.visible).is_false()
	assert_that(own.position).is_equal(Vector2(2, 198))


func test_a_foe_s_bar_slides_up_out_of_the_top_then_back_down() -> void:
	var screen := _choosing()
	var foe := screen._bar(1)
	var top := -_height(foe)
	assert_bool(foe.visible).is_true()
	foe.shown = false
	assert_that(foe.position).is_equal(Vector2(184, 9))
	screen.advance(0.0)
	assert_that(foe.position).is_equal(Vector2(184, 9))
	screen.advance(0.1)
	assert_that(foe.position).is_equal(Vector2(184, int(lerpf(top, 9, 0.5))))
	screen.advance(0.1)
	assert_bool(foe.visible).is_false()
	foe.shown = true
	assert_that(foe.position).is_equal(Vector2(184, top))
	screen.advance(0.2)
	assert_that(foe.position).is_equal(Vector2(184, 9))


func test_a_bar_hidden_at_once_shows_at_once_one_hidden_unseen_slides_in() -> void:
	var screen := _choosing(true)
	var own := screen._bar(2)
	_world.press(screen.battle.config.bars_action)
	screen.advance(0.2)
	assert_that(own.position).is_equal(screen.double_bars[2])
	# Hidden at once, as the battle begins: still in.
	own.visible = false
	own.shown = true
	assert_bool(own.visible).is_true()
	assert_that(own.position).is_equal(screen.double_bars[2])
	# Hidden on its way while unseen: out.
	own.visible = false
	own.shown = false
	own.shown = true
	assert_that(own.position).is_equal(Vector2(screen.double_bars[2].x, 240 + _height(own)))


func test_a_bar_shown_twice_before_it_moves_still_slides_in_to_its_place() -> void:
	var screen := _choosing()
	var own := screen._bar(0)
	var foe := screen._bar(1)
	foe.shown = false
	screen.advance(0.2)
	assert_bool(own.visible).is_false()
	assert_bool(foe.visible).is_false()
	# A move's animation shows the bars back, then its HP shows them again,
	# before the screen's clock moves.
	for bar: WgBattleBar in [own, foe]:
		bar.shown = true
		bar.shown = true
	screen.advance(0.2)
	assert_that(own.position).is_equal(Vector2(2, 198 + own.bounce))
	assert_that(foe.position).is_equal(Vector2(184, 9))
	# Hidden, then shown twice again: the same place.
	own.shown = false
	screen.advance(0.2)
	assert_that(own.position).is_equal(Vector2(2, 198))
	own.shown = true
	own.shown = true
	screen.advance(0.2)
	assert_that(own.position).is_equal(Vector2(2, 198 + own.bounce))


## The words of the message window and their shadows: their opacity, the
## window's frame's, and the whole window's.
func _window(screen: WgStudioBattleScreen) -> Array:
	var written := screen.get_node(screen.message) as Label
	var shadow := written.get_child(written.get_child_count() - 1) as CanvasItem
	assert_str(String(shadow.name)).starts_with("Shadow")
	return [
		snappedf(written.self_modulate.a, 0.01),
		snappedf(shadow.self_modulate.a, 0.01),
		(written.get_node(^"Window") as CanvasItem).self_modulate.a,
		snappedf(written.modulate.a, 0.01),
	]


func test_the_window_s_frame_comes_at_once_its_words_fade_in_then_all_fades_out() -> void:
	# The reference's speeds.
	assert_float(Fade.WORDS_IN).is_equal_approx(0.1771, 0.0001)
	assert_float(Fade.WINDOW_OUT).is_equal_approx(0.0885, 0.0001)
	var screen := _choosing()
	screen.say("Hello")
	screen.advance(0.0)
	assert_array(_window(screen)).is_equal([0.0, 0.0, 1.0, 1.0])
	screen.advance(Fade.WORDS_IN / 2.0)
	assert_array(_window(screen)).is_equal([0.5, 0.5, 1.0, 1.0])
	screen.advance(Fade.WORDS_IN / 2.0)
	assert_array(_window(screen)).is_equal([1.0, 1.0, 1.0, 1.0])
	_world.press("ui_accept")
	screen.advance(0.0)
	assert_str(screen.phase).is_equal(&"playing")
	assert_bool(screen._node(screen.box).visible).is_true()
	screen.advance(Fade.WINDOW_OUT / 2.0)
	assert_array(_window(screen)).is_equal([1.0, 1.0, 1.0, 0.5])
	# Hidden again as it goes: it goes on.
	screen._show_box(false)
	screen.advance(0.0)
	assert_array(_window(screen)).is_equal([1.0, 1.0, 1.0, 0.5])
	screen.advance(Fade.WINDOW_OUT / 2.0)
	assert_bool(screen._node(screen.box).visible).is_false()
	assert_float(screen._node(screen.message).modulate.a).is_equal(1.0)
	# Shown again once gone: its words fade in again.
	screen.say("Again")
	screen.advance(0.0)
	assert_array(_window(screen)).is_equal([0.0, 0.0, 1.0, 1.0])


func test_shown_again_as_it_goes_it_is_whole_at_once() -> void:
	var screen := _choosing()
	screen.say("Hello")
	screen.advance(0.0)
	screen.advance(0.2)
	_world.press("ui_accept")
	screen.advance(0.0)
	screen.advance(Fade.WINDOW_OUT / 2.0)
	screen.say("Again")
	screen.advance(0.0)
	assert_array(_window(screen)).is_equal([1.0, 1.0, 1.0, 1.0])
	assert_str((screen.get_node(screen.message) as Label).text).is_equal("Again")


func test_the_buttons_shown_as_it_goes_it_goes_on_fading_over_them() -> void:
	var screen := _choosing()
	screen.say("Hello")
	screen.advance(0.0)
	screen.advance(0.2)
	_world.press("ui_accept")
	screen.advance(0.0)
	screen.advance(Fade.WINDOW_OUT / 2.0)
	# As the menu shows.
	screen._node(screen.message).visible = false
	screen._show_box(true)
	assert_bool(screen._node(screen.message).visible).is_true()
	screen.advance(Fade.WINDOW_OUT / 4.0)
	assert_array(_window(screen)).is_equal([1.0, 1.0, 1.0, 0.25])
	screen.advance(Fade.WINDOW_OUT / 4.0)
	assert_bool(screen._node(screen.message).visible).is_false()
	assert_bool(screen._node(screen.box).visible).is_true()
	assert_float(screen._node(screen.message).modulate.a).is_equal(1.0)


func test_the_box_hidden_without_its_window_goes_at_once() -> void:
	var screen := _choosing()
	_world.press(screen.battle.config.bars_action)
	assert_bool(screen._node(screen.box).visible).is_false()


## `screen` run to its end or `seconds`, a tick at a time, Confirm on
## each menu (Tackle); for each line said, whether the box went as the one
## before it ended (said in the same state).
func _goes_before_each(screen: WgStudioBattleScreen, seconds: float) -> Dictionary:
	var goes := {}
	screen.said.connect(func(text: String) -> void: goes[text] = screen._box_goes())
	screen.run()
	var passed := 0.0
	while passed < seconds and not screen.is_closed():
		if screen.phase == &"menu" or screen.phase == &"moves":
			_world.press("ui_accept")
		screen.advance(0.05)
		passed += 0.05
	return goes


func test_the_window_stays_through_the_opening_then_goes_after_go() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	# Nothing said yet: no box.
	screen.advance(0.0)
	assert_bool(screen._node(screen.box).visible).is_false()
	var goes := _goes_before_each(screen, 8.0)
	var lines: Array = goes.keys()
	assert_array(lines.slice(0, 3)).is_equal(
		["A wild Flamon appeared!", "Go! Plainmon!", "Plainmon used Tackle!"]
	)
	(
		assert_array(lines.slice(1, 3).map(func(line: String) -> bool: return goes[line]))
		. is_equal([false, true])
	)


func test_the_window_stays_through_the_words_of_a_battle_lost() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	_world.add_party([own])
	var battle := _world.battle(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 60)])
	own.hp = 1
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgStudioBattleScreen
	var goes := _goes_before_each(screen, 40.0)
	assert_str(battle.result).is_equal(&"lost")
	var lines: Array = goes.keys()
	var fainted := lines.find("Plainmon fainted!")
	assert_int(fainted).is_greater(0)
	# The battle lost: its words after the first, the box stayed.
	var words := lines.slice(fainted + 2)
	assert_int(words.size()).is_equal(2)
	for line: String in words:
		assert_bool(goes[line]).override_failure_message(line).is_false()


func test_a_status_s_tint_is_the_reference_s_blended_over_the_picture_the_freeze_steady() -> void:
	var screen := _choosing()
	var foe := screen.battle.active(1, 0)
	var sprite := screen._picture(1)
	var tint_at := func(clock: float) -> Color:
		screen.clock = clock
		screen.advance(0.0)
		return (sprite.material as ShaderMaterial).get_shader_parameter(&"tint")
	foe.status = &"burn"
	assert_that(tint_at.call(0.0)).is_equal(Color(0.45, 0.0, 0.0, 0.0))
	assert_that(tint_at.call(2.0)).is_equal(Color(0.45, 0.0, 0.0, 0.8))
	assert_that(sprite.modulate).is_equal(Color.WHITE)
	foe.status = &"freeze"
	assert_that(tint_at.call(0.0)).is_equal(Color(0.23, 0.56, 1.0, 0.6))
	assert_that(tint_at.call(1.0)).is_equal(Color(0.23, 0.56, 1.0, 0.6))
	foe.status = &""
	assert_float(tint_at.call(2.0).a).is_equal(0.0)
	# Hidden, its tint is taken off.
	foe.status = &"burn"
	assert_float(tint_at.call(2.0).a).is_equal_approx(0.8, 0.001)
	sprite.visible = false
	assert_float(tint_at.call(2.0).a).is_equal(0.0)
