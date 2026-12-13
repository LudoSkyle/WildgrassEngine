extends GdUnitTestSuite

# Mega Evolution on Studio's battle screen (feature 33, step 11): the Mega
# button where the reference puts it, lit once asked; the reference's
# animation over the Pokémon, its pictures copied by the importer.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Motion := preload("res://addons/wildgrass/studio/look/studio_battle_motion.gd")
const Mega := preload("res://addons/wildgrass/studio/look/studio_battle_mega.gd")

var _world: World
var _forms: Array[ImageTexture] = []


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	_forms.clear()
	var species := WgSpecies.new()
	species.id = &"megamon"
	species.name = "Megamon"
	for form_id: int in [0, 30]:
		var form := WgSpeciesForm.new()
		form.form = form_id
		form.types.assign([&"normal"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100
		if form_id == 0:
			form.evolutions.append(
				{"species": &"", "form": 30, "conditions": [{"type": "mega", "value": "megastone"}]}
			)
		form.female_rate = -1.0
		var picture := ImageTexture.create_from_image(
			Image.create(8 + form_id, 8, false, Image.FORMAT_RGBA8)
		)
		form.pictures[&"front"] = picture
		form.pictures[&"back"] = picture
		_forms.append(picture)
		species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"mega_bracelet", &"megastone"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		item.data = {"allows_mega": id == &"mega_bracelet"}
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func _picture(picture_name: String) -> Texture2D:
	return Look.picture(_look(), _look().interface_folder, picture_name)


## The screen on the moves, the player's Megamon holding its stone, the bag
## the Mega Bracelet if `bracelet`.
func _on_the_moves(bracelet := true) -> WgStudioBattleScreen:
	if bracelet:
		_world.bag.add(&"mega_bracelet")
	_world.add_party([_world.make(&"megamon", [&"tackle"], 30, {"held_item": &"megastone"})])
	var battle := _world.wild(_world.make(&"plainmon", [&"splash"], 5))
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	_world.press("ui_accept")
	screen.advance(Motion.SLIDE)
	assert_str(screen.phase).is_equal(&"moves")
	return screen


## The animation's pictures, small: a sheet's cell 4 by 4.
func _with_animation() -> void:
	var folder := _world.sandbox.root + "graphics/animations/mega-evolution/"
	DirAccess.make_dir_recursive_absolute(folder)
	for file: String in [
		"mega-evolution",
		"mega-evolution-1",
		"mega-evolution-2",
		"mega-evolution-3",
		"mega-evolution-ring",
		"mega-evolution-star",
		"icon_mega",
	]:
		Image.create(32, 32, false, Image.FORMAT_RGBA8).save_png(folder + file + ".png")


func test_the_mega_button_stands_where_the_reference_puts_it_lit_once_asked() -> void:
	var screen := _on_the_moves()
	# The moves in their place.
	screen.advance(0.0)
	screen.advance(0.1)
	var button := screen.get_node(screen.mega_button) as TextureRect
	assert_bool(button.visible).is_true()
	assert_vector(button.global_position).is_equal(Vector2(2, 183))
	assert_object(button.texture).is_same(_picture("battle/button_mega"))
	var key := button.get_node(^"Key") as TextureRect
	assert_object((key.texture as AtlasTexture).atlas).is_same(_picture("pokedex/key_short"))
	assert_vector(key.position).is_equal(Vector2(3, 9))
	assert_that((key.texture as AtlasTexture).region).is_equal(Rect2(16, 0, 16, 16))
	var word := button.get_node(^"Word") as Label
	assert_str(word.text).is_equal("Mega Evolution")
	assert_float(word.position.x).is_equal(23.0)
	var palette := Image.load_from_file(_world.sandbox.root + "skins/_colors.png")
	assert_int(word.get_theme_color(&"font_color").r8).is_equal(palette.get_pixel(10, 1).r8)
	_world.press("ui_focus_prev")
	assert_object(button.texture).is_same(_picture("battle/button_mega_activated"))
	assert_float(button.modulate.a).is_equal(1.0)
	_world.press("ui_focus_prev")
	assert_object(button.texture).is_same(_picture("battle/button_mega"))


func test_without_the_bracelet_no_mega_button() -> void:
	var screen := _on_the_moves(false)
	assert_bool((screen.get_node(screen.mega_button) as CanvasItem).visible).is_false()


func test_the_mega_evolution_plays_the_reference_s_animation_then_cries() -> void:
	_with_animation()
	var screen := _on_the_moves()
	var own: WgBattler = screen.battle.sides[0][0]
	own.change_form(30)
	var event := WgBattleEvent.of(&"form", own)
	event.what = &"mega"
	_world.fake_audio.played.clear()
	var done := [false]
	var playing := func() -> void:
		await screen._change_form(event)
		done[0] = true
	playing.call()
	assert_array(_world.fake_audio.played).is_equal(["play mega_evolve"])
	var layer := screen.get_node(^"MegaEvolution") as Node2D
	assert_vector(layer.position).is_equal(screen._anchor(0))
	var sheet := layer.get_child(0) as Sprite2D
	assert_vector(sheet.scale).is_equal(Vector2(2, 2))
	assert_vector(sheet.position).is_equal(Vector2(-128, -180))
	assert_int(sheet.hframes * sheet.vframes).is_equal(64)
	# Its first sheet's 64 cells in 0.8 s, the Pokémon's old picture under it.
	var folder := _look().interface_folder.path_join("../animations/mega-evolution").simplify_path()
	assert_object(sheet.texture).is_same(Look.picture(_look(), folder, "mega-evolution"))
	screen.advance(0.4)
	assert_int(sheet.frame).is_equal(32)
	# The second, its last row left out, in 0.7 s.
	screen.advance(0.4)
	assert_object(sheet.texture).is_same(Look.picture(_look(), folder, "mega-evolution-1"))
	assert_int(sheet.frame).is_equal(0)
	screen.advance(0.35)
	assert_int(sheet.frame).is_equal(28)
	# The third, two rows left out, in 0.6 s.
	screen.advance(0.35)
	assert_object(sheet.texture).is_same(Look.picture(_look(), folder, "mega-evolution-2"))
	screen.advance(0.3)
	assert_int(sheet.frame).is_equal(24)
	assert_object(screen._picture(0).texture).is_same(_forms[0])
	# The last, half its rows left out, over its new picture, with the
	# stars, the ring and the icon.
	screen.advance(0.3)
	assert_object(sheet.texture).is_same(Look.picture(_look(), folder, "mega-evolution-3"))
	assert_object(screen._picture(0).texture).is_same(_forms[1])
	screen.advance(0.25)
	assert_int(sheet.frame).is_equal(16)
	var ring := layer.get_child(1) as Sprite2D
	var stars := layer.get_child(2) as Sprite2D
	var icon := layer.get_child(3) as Sprite2D
	assert_vector(ring.offset).is_equal(Vector2(-95, -148))
	assert_vector(icon.offset).is_equal(Vector2(-128, -140))
	assert_float(stars.modulate.a).is_equal_approx(0.0, 0.001)
	assert_float(ring.scale.x).is_equal_approx(1.6, 0.001)
	assert_float(ring.modulate.a).is_equal_approx(0.0, 0.001)
	assert_float(icon.modulate.a).is_equal_approx(5.0 / 6.0, 0.001)
	assert_bool(done[0]).is_false()
	screen.advance(1.25)
	assert_bool(done[0]).is_true()
	assert_array(_world.fake_audio.played).is_equal(["play mega_evolve", "cry megamon"])
	assert_bool(is_instance_valid(layer) and not layer.is_queued_for_deletion()).is_false()


func test_without_its_pictures_the_engine_s_form_change() -> void:
	var screen := _on_the_moves()
	var own: WgBattler = screen.battle.sides[0][0]
	own.change_form(30)
	var event := WgBattleEvent.of(&"form", own)
	event.what = &"mega"
	_world.fake_audio.played.clear()
	await screen._change_form(event)
	assert_object(screen._picture(0).texture).is_same(_forms[1])
	assert_array(_world.fake_audio.played).is_equal(["play mega_evolve", "cry megamon"])
	assert_object(screen.get_node_or_null(^"MegaEvolution")).is_null()


func test_the_importer_copies_the_animation_s_pictures() -> void:
	_with_animation()
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(
			Array(DirAccess.get_files_at(_world.sandbox.root + "game/animations/mega-evolution/"))
		)
		. contains_exactly_in_any_order(
			[
				"icon_mega.png",
				"mega-evolution-1.png",
				"mega-evolution-2.png",
				"mega-evolution-3.png",
				"mega-evolution-ring.png",
				"mega-evolution-star.png",
				"mega-evolution.png",
			]
		)
	)
