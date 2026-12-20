extends GdUnitTestSuite

# Studio's world map (feature 38): the engine's world map drawn as the
# reference draws it; pictures made by the test, their sizes Studio's, the
# zoom's points those measured on the reference. Time is stepped by
# the test, a frame at a time.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")
const BattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const FRAME := 1.0 / 60.0
const DIRECTIONS: Array[String] = ["ui_up", "ui_down", "ui_left", "ui_right"]

var _world: World
var _folder: String


func before_test() -> void:
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["worldmap/background_animated", 336, 256],
		["worldmap/background_map", 320, 240],
		["worldmap/cursor", 8, 16],
		["worldmap/frame", 320, 240],
		["worldmap/zones", 40, 40],
		["worldmap/player_icons/default", 16, 16],
		["worldmap/player_icons/hero_01_red_m", 16, 18],
		["worldmap/pokemons_icons/243_0", 20, 20],
		["worldmap/icons/star", 12, 10],
		["pokedex/key_short", 160, 80],
	]:
		_save(picture[0], picture[1], picture[2])
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	Image.create(32, 3, false, Image.FORMAT_RGBA8).save_png(
		_world.sandbox.root + "skins/_colors.png"
	)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{"interface_folder": _folder, "skins_folder": _world.sandbox.root + "skins/"}
	)
	_world.screens.set_scene(
		&"world_map", "res://addons/wildgrass/studio/look/studio_world_map_screen.tscn"
	)
	var route := WgZone.new()
	route.id = &"route"
	route.name = "Route"
	route.world_maps.assign([&"main", &"small", &"large"])
	route.maps.assign([&"route"])
	route.encounters.assign([&"route_grass"])
	_world.zones.register(route)
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	_world.zones.register_world_map(_world_map(&"main", "Kanto", Vector2i(32, 21), cells))
	# Its picture narrower than its grid, by an odd count of pixels.
	_world.zones.register_world_map(
		_world_map(&"small", "Isles", Vector2i(16, 10), cells, Vector2i(121, 80))
	)
	_world.zones.register_world_map(_world_map(&"large", "Hoenn", Vector2i(64, 42), cells))
	var table := WgEncounterTable.new()
	table.id = &"route_grass"
	table.pokemon.append({"species": &"rattata", "min_level": 3})
	_world.encounters.register(table)
	for id: StringName in [&"rattata", &"zubat", &"raikou"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		form.pictures[&"icon"] = ImageTexture.create_from_image(
			Image.create(64, 32, false, Image.FORMAT_RGBA8)
		)
		form.pictures[&"character"] = "res://characters/243_0.png"
		species.forms.append(form)
		_world.species.register(species)
	var town_map := WgItem.new()
	town_map.id = &"town_map"
	town_map.icon = ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	_world.items.register(town_map)


func after_test() -> void:
	for action: String in DIRECTIONS:
		Input.action_release(action)
	_world.root.free()
	_world.cleanup()


func _save(picture: String, width: int, height: int) -> void:
	var path := _folder + "%s.png" % picture
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Image.create(width, height, false, Image.FORMAT_RGBA8).save_png(path)


## World map `id`, `size` cells, its picture as large unless `pixels`;
## the route's cells.
func _world_map(
	id: StringName, label: String, size: Vector2i, cells: Array[Vector2i], pixels := Vector2i.ZERO
) -> WgWorldMap:
	var picture := "worldmap/worldmaps/%s" % id
	var drawn := pixels if pixels != Vector2i.ZERO else size * 8
	_save(picture, drawn.x, drawn.y)
	var world_map := WgWorldMap.new()
	world_map.id = id
	world_map.name = label
	world_map.width = size.x
	world_map.image_path = _folder + picture + ".png"
	var grid: Array[StringName] = []
	grid.resize(size.x * size.y)
	grid.fill(&"")
	for cell in cells:
		grid[cell.y * size.x + cell.x] = &"route"
	world_map.grid.assign(grid)
	return world_map


## The town map on world map `id`, the player at `cell`.
func _open(id: StringName, cell: Vector2i) -> WgStudioWorldMapScreen:
	_world.zones.set_world_map_position(cell, id)
	var screen := _world.screens.open(&"world_map", {"mode": &"view"}) as WgStudioWorldMapScreen
	_world.screens.advance(1.0)
	return screen


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


## Where `path` stands on the screen: its place in the area, the area's
## corner added.
func _on_screen(screen: WgStudioWorldMapScreen, path: String) -> Vector2:
	return _node(screen, "Area").position + _node(screen, path).position


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## `count` frames; the cursor's place in the area after each.
static func _frames(screen: WgStudioWorldMapScreen, count: int) -> Array[Vector2]:
	var seen: Array[Vector2] = []
	for at in count:
		screen.advance(FRAME)
		seen.append((screen.get_node("Area/Cursor") as Control).position)
	return seen


func test_the_parts_stand_where_the_reference_puts_them() -> void:
	var screen := _open(&"main", Vector2i(3, 2))
	assert_object(_node(screen, "Area").position).is_equal(Vector2(49, 37))
	assert_object(_node(screen, "Area").size).is_equal(Vector2(257, 168))
	assert_bool(_node(screen, "Area").clip_contents).is_true()
	# The cursor: the first of its two drawings.
	var cursor := (_node(screen, "Area/Cursor") as TextureRect).texture as AtlasTexture
	assert_object(cursor.region).is_equal(Rect2(0, 0, 8, 8))
	# Under the frame: the background, its panel, the area; over it the info box.
	var order := screen.get_children().map(func(node: Node) -> String: return node.name)
	assert_int(order.find("Background")).is_less(order.find("Area"))
	assert_int(order.find("Area")).is_less(order.find("Frame"))
	assert_int(order.find("Frame")).is_less(order.find("Place"))
	# The keys: Studio's Y (cell 1) and X (cell 21) with their words.
	for spec: Array in [["NextKey", Vector2(40, 221), 1], ["ZoomKey", Vector2(190, 221), 21]]:
		var key := _node(screen, spec[0]) as TextureRect
		assert_object(key.position).is_equal(spec[1])
		assert_object((key.texture as AtlasTexture).region.position).is_equal(
			Vector2(spec[2] % 10, spec[2] / 10) * 16
		)
	assert_float(_node(screen, "NextWords").position.x).is_equal(60.0)
	assert_float(_node(screen, "ZoomWords").position.x).is_equal(210.0)
	# The zone named under the cursor; the region upper-case at its box's end.
	assert_str((_node(screen, "Place") as Label).text).is_equal("...")
	var region := _node(screen, "Region")
	assert_str((region.get_child(0) as Label).text).is_equal("KANTO")
	assert_float(region.position.x).is_equal(300.0 - Parts.bold_width(screen.look, "KANTO"))
	# The town map's icon, no species'.
	assert_object(_node(screen, "MapIcon").position).is_equal(Vector2(13, 106))
	assert_object((_node(screen, "MapIcon") as TextureRect).texture).is_not_null()
	assert_object((_node(screen, "Icon") as TextureRect).texture).is_null()
	assert_bool(_node(screen, "Unknown").visible).is_false()


func test_zoomed_out_the_area_shrinks_toward_its_middle_as_measured() -> void:
	var screen := _open(&"main", Vector2i(16, 10))
	# As measured on the reference: the cell (16, 10) at (177, 117), the map at (49, 37).
	assert_object(_on_screen(screen, "Area/Cursor")).is_equal(Vector2(177, 117))
	assert_object(_on_screen(screen, "Area/Map")).is_equal(Vector2(49, 37))
	_press("ui_focus_next")
	# Zoomed out: (177, 119), the map's corner at (113, 79), half size.
	assert_object(_on_screen(screen, "Area/Cursor")).is_equal(Vector2(177, 119))
	assert_object(_on_screen(screen, "Area/Map")).is_equal(Vector2(113, 79))
	assert_object(_node(screen, "Area/Map").scale).is_equal(Vector2(0.5, 0.5))
	assert_object(_node(screen, "Area/Cursor").scale).is_equal(Vector2(0.5, 0.5))
	# The cell (1, 0): its left half a pixel further, drawn on 113 + 4.
	assert_object(screen.shown_at(Vector2(8, 0))).is_equal(Vector2(68, 42))
	assert_object(screen.shown_at(Vector2(9, 1))).is_equal(Vector2(69, 43))
	# Back: the same image as before.
	_press("ui_focus_next")
	assert_object(_on_screen(screen, "Area/Cursor")).is_equal(Vector2(177, 117))
	assert_object(_on_screen(screen, "Area/Map")).is_equal(Vector2(49, 37))
	assert_object(_node(screen, "Area/Map").scale).is_equal(Vector2.ONE)


func test_a_map_smaller_than_the_room_is_centred_in_it() -> void:
	var screen := _open(&"small", Vector2i.ZERO)
	# 121 × 80 in 256 × 168: 67.5 rounded down as the reference's, 68; and 44.
	assert_object(_node(screen, "Area/Map").position).is_equal(Vector2(68, 44))
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(68, 44))
	# The cursor goes over the map's picture: 15 whole cells across, not
	# the grid's 16.
	assert_object(screen.cursor_limit()).is_equal(Vector2i(15, 10))


