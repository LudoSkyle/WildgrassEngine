extends GdUnitTestSuite

# Studio's place banner (feature 30): the reference's map panel, its
# background, name, colour and movement; pictures made by the test.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const StudioBanner := preload("res://addons/wildgrass/studio/look/studio_location_banner.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	Image.create(160, 28, false, Image.FORMAT_RGBA8).save_png(skins + "pannel_4.png")
	Image.create(120, 24, false, Image.FORMAT_RGBA8).save_png(skins + "panel_7.png")
	Image.create(100, 24, false, Image.FORMAT_RGBA8).save_png(skins + "pannel_7.png")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(skins + "_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json("config/look.json", {"skins_folder": skins})
	_world.screens.set_scene(
		&"location_banner", "res://addons/wildgrass/studio/look/studio_location_banner.tscn"
	)
	var build := MapBuilder.new(_world.sandbox)
	for spec: Array in [
		[&"route", "Seaside Route", &"panel_4"], [&"cave", "\\c[3]Rocky Cavern", &"panel_7"]
	]:
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.name = spec[1]
		zone.banner = spec[2]
		_world.zones.register(zone)
		var map := build.map(spec[0], Vector2i(4, 4))
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		build.save(String(spec[0]), map)
	_world.maps.traveller = Node2D.new()


func after_test() -> void:
	if _world.maps.traveller.get_parent() == null:
		_world.maps.traveller.free()
	_world.root.free()
	_world.cleanup()


func _look() -> WgStudioLookConfig:
	return _world.config.get_config(&"look") as WgStudioLookConfig


func test_its_background_and_name_in_colour_10_moving_down_a_pixel_at_a_time() -> void:
	await _world.maps.go_to(&"route", &"Spawn")
	var banner := _world.zones.banner
	assert_object(banner).is_instanceof(StudioBanner)
	var panel := banner.get_node("Panel") as Control
	var back := panel.get_node("Background") as TextureRect
	var written := panel.get_node("Name") as Label
	(
		assert_array(
			[
				back.texture.get_size(),
				panel.size,
				written.text,
				written.horizontal_alignment,
				written.position.x,
				written.size.x
			]
		)
		. is_equal(
			[
				Vector2(160, 28),
				Vector2(160, 28),
				"Seaside Route",
				# Centred by its ink across the background (no font here: no
				# ink, half of 160).
				HORIZONTAL_ALIGNMENT_LEFT,
				80.0,
				160.0
			]
		)
	)
	assert_float(written.get_theme_color(&"font_color").r).is_equal_approx(10 / 32.0, 0.01)
	# From (2, -30) down 32 pixels in 0.54 s, whole pixels, 1.5 s, back up.
	var places := [panel.position]
	for step: float in [0.1, 0.17, 0.27, 1.49, 0.01, 0.27, 0.27]:
		banner.advance(step)
		places.append(panel.position)
	# 0.1 s in: 5.9 pixels down, -24.07 written -24, as the reference's.
	assert_array(places).is_equal(
		[
			Vector2(2, -30),
			Vector2(2, -24),
			Vector2(2, -14),
			Vector2(2, 2),
			Vector2(2, 2),
			Vector2(2, 2),
			Vector2(2, -14),
			Vector2(2, -30)
		]
	)
	assert_bool(banner.is_showing()).is_false()


func test_panel_first_then_pannel_and_a_colour_code_in_the_name() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	var panel := _world.zones.banner.get_node("Panel") as Control
	var written := panel.get_node("Name") as Label
	(
		assert_array(
			[(panel.get_node("Background") as TextureRect).texture.get_width(), written.text]
		)
		. is_equal([120, "Rocky Cavern"])
	)
	assert_float(written.get_theme_color(&"font_color").r).is_equal_approx(3 / 32.0, 0.01)
	assert_object(StudioBanner.background(_look(), &"panel_4")).is_not_null()
	assert_object(StudioBanner.background(_look(), &"panel_9")).is_null()


func test_its_backgrounds_are_read_as_the_game_starts() -> void:
	StudioBanner._prepare(_world.services)
	var skins := _look().skins_folder
	(
		assert_array(
			[
				_look().built.has("picture " + skins + "pannel_4.png"),
				_look().built.has("picture " + skins + "panel_7.png"),
				_look().built.has("picture " + skins + "_colors.png")
			]
		)
		. is_equal([true, true, false])
	)


func test_its_bottom_once_down_for_what_stands_below_it() -> void:
	await _world.maps.go_to(&"route", &"Spawn")
	# From -30, 32 pixels down, 28 high.
	assert_float(_world.zones.banner.rest_bottom()).is_equal(30.0)
