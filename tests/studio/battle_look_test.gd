extends GdUnitTestSuite

# Studio's battle screen (feature 33, step 9): the engine's battle screen
# drawn as the reference draws it; pictures made by the test, their sizes
# Studio's, and the colours' palette. Its box, its bars and its buttons.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Bar := preload("res://addons/wildgrass/studio/look/studio_battle_bar.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

const SCENE := "res://addons/wildgrass/studio/look/studio_battle_screen.tscn"

var _world: World
## What the screen showed, by moment.
var _seen := {}


func before_test() -> void:
	_seen.clear()
	_world = World.new(self)
	var folder := _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["battle/actions_en", 288, 27],
		["battle/actions_fr", 288, 27],
		["battle/arrow", 16, 14],
		["battle/battlebar_actor", 134, 40],
		["battle/battlebar_ally", 134, 40],
		["battle/battlebar_enemy", 134, 32],
		["battle/battlebar_en", 108, 6],
		["battle/battlebar_fr", 108, 6],
		["battle/battlebar_exp", 90, 4],
		["battle/bars_hp", 92, 28],
		["battle/bars_exp", 88, 4],
		["battle/ball", 10, 10],
		["battlebar_gender", 21, 10],
		["statutsen", 25, 100],
		["shiny", 9, 9],
	]:
		var path := folder + "%s.png" % picture[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8).save_png(path)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(320, 50, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/message_box.png"
	)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(&"battle", SCENE)


func after_test() -> void:
	_end_choice()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


## A battle left at the player's choice ends first: the choice's coroutine,
## waiting for the pick, would outlive the screen and the test, and Godot
## would crash as it ends. Over, each choice cancelled gives up.
func _end_choice() -> void:
	var screen := _world.battle_screen()
	if screen == null:
		return
	screen.battle.result = &"fled"
	for _step in 3:
		if screen.phase in [&"menu", &"moves", &"targets"]:
			screen.picked.emit(-1)


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _picture(picture_name: String) -> Texture2D:
	return Look.picture(_look(), _look().interface_folder, picture_name)


## The screen opened on a wild battle against a level 5 Flamon, run until
## the player chooses.
func _choosing(double := false) -> WgStudioBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var foes := [_world.make(&"flamon", [&"tackle"], 5)]
	if double:
		_world.add_party([_world.make(&"aquamon", [&"tackle"], 30)])
		foes.append(_world.make(&"birdmon", [&"tackle"], 5))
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
				if screen.phase == &"playing":
					boxes.append(
						[
							screen._node(screen.box).visible,
							screen._bar(0).visible or screen._bar(1).visible
						]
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
	own.show_hp(0)
	assert_that((fill.texture as AtlasTexture).region.size.x).is_equal(0.0)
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


func test_the_importer_copies_the_battle_screen_s_pictures() -> void:
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/battle/")))
		. contains_exactly_in_any_order(
			[
				"actions_en.png",
				"actions_fr.png",
				"arrow.png",
				"ball.png",
				"bars_exp.png",
				"bars_hp.png",
				"battlebar_actor.png",
				"battlebar_ally.png",
				"battlebar_en.png",
				"battlebar_enemy.png",
				"battlebar_exp.png",
				"battlebar_fr.png",
			]
		)
	)


func test_without_studio_s_message_box_skin_the_window_is_empty() -> void:
	DirAccess.remove_absolute(_world.sandbox.root + "skins/message_box.png")
	var screen := _choosing()
	var window := screen.get_node(screen.message).get_node(^"Window") as Panel
	assert_object(window.get_theme_stylebox(&"panel")).is_instanceof(StyleBoxEmpty)


func test_the_moves_keep_the_engine_s_cursor_beside_the_move() -> void:
	var screen := _choosing()
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"moves")
	screen._show_cursor(screen.move_cursor, screen.move_labels, 3)
	var cursor := screen.get_node(screen.move_cursor) as Control
	var label := screen.get_node(screen.move_labels[3]) as Control
	assert_that(cursor.position).is_equal(label.position - Vector2(cursor.size.x, 0))
	assert_that((screen.get_node(screen.menu_cursor) as Control).position).is_equal(
		Vector2(162, 178 - 188)
	)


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