func test_on_a_larger_map_the_cursor_stays_120_right_and_76_down() -> void:
	var screen := _open(&"large", Vector2i(40, 30))
	assert_object(screen.origin).is_equal(Vector2i(200, 164))
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(120, 76))
	_press("ui_right")
	_frames(screen, 5)
	assert_object(screen.origin).is_equal(Vector2i(208, 164))
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(120, 76))
	# Within the map: at its right edge, the origin stops at 512 - 257.
	screen = _open(&"large", Vector2i(63, 41))
	assert_object(screen.origin).is_equal(Vector2i(255, 168))
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(249, 160))
	# At its left and top: the origin stops at 0.
	screen = _open(&"large", Vector2i(2, 2))
	assert_object(screen.origin).is_equal(Vector2i.ZERO)
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(16, 16))


func test_the_cursor_crosses_a_cell_in_five_frames_taking_no_key_meanwhile() -> void:
	var screen := _open(&"main", Vector2i(3, 2))
	_press("ui_right")
	# Read on the next frame; the cell crossed 2 pixels a frame.
	assert_object(screen.cursor).is_equal(Vector2i(3, 2))
	(
		assert_array(_frames(screen, 5).map(func(at: Vector2) -> float: return at.x))
		. is_equal([24.0, 26.0, 28.0, 30.0, 32.0])
	)
	assert_object(screen.cursor).is_equal(Vector2i(4, 2))
	# Pressed while it moves: not taken.
	_press("ui_right")
	_frames(screen, 2)
	_press("ui_down")
	_frames(screen, 5)
	assert_object(screen.cursor).is_equal(Vector2i(5, 2))


