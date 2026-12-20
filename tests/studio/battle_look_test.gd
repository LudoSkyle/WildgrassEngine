extends GdUnitTestSuite

# Studio's battle screen (feature 33, step 9): the engine's battle screen
# drawn as the reference draws it; pictures made by the test, their sizes
# Studio's, and the colours' palette. Its box, its bars and its buttons.

const World := preload("res://tests/support/battle_screen_world.gd")
const Bar := preload("res://addons/wildgrass/studio/look/studio_battle_bar.gd")
const Banner := preload("res://addons/wildgrass/battle/battle_screen_banner.gd")
const StudioBanner := preload("res://addons/wildgrass/studio/look/studio_battle_banner.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const BitmapFont := preload("res://tests/support/studio_bitmap_font.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Motion := preload("res://addons/wildgrass/studio/look/studio_battle_motion.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
## What the screen showed, by moment.
var _seen := {}
## An icon of a single drawing.
var _icon: Texture2D


func before_test() -> void:
	_seen.clear()
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _picture(picture_name: String) -> Texture2D:
	return Look.picture(_look(), _look().interface_folder, picture_name)


## The screen opened on a wild battle against a level 5 Flamon (and
## `second` in a double), the player's first knowing `known`, run until
## the player chooses.
func _choosing(
	double := false, known: Array = [&"tackle"], second := &"birdmon"
) -> WgStudioBattleScreen:
	_world.add_party([_world.make(&"plainmon", known, 30)])
	var foes := [_world.make(&"flamon", [&"tackle"], 5)]
	if double:
		_world.add_party([_world.make(&"aquamon", [&"tackle"], 30)])
		foes.append(_world.make(second, [&"tackle"], 5))
	var battle := _world.battle(_world.party.all(), foes)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	return screen


func _node(screen: Node, path: String) -> Node:
	return screen.get_node(path)


func test_the_message_window_is_studio_s_across_the_bottom_its_text_16_in_10_down() -> void:
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.ticked.connect(
			func(_seconds: float) -> void:
				if screen.phase != &"message":
					return
				var written := screen.get_node(screen.message) as Label
				if _seen.has("said"):
					return
				var window := written.get_node(^"Window") as Panel
				var skin := window.get_theme_stylebox(&"panel") as StyleBoxTexture
				_seen["said"] = [
					screen._node(screen.box).visible,
					written.visible,
					written.global_position.x,
					written.size.x,
					window.global_position,
					window.size,
					window.show_behind_parent,
					skin.texture.get_size(),
					[skin.texture_margin_left, skin.texture_margin_top],
					[skin.texture_margin_right, skin.texture_margin_bottom],
					written.get_theme_color(&"font_color").r8,
					window.get_index(),
					written.autowrap_mode != TextServer.AUTOWRAP_OFF,
				]
		)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))).is_equal(
		"won"
	)
	assert_array(_seen["said"]).is_equal(
		[
			true,
			true,
			16.0,
			288.0,
			Vector2(0, 188),
			Vector2(320, 52),
			true,
			Vector2(320, 50),
			[16.0, 10.0],
			[16.0, 10.0],
			Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(10, 1).r8,
			0,
			true
		]
	)


func test_nothing_is_said_while_the_player_chooses_the_box_gone_between_messages() -> void:
	var boxes := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		assert_object(screen.get_node_or_null(screen.prompt)).is_null()
		screen.ticked.connect(
			func(_seconds: float) -> void:
				# The buttons or the moves going out aside.
				var leaving := [screen.menu, screen.moves_panel].any(
					func(panel: NodePath) -> bool: return screen._node(panel).visible
				)
				if screen.phase == &"playing" and not leaving:
					(
						boxes
						. append(
							[
								# Its window going aside.
								(
									screen._node(screen.box).visible
									and (screen as WgStudioBattleScreen)._fade._going < 0.0
								),
								screen._bar(0).visible or screen._bar(1).visible
							]
						)
					)
		)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	assert_array(_world.heard).is_equal(
		[
			"A wild Flamon appeared!",
			"Go! Plainmon!",
			"Plainmon used Tackle!",
			"The wild Flamon fainted!"
		]
	)
	assert_array(boxes.map(func(seen: Array) -> bool: return seen[0])).not_contains([true])
	assert_array(boxes).contains([[false, true]])


func test_the_bars_name_a_species_in_the_language_read_a_nickname_as_typed() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("species.flamon.name", "Flamèche")
	french.add_message("species.plainmon.name", "Simplemon")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	_world.species.find(&"flamon").name = "species.flamon.name"
	_world.species.find(&"plainmon").name = "species.plainmon.name"
	var screen := _choosing()
	var names := [_node(screen._bar(0), "Name"), _node(screen._bar(1), "Name")].map(
		func(label: Label) -> String: return label.text
	)
	_world.party.at(0).nickname = "Plainmon"
	screen._bar(0).refresh()
	names.append((_node(screen._bar(0), "Name") as Label).text)
	TranslationServer.remove_translation(french)
	assert_array(names).is_equal(["Simplemon", "Flamèche", "Plainmon"])


