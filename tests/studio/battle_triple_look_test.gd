extends GdUnitTestSuite

# A triple on Studio's battle screen (feature 33), as the reference's: its
# `_3v3` bars and their parts, the targets' bars three a row, the X button
# saying "SHIFT" but for the middle's Pokémon.

const World := preload("res://tests/support/battle_screen_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Bar := preload("res://addons/wildgrass/studio/look/studio_battle_bar.gd")
const Motion := preload("res://addons/wildgrass/studio/look/studio_battle_motion.gd")
const ScreenPlaces := preload("res://addons/wildgrass/battle/battle_screen_places.gd")
const Choices := preload("res://addons/wildgrass/studio/look/studio_battle_choices.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _picture(picture_name: String) -> Texture2D:
	return Look.picture(_look(), _look().interface_folder, picture_name)


## The screen opened on a wild triple, run until the player chooses.
func _choosing() -> WgStudioBattleScreen:
	_world.add_party(
		[
			_world.make(&"plainmon", [&"tackle"], 30),
			_world.make(&"aquamon", [&"tackle"], 30),
			_world.make(&"leafmon", [&"tackle"], 30)
		]
	)
	var foes := [
		_world.make(&"flamon", [&"tackle"], 5),
		_world.make(&"birdmon", [&"tackle"], 5),
		_world.make(&"icemon", [&"tackle"], 5)
	]
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.triple = true
	battle.config.critical_rates.assign([0])
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	for _step in 600:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	return screen


func _region(rect: TextureRect) -> Rect2:
	return (rect.texture as AtlasTexture).region


func test_the_bars_are_the_reference_s_3v3_ones_where_it_puts_them() -> void:
	var screen := _choosing()
	var places: Array = range(6).map(func(slot: int) -> Vector2: return screen._bar(slot).position)
	assert_array(places).is_equal(
		[
			Vector2(2, 193),
			Vector2(2, 5),
			Vector2(108, 196),
			Vector2(108, 8),
			Vector2(214, 199),
			Vector2(214, 11)
		]
	)
	for slot in 6:
		var kind := "battle/battlebar_" + ("actor" if slot % 2 == 0 else "enemy") + "_3v3"
		assert_object((screen._bar(slot).get_node(^"Background") as TextureRect).texture).is_same(
			_picture(kind)
		)
	var own := screen._bar(0)
	var foe := screen._bar(1)
	assert_object((own.get_node(^"HpWord") as TextureRect).texture).is_same(
		_picture("battle/battlebar_3v3_en")
	)
	assert_that((own.get_node(^"Hp") as Control).position).is_equal(Bar.TRIPLE_HP_TEXT_AT)
	assert_that(Bar.TRIPLE_HP_TEXT_AT).is_equal(Vector2(36, 17))
	assert_that((own.get_node(^"Level") as Control).position).is_equal(Vector2(80, -6))
	assert_that((foe.get_node(^"Level") as Control).position).is_equal(Vector2(80, -6))
	assert_that((foe.get_node(^"Caught") as Control).position).is_equal(Vector2(89, 10))
	assert_that((foe.get_node(^"Gender") as Control).position).is_equal(Vector2(71, -3))
	assert_that((foe.get_node(^"Star") as Control).position).is_equal(Vector2(90, 24))
	assert_that((own.get_node(^"Star") as Control).position).is_equal(Bar.OWN_STAR_AT)


func test_the_gauges_are_63_and_58_pixels_wide() -> void:
	var screen := _choosing()
	var own := screen._bar(0)
	var battler := screen.battle.sides[0][0] as WgBattler
	var half := ceili(battler.max_hp / 2.0)
	own.show_hp(half)
	var fill := own.get_node(^"Gauge/Fill") as TextureRect
	assert_object((fill.texture as AtlasTexture).atlas).is_same(_picture("battle/bars_hp_3v3"))
	assert_that(_region(fill)).is_equal(Rect2(0, 16, ceili(63.0 * half / battler.max_hp), 4))
	var curve := battler.pokemon.form_data().growth_rate
	var low := WgExperience.total(curve, 30)
	var high := WgExperience.total(curve, 31)
	own.level = 30
	own.show_experience(low + (high - low) / 2)
	var gauge := own.get_node(^"Experience/Gauge/Fill") as TextureRect
	assert_object((gauge.texture as AtlasTexture).atlas).is_same(_picture("battle/bars_exp_3v3"))
	assert_float(_region(gauge).size.x).is_equal(29.0)
	assert_object((own.get_node(^"Experience/Frame") as TextureRect).texture).is_same(
		_picture("battle/battlebar_exp_3v3")
	)


func test_the_targets_three_a_row_on_the_3v3_bars() -> void:
	var screen := _choosing()
	_world.press("ui_accept")
	screen.advance(Motion.SLIDE)
	_world.press("ui_accept")
	screen.advance(Motion.SLIDE)
	assert_str(screen.phase).is_equal(&"targets")
	screen.advance(0.0)
	var labels := ScreenPlaces.grid_labels(screen)
	var bars: Array = labels.map(func(path: NodePath) -> TextureRect: return screen.get_node(path))
	(
		assert_array(bars.map(func(bar: TextureRect) -> Vector2: return bar.global_position))
		. is_equal(
			[
				Vector2(3, 32),
				Vector2(108, 32),
				Vector2(213, 32),
				Vector2(3, 136),
				Vector2(108, 136),
				Vector2(213, 136)
			]
		)
	)
	for at in 6:
		var bar := bars[at] as TextureRect
		assert_object(bar.texture).is_same(
			_picture("battle/target_bar_" + ("enemy" if at < 3 else "player") + "_3v3")
		)
		assert_that((bar.get_node(^"Icon") as Control).position).is_equal(Vector2(6, 0))
		assert_that((bar.get_node(^"Name") as Control).position).is_equal(Vector2(8, 34))
		# Centred in its 102 pixels from x 1, by its ink.
		var efficiency := bar.get_node(^"Efficiency") as Control
		assert_float(efficiency.position.y).is_equal(51.0)
		assert_that(efficiency.get_meta(&"centred_in")).is_equal(Vector2(1, 102))
	# The arrow by the first it reaches, going round to the second row.
	var first := screen._target_at
	(
		assert_that(
			(
				Choices.arrow_place(screen, screen.target_cursor, first)
				+ (screen.get_node(screen.box) as Control).position
			)
		)
		. is_equal((bars[first] as TextureRect).global_position + Vector2(2, 12))
	)


func test_the_x_button_says_shift_but_for_the_middle_s_pokemon() -> void:
	var screen := _choosing()
	screen.advance(0.0)
	var button := screen.get_node(String(screen.menu) + "/ButtonX") as TextureRect
	assert_object(button.texture).is_same(_picture("battle/button_y"))
	assert_str((button.get_node(^"Word") as Label).text).is_equal("SHIFT")
	assert_bool(button.visible).is_true()
	# Plainmon fights; Aquamon, at the middle, has none.
	for key: String in ["ui_accept", "ui_accept", "ui_accept"]:
		_world.press(key)
		screen.advance(Motion.SLIDE)
	for _step in 40:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_object(screen._choosing).is_same(screen.battle.sides[0][1])
	screen.advance(0.0)
	assert_bool(button.visible).is_false()


func test_a_held_end_s_x_key_leaves_the_menu_as_it_is() -> void:
	var screen := _choosing()
	var battle := screen.battle
	var plainmon: WgBattler = battle.sides[0][0]
	plainmon.add_effect(Held.new(battle.active(1, 1)))
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"menu")
	assert_object(screen._choosing).is_same(plainmon)


func test_a_third_line_slides_its_window_kept_its_shadow_cut_with_its_text() -> void:
	var screen := _choosing()
	var written := screen.get_node(screen.message) as Label
	var done := [false]
	var saying := func() -> void:
		await screen.say("One!\nTwo!\nThree!")
		done[0] = true
	saying.call()
	var during := []
	for _step in 200:
		if done[0]:
			break
		if screen.waits_confirm:
			screen._confirmed = true
		screen.advance(0.1)
		if written.material != null and during.is_empty():
			for part: Node in written.get_children():
				during.append([part.name, (part as CanvasItem).use_parent_material])
	assert_bool(done[0]).is_true()
	assert_str(written.text).is_equal("Two!\nThree!")
	# The window stays whole; the text and its shadow leave at the text's top.
	assert_array(during).is_not_empty()
	for part: Array in during:
		assert_bool(part[1]).is_equal(part[0] != &"Window")
	assert_object(written.material).is_null()
	for part: Node in written.get_children():
		assert_bool((part as CanvasItem).use_parent_material).is_false()