func test_held_the_directions_move_on_diagonals_too_down_and_left_first() -> void:
	var screen := _open(&"main", Vector2i(3, 2))
	Input.action_press("ui_right")
	_frames(screen, 10)
	# A cell every five frames.
	assert_object(screen.cursor).is_equal(Vector2i(5, 2))
	Input.action_press("ui_down")
	_frames(screen, 5)
	assert_object(screen.cursor).is_equal(Vector2i(6, 3))
	# Down before up; left before right with them.
	Input.action_press("ui_up")
	Input.action_press("ui_left")
	_frames(screen, 5)
	assert_object(screen.cursor).is_equal(Vector2i(5, 4))
	# Alone, right before left.
	Input.action_release("ui_up")
	Input.action_release("ui_down")
	_frames(screen, 5)
	assert_object(screen.cursor).is_equal(Vector2i(6, 4))
	# Within the map.
	for action: String in DIRECTIONS:
		Input.action_release(action)
	Input.action_press("ui_up")
	_frames(screen, 30)
	assert_object(screen.cursor).is_equal(Vector2i(6, 0))


func test_the_cursor_blinks_every_half_second_the_background_drifts() -> void:
	var screen := _open(&"main", Vector2i(3, 2))
	var cursor := (_node(screen, "Area/Cursor") as TextureRect).texture as AtlasTexture
	_frames(screen, 29)
	assert_float(cursor.region.position.y).is_equal(0.0)
	_frames(screen, 1)
	assert_float(cursor.region.position.y).is_equal(8.0)
	_frames(screen, 30)
	assert_float(cursor.region.position.y).is_equal(0.0)
	_frames(screen, 30)
	assert_float(cursor.region.position.y).is_equal(8.0)
	# Half a pixel a frame, round every 16 pixels.
	screen = _open(&"main", Vector2i(3, 2))
	var background := _node(screen, "Background")
	_frames(screen, 1)
	assert_object(background.position).is_equal(Vector2(-15.5, -15.5))
	_frames(screen, 31)
	assert_object(background.position).is_equal(Vector2.ZERO)
	_frames(screen, 1)
	assert_object(background.position).is_equal(Vector2(-15.5, -15.5))