func test_the_bars_stand_where_the_reference_puts_them_in_studio_s_pictures() -> void:
	var screen := _choosing()
	var own := screen._bar(0)
	var foe := screen._bar(1)
	assert_object(own).is_instanceof(Bar)
	assert_that(own.position).is_equal(Vector2(2, 198))
	assert_that(foe.position).is_equal(Vector2(184, 9))
	assert_object((_node(own, "Background") as TextureRect).texture).is_same(
		_picture("battle/battlebar_actor")
	)
	assert_object((_node(foe, "Background") as TextureRect).texture).is_same(
		_picture("battle/battlebar_enemy")
	)
	assert_object((_node(own, "HpWord") as TextureRect).texture).is_same(
		_picture("battle/battlebar_en")
	)
	assert_that((_node(own, "Gauge") as Control).position).is_equal(Vector2(33, 13))
	assert_that((_node(own, "HpWord") as Control).position).is_equal(Vector2(18, 12))
	assert_that((_node(foe, "Gauge") as Control).position).is_equal(Vector2(23, 13))
	assert_that((_node(foe, "HpWord") as Control).position).is_equal(Vector2(8, 12))
	assert_that((_node(own, "Experience/Frame") as Control).position).is_equal(Vector2(36, 30))
	assert_that((_node(own, "Experience/Gauge") as Control).position).is_equal(Vector2(37, 31))
	assert_bool((_node(foe, "Experience") as CanvasItem).visible).is_false()
	assert_bool((_node(foe, "Hp") as CanvasItem).visible).is_false()
	assert_bool((_node(own, "Hp") as CanvasItem).visible).is_true()
	assert_that((_node(own, "Gender") as Control).position).is_equal(Vector2(81, -3))
	assert_that((_node(own, "Status") as Control).position).is_equal(Vector2(8, 19))
	assert_that((_node(foe, "Caught") as Control).position).is_equal(Vector2(118, 10))
	var battler := screen.battle.sides[0][0] as WgBattler
	assert_str((_node(own, "Name") as Label).text).is_equal("Plainmon")
	assert_str((_node(own, "Level") as Label).text).is_equal("╢│")
	assert_str((_node(own, "Hp") as Label).text).is_equal(
		"%s ▓ %s" % [_figures(battler.hp), _figures(battler.max_hp)]
	)
	var fill := _node(own, "Gauge/Fill") as TextureRect
	assert_that((fill.texture as AtlasTexture).region).is_equal(Rect2(0, 24, 92, 4))
	assert_that(((_node(own, "Gauge") as TextureRect).texture as AtlasTexture).region).is_equal(
		Rect2(0, 0, 92, 4)
	)


func test_a_double_s_bars_stand_where_the_reference_puts_them_side_by_side() -> void:
	var screen := _choosing(true)
	var places: Array = range(4).map(func(slot: int) -> Vector2: return screen._bar(slot).position)
	assert_array(places).is_equal(
		[Vector2(2, 195), Vector2(48, 9), Vector2(138, 192), Vector2(184, 12)]
	)
	assert_object((_node(screen._bar(3), "Background") as TextureRect).texture).is_same(
		_picture("battle/battlebar_enemy")
	)


func _figures(number: int) -> String:
	return Frame.figures(number)


func test_the_hp_gauge_takes_a_row_a_sixth_and_the_experience_one_fills_its_88_pixels() -> void:
	var screen := _choosing()
	var own := screen._bar(0)
	var battler := screen.battle.sides[0][0] as WgBattler
	var half := ceili(battler.max_hp / 2.0)
	own.show_hp(half)
	var hp_text := _node(own, "Hp") as Label
	assert_str(hp_text.text).is_equal("%s ▓ %s" % [_figures(half), _figures(battler.max_hp)])
	assert_str((hp_text.get_node(^"Shadow10") as Label).text).is_equal(hp_text.text)
	var fill := _node(own, "Gauge/Fill") as TextureRect
	assert_that((fill.texture as AtlasTexture).region).is_equal(
		Rect2(0, 16, ceili(92.0 * half / battler.max_hp), 4)
	)
	# None left: nothing drawn (an atlas of no width draws its whole row).
	own.show_hp(0)
	assert_object(fill.texture).is_null()
	for rate: Array in [[0.0, 0], [0.16, 0], [0.17, 1], [0.5, 3], [0.99, 5], [1.0, 5]]:
		assert_int(Bar.hp_state(rate[0])).is_equal(rate[1])
	for share: Array in [[0.0, 0], [0.001, 1], [0.5, 44], [1.0, 88], [2.0, 88]]:
		assert_int(Bar.experience_width(share[0])).is_equal(share[1])
	var curve := battler.pokemon.form_data().growth_rate
	var low := WgExperience.total(curve, 30)
	var high := WgExperience.total(curve, 31)
	own.level = 30
	own.show_experience(low + (high - low) / 2)
	var gauge := _node(own, "Experience/Gauge/Fill") as TextureRect
	assert_that((gauge.texture as AtlasTexture).region.position).is_equal(Vector2(0, 2))
	assert_that((gauge.texture as AtlasTexture).region.size.x).is_equal(
		float(Bar.experience_width(own.experience_share(low + (high - low) / 2)))
	)
	# None of the level yet: nothing drawn either.
	own.show_experience(low)
	assert_object(gauge.texture).is_null()


func test_a_partner_s_bar_is_the_ally_s_a_caught_foe_shows_its_ball_a_shiny_its_star() -> void:
	_world.pokedex.catch(&"flamon")
	var screen := _choosing()
	var foe := screen._bar(1)
	assert_bool((_node(foe, "Caught") as CanvasItem).visible).is_true()
	assert_bool((_node(screen._bar(0), "Caught") as CanvasItem).visible).is_false()
	assert_bool((_node(foe, "Star") as CanvasItem).visible).is_false()
	var battler := screen.battle.sides[0][0] as WgBattler
	battler.trainer_index = 1
	screen._bar(0).refresh()
	assert_object((_node(screen._bar(0), "Background") as TextureRect).texture).is_same(
		_picture("battle/battlebar_ally")
	)
	for gender in 3:
		battler.pokemon.gender = gender as WgPokemon.Gender
		screen._bar(0).refresh()
		(
			assert_that(
				((_node(screen._bar(0), "Gender") as TextureRect).texture as AtlasTexture).region
			)
			. is_equal(Rect2(7 * gender, 0, 7, 10))
		)
	battler.pokemon.set_shiny(true)
	screen._bar(0).refresh()
	var star := _node(screen._bar(0), "Star") as TextureRect
	assert_bool(star.visible).is_true()
	assert_that(star.position).is_equal(Vector2(6, 10))
	(screen.battle.sides[1][0] as WgBattler).pokemon.set_shiny(true)
	foe.refresh()
	assert_that((_node(foe, "Star") as Control).position).is_equal(Vector2(119, -4))
	assert_bool((_node(foe, "Star") as CanvasItem).visible).is_true()
	assert_bool((_node(screen._bar(0), "Status") as CanvasItem).visible).is_false()
	var level := _node(screen._bar(0), "Level") as Label
	assert_str((level.get_node(^"Shadow10") as Label).text).is_equal(level.text)
	battler.status = &"burn"
	screen._bar(0).refresh()
	assert_bool((_node(screen._bar(0), "Status") as CanvasItem).visible).is_true()
	(
		assert_that(
			((_node(screen._bar(0), "Status") as TextureRect).texture as AtlasTexture).region
		)
		. is_equal(Rect2(0, 30, 25, 10))
	)


func test_the_four_buttons_slide_in_the_arrow_goes_to_the_chosen_and_sways() -> void:
	var screen := _choosing()
	assert_bool(screen._node(screen.box).visible).is_true()
	assert_bool((screen.get_node(screen.message) as Label).visible).is_false()
	var menu := screen.get_node(screen.menu) as Control
	var cursor := screen.get_node(screen.menu_cursor) as TextureRect
	# Sliding in with the buttons.
	assert_that(cursor.global_position).is_equal(Vector2(162 + 320, 178))
	var shown_box := screen.get_node(screen.box) as Control
	assert_object(shown_box.get_theme_stylebox(&"panel")).is_instanceof(StyleBoxEmpty)
	assert_int(screen._bar(0).get_index()).is_less(shown_box.get_index())
	var buttons: Array = screen.menu_labels.map(
		func(path: NodePath) -> TextureRect: return screen.get_node(path)
	)
	assert_that(menu.position.x).is_equal(320.0)
	screen.advance(0.0123)
	assert_that(menu.position.x).is_equal(280.0)
	screen.advance(0.0377)
	assert_that(menu.position.x).is_equal(160.0)
	screen.advance(0.05)
	assert_that(menu.position.x).is_equal(0.0)
	(
		assert_array(
			buttons.map(func(button: TextureRect) -> Vector2: return button.global_position)
		)
		. is_equal([Vector2(172, 172), Vector2(246, 182), Vector2(162, 201), Vector2(236, 211)])
	)
	var sheet := _picture("battle/actions_en")
	for index in 4:
		var cell := (buttons[index] as TextureRect).texture as AtlasTexture
		assert_object(cell.atlas).is_same(sheet)
		assert_that(cell.region).is_equal(Rect2(72 * index, 0, 72, 27))
	(
		assert_array(
			buttons.map(func(button: TextureRect) -> int: return roundi(button.modulate.a * 255))
		)
		. is_equal([255, 179, 179, 179])
	)
	assert_that(cursor.global_position).is_equal(Vector2(162, 178))
	screen.advance(0.3)
	assert_that(cursor.global_position).is_equal(Vector2(159, 178))
	_world.press("ui_right")
	assert_that(cursor.global_position).is_equal(Vector2(159, 178))
	screen.advance(0.05)
	assert_that(cursor.global_position).is_equal(Vector2(198, 183))
	screen.advance(0.05)
	assert_that(cursor.global_position).is_equal(Vector2(236, 188))
	(
		assert_array(
			buttons.map(func(button: TextureRect) -> int: return roundi(button.modulate.a * 255))
		)
		. is_equal([179, 255, 179, 179])
	)
	screen.advance(0.5)
	assert_that(cursor.global_position).is_equal(Vector2(231, 188))
	screen.advance(0.25)
	assert_that(cursor.global_position).is_equal(Vector2(234, 188))


func _until(screen: WgStudioBattleScreen, phase: StringName) -> void:
	for _step in 100:
		if screen.phase == phase:
			break
		screen.advance(0.05)
	# Slid in.
	screen.advance(0.2)
	assert_str(screen.phase).is_equal(phase)