func test_the_zones_each_their_cut_pulse_red() -> void:
	var raikou := _world.encounters.roaming.add(_world.pokemon.make(&"raikou", 40), [&"route"])
	var screen := _open(&"main", Vector2i(3, 2))
	var zones := _node(screen, "Area/Zones").get_children()
	assert_array(zones).has_size(3)
	# (0, 0): a zone below; (0, 1): above and right; (1, 1): left.
	(
		assert_array(
			zones.map(
				func(tile: TextureRect) -> Rect2: return (tile.texture as AtlasTexture).region
			)
		)
		. is_equal([Rect2(0, 8, 8, 8), Rect2(8, 24, 8, 8), Rect2(16, 32, 8, 8)])
	)
	var tint := (zones[0] as CanvasItem).material as ShaderMaterial
	var strength := func() -> float: return (tint.get_shader_parameter(&"tint") as Color).a
	_frames(screen, 1)
	assert_float(strength.call()).is_equal_approx(301.0 / 500.0, 0.0001)
	_frames(screen, 99)
	assert_float(strength.call()).is_equal_approx(400.0 / 500.0, 0.0001)
	_frames(screen, 101)
	assert_float(strength.call()).is_equal_approx(299.0 / 500.0, 0.0001)
	_frames(screen, 1)
	assert_float(strength.call()).is_equal_approx(300.0 / 500.0, 0.0001)
	# Raikou's icon, by its sheet's name, centred on its cell.
	var icon := _node(screen, "Area/Markers").get_children()[1] as Control
	var cell: Vector2i = screen.roamers[0]["cell"]
	assert_object(screen.roamers[0]["roamer"]).is_same(raikou)
	assert_object(icon.position).is_equal(Vector2(cell * 8) - Vector2(6, 6))


func test_in_fly_the_zones_one_may_fly_to_pulse_purple() -> void:
	var route := _world.zones.find(&"route")
	route.fly_point = {"map": &"route", "cell": Vector2i(1, 1)}
	_world.zones.restore({"visited_zones": ["route"]})
	_world.zones.set_world_map_position(Vector2i(3, 2), &"main")
	var screen := _world.screens.open(&"world_map", {"mode": &"fly"}) as WgStudioWorldMapScreen
	_world.screens.advance(1.0)
	var zones := _node(screen, "Area/Zones").get_children()
	assert_array(zones).has_size(3)
	var tint := (zones[0] as CanvasItem).material as ShaderMaterial
	_frames(screen, 1)
	var color := tint.get_shader_parameter(&"tint") as Color
	assert_array([color.r, color.g, color.b]).is_equal([1.0, 0.0, 1.0])
	assert_float(color.a).is_equal_approx(302.0 / 600.0, 0.0001)
	_frames(screen, 99)
	color = tint.get_shader_parameter(&"tint") as Color
	assert_float(color.a).is_equal_approx(500.0 / 600.0, 0.0001)