func test_the_mouse_reaches_the_buttons_the_moves_and_the_targets_through_their_pictures() -> void:
	var screen := _choosing(true)
	_until(screen, &"menu")
	Mouse.move_onto(screen.get_node(screen.menu_labels[3]))
	assert_int(screen._menu_at).is_equal(3)
	Mouse.press_on(screen.get_node(screen.menu_labels[0]))
	_until(screen, &"moves")
	Mouse.press_on(screen.get_node(screen.move_labels[0]))
	_until(screen, &"targets")
	var grid := WgBattleScreen._ScreenPlaces.grid_labels(screen)
	Mouse.move_onto(screen.get_node(grid[1]))
	assert_int(screen._target_at).is_equal(1)
	# Chosen: the partner's turn.
	Mouse.press_on(screen.get_node(grid[0]))
	assert_str(screen._choosing.name()).is_equal("Aquamon")


func test_the_buttons_are_in_the_game_s_language() -> void:
	TranslationServer.set_locale("fr")
	var screen := _choosing()
	var cell := (screen.get_node(screen.menu_labels[0]) as TextureRect).texture as AtlasTexture
	assert_object(cell.atlas).is_same(_picture("battle/actions_fr"))


func test_its_look_is_built_as_the_game_starts_its_first_opening_reading_nothing() -> void:
	var look := _look()
	WgStudioBattleScreen._prepare(_world.services)
	var built := look.built.duplicate()
	assert_dict(built).is_not_empty()
	_choosing()
	assert_dict(look.built).is_equal(built)


func test_without_studio_s_message_box_skin_the_window_is_empty() -> void:
	DirAccess.remove_absolute(_world.sandbox.root + "skins/message_box.png")
	var screen := _choosing()
	var window := screen.get_node(screen.message).get_node(^"Window") as Panel
	assert_object(window.get_theme_stylebox(&"panel")).is_instanceof(StyleBoxEmpty)


func test_the_message_s_shadow_follows_its_letters() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	var written := screen.get_node(screen.message) as Label
	var shadow := written.get_node(^"Shadow10") as Label
	var seen := []
	for _step in 100:
		screen.advance(0.02)
		if screen.phase == &"message":
			seen.append(
				[shadow.text == written.text, shadow.visible_characters, written.visible_characters]
			)
	assert_array(seen).is_not_empty()
	for each: Array in seen:
		assert_array(each).is_equal([true, each[2], each[2]])


## Font 0 a bitmap font whose letters' widths are known: a text's width
## seen, a centred one centred by its ink.
func _with_font() -> void:
	var look := _look()
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s %d" % [path, Look.font_size(look, "0")]] = BitmapFont.make()


func _buttons(screen: WgStudioBattleScreen, paths: Array[NodePath]) -> Array:
	return paths.map(func(path: NodePath) -> TextureRect: return screen.get_node(path))


func _alphas(buttons: Array) -> Array:
	return buttons.map(func(button: TextureRect) -> int: return roundi(button.modulate.a * 255))


func _texts(buttons: Array) -> Array:
	return buttons.map(func(button: TextureRect) -> String: return _text_of(button, "Name"))


func _text_of(button: Node, part: String) -> String:
	return (button.get_node(part) as Label).text


func _region(rect: TextureRect) -> Rect2:
	return (rect.texture as AtlasTexture).region


func test_the_moves_slide_in_on_their_types_rows_from_the_bottom_the_chosen_lit_aside() -> void:
	_with_font()
	var screen := _choosing(false, [&"tackle", &"ember", &"water_gun"])
	var own := screen._choosing
	own.moves[1].pp = 0
	own.moves[2].pp = own.moves[2].max_pp / 2
	_fight(screen)
	assert_str(screen.phase).is_equal(&"moves")
	var arrow := screen.get_node(screen.move_cursor) as TextureRect
	var panel := screen.get_node(screen.moves_panel) as Control
	# Its panel just in at the right edge.
	assert_that(arrow.global_position - panel.position).is_equal(Vector2(178, 159))
	var buttons := _buttons(screen, screen.move_labels)
	assert_array(_alphas(buttons.slice(0, 3))).is_equal([255, 204, 204])
	screen.advance(0.0)
	assert_that(panel.position.x).is_equal(320.0)
	screen.advance(0.05)
	assert_that(panel.position.x).is_equal(160.0)
	screen.advance(0.05)
	assert_that(panel.position.x).is_equal(0.0)
	(
		assert_array(buttons.map(func(button: TextureRect) -> bool: return button.visible))
		. is_equal([true, true, true, false])
	)
	(
		assert_array(
			buttons.slice(0, 3).map(
				func(button: TextureRect) -> Vector2: return button.global_position
			)
		)
		. is_equal([Vector2(188, 153), Vector2(198, 182), Vector2(198, 211)])
	)
	assert_array(_alphas(buttons.slice(0, 3))).is_equal([255, 204, 204])
	assert_array(_texts(buttons.slice(0, 3))).is_equal(["Tackle", "Ember", "Water Gun"])
	var written := (buttons[0] as Node).get_node(^"Name") as Label
	assert_that(written.position.x).is_equal(28.0)
	assert_str((written.get_node(^"Shadow10") as Label).text).is_equal("Tackle")
	assert_int(written.get_theme_color(&"font_color").r8).is_equal(
		Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(10, 1).r8
	)
	var types := _picture("battle/types")
	for index in 3:
		var cell := (buttons[index] as TextureRect).texture as AtlasTexture
		assert_object(cell.atlas).is_same(types)
		assert_that(cell.region).is_equal(Rect2(0, 27 * (index + 1), 120, 27))
	var info := screen.get_node(screen.move_info) as TextureRect
	assert_that(info.global_position).is_equal(Vector2(122, 214))
	assert_that(_region(info)).is_equal(Rect2(0, 48, 49, 24))
	var most := own.moves[0].max_pp
	assert_str(_text_of(info, "Pp")).is_equal("%d / %d" % [most, most])
	# Centred on x 146, 4 down: its font's line 2 above a name's, 6 down.
	var pp := info.get_node(^"Pp") as Label
	var ink := Text.width_of(_look(), pp.text)
	assert_int(ink).is_greater(0)
	assert_that(pp.global_position.x).is_equal(146.0 + floori(-ink / 2.0))
	assert_that(pp.position.y).is_equal(written.position.y - 2)
	assert_str((pp.get_node(^"Shadow10") as Label).text).is_equal(pp.text)
	assert_that(arrow.global_position).is_equal(Vector2(178, 159))
	_world.press("ui_down")
	assert_that(_region(info)).is_equal(Rect2(0, 0, 49, 24))
	assert_str(_text_of(info, "Pp")).is_equal("0 / %d" % own.moves[1].max_pp)
	screen.advance(0.06)
	assert_that(arrow.global_position).is_equal(Vector2(178, 176))
	assert_array(_alphas(buttons.slice(0, 3))).is_equal([255, 204, 204])
	screen.advance(0.04)
	assert_that(arrow.global_position).is_equal(Vector2(178, 188))
	assert_array(_alphas(buttons.slice(0, 3))).is_equal([204, 255, 204])
	assert_that((buttons[1] as TextureRect).global_position).is_equal(Vector2(188, 182))
	assert_that((buttons[0] as TextureRect).global_position).is_equal(Vector2(198, 153))
	_world.press("ui_up")
	_world.press("ui_up")
	assert_that(_region(info)).is_equal(Rect2(0, 24, 49, 24))
	screen.advance(0.1)
	assert_that(arrow.global_position).is_equal(Vector2(178, 217))
	assert_array(_alphas(buttons.slice(0, 3))).is_equal([204, 204, 255])
	_world.press("ui_down")
	assert_int(screen._move_at).is_equal(0)


func test_four_moves_fill_the_buttons_a_half_used_one_s_pp_on_the_middle_row() -> void:
	var screen := _choosing(false, [&"tackle", &"ember", &"water_gun", &"thunder_shock"])
	var own := screen._choosing
	own.moves[0].pp = own.moves[0].max_pp / 2 + 1
	_fight(screen)
	screen.advance(0.0)
	screen.advance(0.1)
	var buttons := _buttons(screen, screen.move_labels)
	(
		assert_array(
			buttons.map(func(button: TextureRect) -> float: return button.global_position.y)
		)
		. is_equal([124.0, 153.0, 182.0, 211.0])
	)
	var info := screen.get_node(screen.move_info) as TextureRect
	assert_that(_region(info)).is_equal(Rect2(0, 48, 49, 24))
	own.moves[0].pp -= 1
	own.moves[3].move = &"unknown"
	screen._show_move(own)
	assert_that(_region(info)).is_equal(Rect2(0, 24, 49, 24))
	assert_str(_text_of(buttons[3], "Name")).is_equal("unknown")
	assert_that(_region(buttons[3])).is_equal(Rect2(0, 0, 120, 27))
	assert_that((screen.get_node(screen.move_cursor) as Control).global_position).is_equal(
		Vector2(178, 130)
	)