func test_the_player_s_marker_its_look_s_and_a_script_s_by_their_origins() -> void:
	_world.story.set_value(BattlePlayer.APPEARANCE_SET, "hero_01_red")
	_world.zones.add_world_map_marker(&"star", &"main", Vector2i(5, 5))
	_world.zones.add_world_map_marker(&"star", &"main", Vector2i(6, 6), &"right", &"down")
	_world.zones.add_world_map_marker(&"star", &"main", Vector2i(7, 7), &"left", &"up")
	var screen := _open(&"main", Vector2i(3, 2))
	var player := _node(screen, "Area/Markers/Player") as TextureRect
	assert_object(player.size).is_equal(Vector2(16, 18))
	assert_object(player.position).is_equal(Vector2(24 - 4, 16 - 5))
	var stars := _node(screen, "Area/Markers").get_children().slice(1)
	(
		assert_array(stars.map(func(star: Control) -> Vector2: return star.position))
		. is_equal([Vector2(38, 39), Vector2(44, 46), Vector2(56, 56)])
	)
	# The player's marker on the player's world map only.
	screen.show_map(&"small")
	assert_bool(player.visible).is_false()


func test_a_species_habitat_shows_at_once_its_icon_unknown_without_a_zone() -> void:
	_world.zones.set_world_map_position(Vector2i(3, 2), &"main")
	var screen := (
		_world.screens.open(&"world_map", {"mode": &"habitat", "species": &"rattata"})
		as WgStudioWorldMapScreen
	)
	assert_float(screen.crossfade).is_equal(0.0)
	assert_bool(_node(screen, "Unknown").visible).is_false()
	# Its icon, 32 × 32 a drawing, its middle at (28, 123); a drawing every 10 frames.
	var icon := _node(screen, "Icon") as TextureRect
	assert_object(icon.position).is_equal(Vector2(12, 107))
	assert_object((icon.texture as AtlasTexture).region).is_equal(Rect2(0, 0, 32, 32))
	_frames(screen, 10)
	assert_object((icon.texture as AtlasTexture).region).is_equal(Rect2(32, 0, 32, 32))
	assert_object((_node(screen, "MapIcon") as TextureRect).texture).is_null()
	screen.close()
	screen = (
		_world.screens.open(&"world_map", {"mode": &"habitat", "species": &"zubat"})
		as WgStudioWorldMapScreen
	)
	assert_bool(_node(screen, "Unknown").visible).is_true()
	assert_object(_node(screen, "Unknown").position).is_equal(Vector2(76, 77))
	assert_object(_node(screen, "Unknown").size).is_equal(Vector2(200, 30))
	# In view, a crossfade of 16 frames.
	screen.close()
	assert_float(_open(&"main", Vector2i.ZERO).crossfade).is_equal_approx(16.0 / 60.0, 0.0001)


func test_a_species_habitat_s_icon_is_its_form_and_gender_s() -> void:
	var rattata := _world.species.find(&"rattata")
	var other := WgSpeciesForm.new()
	other.form = 1
	var sheets: Array[Texture2D] = []
	for width: int in [96, 128]:
		sheets.append(
			ImageTexture.create_from_image(Image.create(width, 32, false, Image.FORMAT_RGBA8))
		)
	other.pictures[&"icon"] = sheets[0]
	other.pictures[&"icon_female"] = sheets[1]
	rattata.forms.append(other)
	var icons: Array[Texture2D] = []
	for gender: bool in [false, true]:
		var screen := _world.screens.open(
			&"world_map", {"mode": &"habitat", "species": &"rattata", "form": 1, "female": gender}
		)
		icons.append(((_node(screen, "Icon") as TextureRect).texture as AtlasTexture).atlas)
		screen.close()
	assert_array(icons).is_equal(sheets)


func test_studio_s_entry_opens_its_species_habitat_at_once_cancel_comes_back() -> void:
	_world.screens.set_scene(
		&"pokedex_entry", "res://addons/wildgrass/studio/look/studio_pokedex_entry_screen.tscn"
	)
	var row := {"species": &"rattata", "form": 0, "number": 19, "seen": true, "caught": false}
	var entry := _world.screens.open(&"pokedex_entry", {"rows": [row], "index": 0})
	_world.screens.advance(1.0)
	_press("ui_accept")
	var screen := _world.screens.top() as WgStudioWorldMapScreen
	assert_object(screen).is_not_null()
	assert_str(screen.mode).is_equal("habitat")
	assert_str(screen.species).is_equal("rattata")
	assert_float(screen.crossfade).is_equal(0.0)
	_press("ui_cancel")
	_world.screens.advance(1.0)
	assert_object(_world.screens.top()).is_same(entry)