func test_the_targets_bars_over_the_background_each_saying_the_move_s_efficiency() -> void:
	_with_font()
	_icon = ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
	_world.species.find(&"flamon").forms[0].pictures[&"icon"] = (ImageTexture.create_from_image(
		Image.create(64, 32, false, Image.FORMAT_RGBA8)
	))
	_world.species.find(&"mudmon").forms[0].pictures[&"icon"] = _icon
	var screen := _choosing(true, [&"water_gun", &"thunder_shock"], &"mudmon")
	_fight(screen)
	_out(screen, "ui_accept")
	assert_str(screen.phase).is_equal(&"targets")
	screen.advance(0.0)
	var background := screen.get_node(screen.targets_panel).get_node(^"Background") as TextureRect
	assert_object(background.texture).is_same(_picture("battle/background"))
	assert_that(background.global_position).is_equal(Vector2.ZERO)
	var bars := _buttons(screen, screen.target_labels.slice(0, 4))
	(
		assert_array(bars.map(func(bar: TextureRect) -> Vector2: return bar.global_position))
		. is_equal([Vector2(29, 65), Vector2(170, 65), Vector2(19, 123), Vector2(160, 123)])
	)
	for at in 4:
		assert_object((bars[at] as TextureRect).texture).is_same(
			_picture("battle/target_bar_" + ("enemy" if at < 2 else "player"))
		)
	assert_array(_texts(bars)).is_equal(["Flamon", "Mudmon", "Plainmon", "Aquamon"])
	var reached: Array = bars.map(
		func(bar: TextureRect) -> bool: return (bar.get_node(^"Efficiency") as Label).visible
	)
	assert_array(reached).is_equal([true, true, false, true])
	var icons: Array = bars.map(func(bar: TextureRect) -> Node: return bar.get_node(^"Icon"))
	assert_array(_alphas(icons)).is_equal([255, 255, 128, 255])
	assert_that((icons[0] as TextureRect).position).is_equal(Vector2(1, 1))
	# Flamon's two drawings side by side: the first; Mudmon's one, itself.
	assert_that(_region(icons[0])).is_equal(Rect2(0, 0, 32, 32))
	assert_object((icons[1] as TextureRect).texture).is_same(_icon)
	var efficiency := (bars[0] as Node).get_node(^"Efficiency") as Label
	var name_line := (bars[0] as Node).get_node(^"Name") as Label
	var ink := Text.width_of(_look(), "Super effective")
	assert_that(efficiency.position).is_equal(
		Vector2(18 + floori((102 - ink) / 2.0), name_line.position.y + 19)
	)
	assert_that(name_line.position.x).is_equal(41.0)
	assert_str((efficiency.get_node(^"Shadow10") as Label).text).is_equal(efficiency.text)
	(
		assert_array(bars.map(func(bar: TextureRect) -> String: return _text_of(bar, "Efficiency")))
		. is_equal(["Super effective", "Effective", "Effective", "Not very effective"])
	)
	var gender := (bars[0] as Node).get_node(^"Gender") as TextureRect
	var name_width := Text.width_of(_look(), "Flamon")
	assert_int(name_width).is_greater(0)
	assert_that(gender.position).is_equal(Vector2(41 + name_width + 5, 16))
	var flamon := screen.battle.active(1, 0).pokemon
	assert_that(_region(gender)).is_equal(Rect2(7 * int(flamon.gender), 0, 7, 10))
	var arrow := screen.get_node(screen.target_cursor) as TextureRect
	assert_that(arrow.global_position).is_equal(Vector2(19, 77))
	# A key that is no way: nothing moves, nothing heard.
	var played := _world.fake_audio.played.size()
	_world.press("ui_home")
	assert_int(_world.fake_audio.played.size()).is_equal(played)
	_world.press("ui_right")
	screen.advance(0.1)
	assert_that(arrow.global_position).is_equal(Vector2(89.5, 77).round())
	screen.advance(0.1)
	assert_that(arrow.global_position).is_equal(Vector2(160, 77))
	_world.press("ui_cancel")
	_world.press("ui_down")
	_out(screen, "ui_accept")
	assert_str(screen.phase).is_equal(&"targets")
	(
		assert_array(bars.map(func(bar: TextureRect) -> String: return _text_of(bar, "Efficiency")))
		. is_equal(["Effective", "No effect", "Effective", "Super effective"])
	)


func test_a_fainted_pokemon_s_bar_stands_alone_an_empty_place_shows_nothing() -> void:
	var screen := _choosing(true)
	_fight(screen)
	_out(screen, "ui_accept")
	assert_str(screen.phase).is_equal(&"targets")
	var foe := screen.battle.active(1, 1)
	foe.hp = 0
	screen._show_targets(screen._find_move(&"tackle"))
	var bar := screen.get_node(screen.target_labels[1]) as TextureRect
	assert_object(bar.texture).is_same(_picture("battle/target_bar_enemy"))
	for part: String in ["Icon", "Name", "Gender", "Efficiency"]:
		assert_bool((bar.get_node(part) as CanvasItem).visible).is_false()
	screen.battle.sides[1].erase(foe)
	screen._show_targets(screen._find_move(&"tackle"))
	assert_object(bar.texture).is_null()


func test_a_partner_trainer_s_pokemon_has_the_ally_s_target_bar() -> void:
	var screen := _choosing(true)
	_world.press("ui_accept")
	_world.press("ui_accept")
	screen.battle.active(0, 1).trainer_index = 1
	screen._show_targets(screen._find_move(&"tackle"))
	assert_object((screen.get_node(screen.target_labels[3]) as TextureRect).texture).is_same(
		_picture("battle/target_bar_ally")
	)


func test_a_single_move_stays_put_up_or_down() -> void:
	var screen := _choosing()
	_world.press("ui_accept")
	var played := _world.fake_audio.played.size()
	_world.press("ui_down")
	_world.press("ui_up")
	assert_int(_world.fake_audio.played.size()).is_equal(played)
	assert_int(screen._move_at).is_equal(0)


## The red of colour `id` of the palette.
func _red(id: int) -> int:
	return Image.load_from_file(_world.sandbox.root + "skins/_colors.png").get_pixel(id, 1).r8


func _red_of(written: Label) -> int:
	return written.get_theme_color(&"font_color").r8


## A special button: its place, picture, key's cell, word, word's place and
## colour.
func _special(button: TextureRect) -> Array:
	var word := button.get_node(^"Word") as Label
	var key := button.get_node(^"Key") as TextureRect
	assert_object((key.texture as AtlasTexture).atlas).is_same(_picture("pokedex/key_short"))
	return [
		button.global_position,
		button.texture,
		key.position,
		_region(key),
		word.text,
		word.position.x,
		_red_of(word),
	]


func test_the_y_button_on_the_menu_and_the_x_button_on_the_moves_say_their_keys() -> void:
	_with_font()
	var screen := _choosing()
	screen.advance(0.0)
	screen.advance(0.1)
	var info := screen.get_node(String(screen.menu) + "/ButtonY") as TextureRect
	assert_array(_special(info)).is_equal(
		[
			Vector2(2, 188),
			_picture("battle/button_y"),
			Vector2(3, 3),
			Rect2(16, 0, 16, 16),
			"Information",
			23.0,
			_red(10)
		]
	)
	var name_y := (screen.get_node(screen.move_labels[0]).get_node(^"Name") as Label).position.y
	assert_that((info.get_node(^"Word") as Label).position.y).is_equal(name_y - 2)
	_fight(screen)
	screen.advance(0.0)
	screen.advance(0.1)
	var description := screen.get_node(String(screen.moves_panel) + "/ButtonX") as TextureRect
	assert_array(_special(description)).is_equal(
		[
			Vector2(12, 214),
			_picture("battle/button_x"),
			Vector2(3, 3),
			Rect2(16, 32, 16, 16),
			"Description",
			23.0,
			_red(10)
		]
	)


func test_the_description_over_the_bars_the_move_s_words_where_the_reference_writes_them() -> void:
	_with_font()
	var screen := _choosing(false, [&"ember"])
	var ember: WgMove = _world.moves.find(&"ember")
	ember.description = "Small flames that may burn the target, and some more words to wrap."
	ember.category = WgMove.Category.SPECIAL
	_fight(screen)
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"description")
	var panel := screen.get_node(screen.description) as Control
	# Over all but the black the screen came from, gone.
	assert_int(panel.get_index()).is_equal(screen.get_child_count() - 2)
	assert_bool((screen.get_node(screen.fade) as CanvasItem).visible).is_false()
	assert_bool(screen._bar(0).visible).is_true()
	screen.advance(0.05)
	assert_float(panel.modulate.a).is_equal_approx(0.5, 0.001)
	screen.advance(0.05)
	var background := panel.get_node(^"Background") as TextureRect
	assert_object(background.texture).is_same(_picture("battle/background"))
	assert_that(background.global_position).is_equal(Vector2.ZERO)
	var box := panel.get_node(^"Box") as TextureRect
	assert_object(box.texture).is_same(_picture("battle/description_box"))
	assert_that(box.global_position).is_equal(Vector2(0, 61))
	var labels := {}
	for part: String in [
		"Name", "PowerWord", "Power", "AccuracyWord", "Accuracy", "Text", "CategoryWord"
	]:
		labels[part] = panel.get_node(part) as Label
	(
		assert_array(labels.values().map(func(written: Label) -> String: return written.text))
		. is_equal(
			[
				"Ember",
				"Power",
				"40",
				"Accuracy",
				"100",
				Text.wrapped(_look(), ember.description, 284),
				"Category"
			]
		)
	)
	assert_str((labels["Text"] as Label).text).contains("\n")
	(
		assert_array(labels.values().map(func(written: Label) -> int: return _red_of(written)))
		. is_equal([_red(0), _red(10), _red(0), _red(10), _red(0), _red(0), _red(10)])
	)
	var name_y: float = (labels["Name"] as Label).position.y
	(
		assert_array(
			labels.values().map(
				func(written: Label) -> Vector2: return written.position - Vector2(0, name_y)
			)
		)
		. is_equal(
			[
				Vector2(14, 0),
				Vector2(133, 0),
				Vector2(150, 0),
				Vector2(229, 0),
				Vector2(246, 0),
				Vector2(14, 21),
				Vector2(117, 75)
			]
		)
	)
	for value: String in ["Power", "Accuracy"]:
		var written := labels[value] as Label
		assert_int(written.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_RIGHT)
		assert_that(written.size.x).is_equal(60.0)
	assert_that((labels["Text"] as Label).size.x).is_equal(284.0)
	var menu_name := screen.get_node(screen.move_labels[0]).get_node(^"Name") as Label
	assert_that(name_y - 74).is_equal(menu_name.global_position.y - 211 - 6)
	var category := panel.get_node(^"Category") as TextureRect
	assert_that(category.position).is_equal(Vector2(175, 150))
	assert_object((category.texture as AtlasTexture).atlas).is_same(_picture("skill_categories"))
	assert_that(_region(category)).is_equal(Rect2(0, 14, 32, 14))
	_world.press("ui_focus_next")
	assert_str(screen.phase).is_equal(&"moves")
	assert_bool(screen._node(screen.box).visible).is_true()
	screen.advance(0.1)
	assert_bool(panel.visible).is_false()


func test_the_description_is_unseen_as_the_battle_begins() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	screen.advance(0.05)
	assert_bool((screen.get_node(screen.description) as Control).visible).is_false()


func test_a_move_of_no_power_nor_accuracy_shows_none_on_studio_s_description() -> void:
	var screen := _choosing()
	var tackle: WgMove = _world.moves.find(&"tackle")
	tackle.power = 0
	tackle.accuracy = 0
	tackle.category = WgMove.Category.STATUS
	_fight(screen)
	_world.press("ui_focus_next")
	var panel := screen.get_node(screen.description)
	assert_array([_text_of(panel, "Power"), _text_of(panel, "Accuracy")]).is_equal(["---", "---"])
	assert_that(_region(panel.get_node(^"Category") as TextureRect)).is_equal(Rect2(0, 28, 32, 14))