## The pointer onto `at` in the area.
static func _onto(screen: WgStudioWorldMapScreen, at: Vector2) -> void:
	Mouse.move_onto(screen.get_node("Area/Pointer") as Control, at)


func test_the_pointer_puts_the_cursor_on_the_cell_under_it_at_once_the_map_still() -> void:
	var screen := _open(&"large", Vector2i(40, 30))
	assert_that(_node(screen, "Area/Pointer").get_rect()).is_equal(Rect2(0, 0, 257, 168))
	_onto(screen, Vector2(1, 1))
	# The origin at (200, 164): the cell (25, 20), shown at once.
	assert_object(screen.cursor).is_equal(Vector2i(25, 20))
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(0, -4))
	assert_object(screen.origin).is_equal(Vector2i(200, 164))
	_frames(screen, 5)
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(0, -4))
	assert_object(screen.origin).is_equal(Vector2i(200, 164))
	# A move under way: stopped, the cursor on the cell pointed.
	_press("ui_right")
	_frames(screen, 2)
	_onto(screen, Vector2(250, 160))
	assert_object(screen.cursor).is_equal(Vector2i(56, 40))
	assert_int(screen.move_step).is_equal(-1)
	assert_object(_node(screen, "Area/Cursor").position).is_equal(Vector2(248, 156))
	# On the cell a move goes to: the move goes on.
	_press("ui_left")
	_frames(screen, 1)
	# The move brought the origin to the map's corner, (255, 168).
	assert_object(screen.origin).is_equal(Vector2i(255, 168))
	_onto(screen, Vector2(55 * 8 - 255 + 1, 40 * 8 - 168 + 1))
	assert_object(screen.cursor).is_equal(Vector2i(55, 40))
	assert_int(screen.move_step).is_equal(1)
	# Zoomed out: toward the area's middle, at half size.
	_press("ui_focus_next")
	_onto(screen, Vector2(64.5 + 10, 42.5 + 10))
	assert_object(screen.cursor).is_equal(Vector2i(34, 23))


func test_on_a_small_map_the_pointer_reads_only_its_picture_s_cells() -> void:
	var screen := _open(&"small", Vector2i.ZERO)
	# Centred at (68, 44); 15 cells across, 10 down.
	_onto(screen, Vector2(68 + 25, 44 + 1))
	assert_object(screen.cursor).is_equal(Vector2i(3, 0))
	assert_str((_node(screen, "Place") as Label).text).is_equal(screen.place_name())
	for at: Vector2 in [Vector2(67, 50), Vector2(68 + 120, 50), Vector2(70, 43), Vector2(70, 124)]:
		_onto(screen, at)
		assert_object(screen.cursor).is_equal(Vector2i(3, 0))
	_onto(screen, Vector2(68 + 119, 44 + 79))
	assert_object(screen.cursor).is_equal(Vector2i(14, 9))


func test_a_click_is_confirm_on_the_cell_the_right_button_cancel() -> void:
	var screen := _open(&"main", Vector2i(3, 2))
	var taken: Array[bool] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: taken.append(event.has_meta(&"quiet"))
	)
	var part := _node(screen, "Area/Pointer")
	Mouse.press_on(part, Vector2(41, 9))
	assert_object(screen.cursor).is_equal(Vector2i(5, 1))
	# In the town map, quiet, as the key.
	assert_array(taken).is_equal([true])
	assert_bool(_key(MOUSE_BUTTON_WHEEL_DOWN)).is_false()
	assert_object(screen.cursor).is_equal(Vector2i(5, 1))
	assert_array(taken).is_equal([true])
	assert_bool(_key(MOUSE_BUTTON_RIGHT)).is_true()
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()


## The pointer's `button` as the engine gives it; true if taken.
func _key(button: MouseButton) -> bool:
	return Mouse.key(_world.screens, _world.dialogue, button)