## `battler`'s banner of `what`, an ability (or an item, `kind`).
func _show_banner(
	screen: WgBattleScreen, battler: WgBattler, what: StringName, kind := &"ability"
) -> void:
	var event := WgBattleEvent.of(kind, battler)
	event.what = what
	Banner.show(screen, event)


## Where the screen's frame puts a banner's text of the reference's `at`.
func _written_at(screen: WgStudioBattleScreen, at: Vector2) -> Vector2:
	var made := screen._frame.label(screen, at, 0, HORIZONTAL_ALIGNMENT_LEFT, 10, "0", false, 16)
	var place := made.position
	made.free()
	return place


## A banner's place, background, text, text's place and colour, icon and
## icon's place.
func _banner_seen(banner: Control) -> Array:
	var text := banner.get_node(^"Text") as Label
	var icon := banner.get_node(^"Icon") as TextureRect
	return [
		banner.position,
		(banner.get_node(^"Background") as TextureRect).texture,
		text.text,
		text.position,
		_red_of(text),
		icon.texture,
		icon.position
	]


func test_an_ability_s_banner_is_the_reference_s_its_name_alone_by_its_pokemon_s_icon() -> void:
	_with_font()
	_icon = ImageTexture.create_from_image(Image.create(64, 32, false, Image.FORMAT_RGBA8))
	_world.species.find(&"plainmon").forms[0].pictures[&"icon"] = _icon
	var intimidate := WgAbility.new()
	intimidate.id = &"intimidate"
	intimidate.name = "Intimidate"
	_world.abilities.register(intimidate)
	var screen := _choosing()
	var banner := screen.get_node(screen.banners[0]) as Control
	assert_object(banner.get_script()).is_same(StudioBanner)
	assert_vector(banner.size).is_equal(Vector2(141, 36))
	assert_object(banner.get_theme_stylebox(&"panel")).is_instanceof(StyleBoxEmpty)
	# Under the box, as the engine's.
	assert_int(banner.get_index()).is_less(screen._node(screen.box).get_index())
	_show_banner(screen, screen.battle.active(0, 0), &"intimidate")
	# From the left edge, a whole pixel at a time.
	assert_float(banner.position.x).is_equal(-141.0)
	screen.advance(0.05)
	assert_float(banner.position.x).is_equal(-69.0)
	screen.advance(0.05)
	var seen := _banner_seen(banner)
	assert_object(seen[1]).is_same(_picture("battle/ability_bar_actor"))
	assert_object((seen[5] as AtlasTexture).atlas).is_same(_icon)
	assert_that((seen[5] as AtlasTexture).region).is_equal(Rect2(0, 0, 32, 32))
	seen[1] = null
	seen[5] = null
	assert_array(seen).is_equal(
		[
			Vector2(2, 59),
			null,
			"Intimidate",
			_written_at(screen, Vector2(14, 10)),
			_red(10),
			null,
			Vector2(107, 1)
		]
	)


func test_a_foe_s_banner_comes_from_the_right_its_icon_first() -> void:
	var screen := _choosing()
	var banner := screen.get_node(screen.item_banners[1]) as Control
	assert_object(banner.get_script()).is_same(StudioBanner)
	assert_int(banner.get_index()).is_less(screen._node(screen.box).get_index())
	_show_banner(screen, screen.battle.active(1, 0), &"potion", &"item")
	assert_float(banner.position.x).is_equal(320.0)
	screen.advance(0.05)
	assert_float(banner.position.x).is_equal(248.0)
	screen.advance(0.05)
	var seen := _banner_seen(banner)
	assert_object(seen[1]).is_same(_picture("battle/ability_bar_enemy"))
	assert_array([seen[0], seen[3], seen[6]]).is_equal(
		[Vector2(177, 145), _written_at(screen, Vector2(41, 10)), Vector2(2, 1)]
	)


func test_in_a_double_each_place_s_banner_a_partner_s_the_ally_s() -> void:
	var screen := _choosing(true)
	screen.battle.active(0, 1).trainer_index = 1
	for slot in 4:
		var battler := screen.battle.active(slot % 2, slot / 2)
		_show_banner(screen, battler, &"intimidate")
	screen.advance(0.1)
	var places := []
	for slot in 4:
		places.append((screen.get_node(screen.banners[slot]) as Control).position)
		places.append((screen.get_node(screen.item_banners[slot]) as Control).position)
	assert_array(places).is_equal(
		[
			Vector2(2, 59),
			Vector2(2, 59),
			Vector2(177, 115),
			Vector2(177, 115),
			Vector2(2, 94),
			Vector2(2, 94),
			Vector2(177, 150),
			Vector2(177, 150)
		]
	)
	var second := screen.get_node(screen.banners[2]) as Control
	assert_object(_banner_seen(second)[1]).is_same(_picture("battle/ability_bar_ally"))


## `key` pressed, then the time the buttons or the moves take to go out.
func _out(screen: WgBattleScreen, key: String) -> void:
	_world.press(key)
	screen.advance(Motion.SLIDE)


## FIGHT on the menu, the buttons gone out: the moves.
func _fight(screen: WgBattleScreen) -> void:
	_out(screen, "ui_accept")
	assert_str(screen.phase).is_equal(&"moves")
