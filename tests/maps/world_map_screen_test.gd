extends GdUnitTestSuite

# The world map screen (feature 38) in Godot's theme: where a species lives
# from its Pokédex entry, the town map with the roamers and a script's
# markers, its keys and their sounds, as the reference.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)
	for spec: Array in [
		[&"town", [&"north"], [&"town"], []],
		[&"route", [&"north", &"south"], [&"route"], [&"route_grass"]],
		[&"cave", [&"south"], [&"cave"], [&"cave_dark"]],
		[&"lake", [], [&"lake"], [&"lake_water"]],
	]:
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.name = String(spec[0]).capitalize()
		zone.world_maps.assign(spec[1])
		zone.maps.assign(spec[2])
		zone.encounters.assign(spec[3])
		_world.zones.register(zone)
	var north := _world_map(&"north", 4, [&"", &"town", &"town", &"route", &"", &"", &"", &""])
	north.name = "North"
	_world.zones.register_world_map(north)
	var south := _world_map(&"south", 2, [&"cave", &"lake", &"route", &"cave"])
	south.name = "South"
	_world.zones.register_world_map(south)
	for spec: Array in [
		[&"route_grass", [&"rattata"]],
		[&"cave_dark", [&"rattata", &"zubat"]],
		[&"lake_water", [&"magikarp"]],
	]:
		var table := WgEncounterTable.new()
		table.id = spec[0]
		for species: StringName in spec[1]:
			table.pokemon.append({"species": species, "min_level": 3})
		_world.encounters.register(table)
	for id: StringName in [&"latias", &"rattata", &"zubat", &"magikarp"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		species.forms.append(form)
		_world.species.register(species)
	var build := MapBuilder.new(_world.sandbox)
	for id: StringName in [&"town", &"route", &"cave", &"lake"]:
		var map := build.map(id, Vector2i(4, 4))
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		build.save(String(id), map)
	_world.maps.traveller = Node2D.new()


func after_test() -> void:
	if _world.maps.traveller.get_parent() == null:
		_world.maps.traveller.free()
	_world.root.free()
	_world.cleanup()


func _world_map(id: StringName, width: int, grid: Array) -> WgWorldMap:
	var world_map := WgWorldMap.new()
	world_map.id = id
	world_map.width = width
	world_map.grid.assign(grid)
	return world_map


func _open(args: Dictionary) -> WgWorldMapScreen:
	return _world.screens.open(&"world_map", args) as WgWorldMapScreen


## Presses `action`; true if it was taken quietly.
func _press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)
	return event.has_meta(&"quiet")


func _label(screen: Node, path: String) -> Label:
	return screen.get_node(path) as Label


## The cells drawn, in grid cells.
func _cells(screen: WgWorldMapScreen) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for square: Control in screen.get_node("Area/Layers/Cells").get_children():
		found.append(Vector2i(square.position / screen.cell_size))
	return found


func _entry() -> WgPokedexEntryScreen:
	var row := {"species": &"rattata", "form": 0, "number": 19, "seen": true, "caught": false}
	return (
		_world.screens.open(&"pokedex_entry", {"rows": [row], "index": 0}) as WgPokedexEntryScreen
	)


func test_a_species_habitat_opens_on_the_world_map_it_lives_on_best() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _open({"mode": &"habitat", "species": &"rattata"})
	# The cave and the route on the south: the south, not the player's.
	assert_str(screen.world_map.id).is_equal("south")
	assert_array(_cells(screen)).is_equal([Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)])
	assert_object(screen.cursor).is_equal(Vector2i.ZERO)
	assert_bool((screen.get_node("Area/Layers/Player") as Control).visible).is_false()
	assert_str(_label(screen, "Region").text).is_equal("South")
	assert_str(_label(screen, "Place").text).is_equal("Cave")
	assert_bool(_label(screen, "Unknown").visible).is_false()


func test_a_species_living_on_no_cell_of_it_shows_unknown_zone() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _open({"mode": &"habitat", "species": &"magikarp"})
	# The lake is on no world map: the player's, with no cell.
	assert_str(screen.world_map.id).is_equal("north")
	assert_array(_cells(screen)).is_empty()
	assert_bool(_label(screen, "Unknown").visible).is_true()
	assert_str(_label(screen, "Unknown").text).is_equal("Unknown Zone")
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))
	assert_bool((screen.get_node("Area/Layers/Player") as Control).visible).is_true()


func test_the_next_key_goes_to_the_next_world_map_visited_its_cells_shown_again() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	var screen := _open({"mode": &"habitat", "species": &"zubat"})
	assert_str(screen.world_map.id).is_equal("south")
	# No other visited: it stays.
	assert_bool(_press("ui_focus_prev")).is_true()
	assert_str(screen.world_map.id).is_equal("south")
	screen.close()
	await _world.maps.go_to(&"town", &"Spawn")
	screen = _open({"mode": &"habitat", "species": &"zubat"})
	assert_bool(_label(screen, "Unknown").visible).is_false()
	_press("ui_focus_prev")
	assert_str(screen.world_map.id).is_equal("north")
	assert_bool(_label(screen, "Unknown").visible).is_true()
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))
	_press("ui_focus_prev")
	assert_str(screen.world_map.id).is_equal("south")


func test_the_cursor_moves_a_cell_within_the_map_naming_its_zone_quietly() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _open({"mode": &"view"})
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))
	assert_bool(_press("ui_up")).is_true()
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))
	_press("ui_right")
	_press("ui_right")
	assert_str(_label(screen, "Place").text).is_equal("Route")
	_press("ui_right")
	assert_object(screen.cursor).is_equal(Vector2i(3, 0))
	_press("ui_down")
	_press("ui_down")
	assert_object(screen.cursor).is_equal(Vector2i(3, 1))
	assert_str(_label(screen, "Place").text).is_equal("...")
	_press("ui_left")
	assert_object((screen.get_node("Area/Layers/Cursor") as Control).position).is_equal(
		Vector2(16, 8)
	)


func test_the_zoom_key_halves_the_map_and_back_quietly() -> void:
	var screen := _open({"mode": &"view"})
	var layers := screen.get_node("Area/Layers") as Control
	assert_bool(_press("ui_focus_next")).is_true()
	assert_object(layers.scale).is_equal(Vector2(0.5, 0.5))
	_press("ui_focus_next")
	assert_object(layers.scale).is_equal(Vector2.ONE)
	screen.zoom_action = ""
	_press("ui_focus_next")
	assert_object(layers.scale).is_equal(Vector2.ONE)


func test_in_habitat_cancel_and_confirm_sound_in_view_they_do_not() -> void:
	var screen := _open({"mode": &"habitat", "species": &"rattata"})
	assert_bool(_press("ui_accept")).is_false()
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_press("ui_cancel")).is_false()
	assert_bool(screen.is_closed()).is_true()
	screen = _open({"mode": &"view"})
	assert_bool(_press("ui_accept")).is_true()
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_press("ui_cancel")).is_true()
	assert_bool(screen.is_closed()).is_true()


func test_the_town_map_spots_every_roamer_and_shows_each_one_s_zone_and_icon() -> void:
	_world.species.find(&"latias").forms[0].pictures[&"icon"] = (ImageTexture.create_from_image(
		Image.create(16, 16, false, Image.FORMAT_RGBA8)
	))
	var roaming := _world.encounters.roaming
	var latias := roaming.add(_world.pokemon.make(&"latias", 40), [&"cave"])
	var other := roaming.add(_world.pokemon.make(&"zubat", 9), [&"lake"])
	# One more in the cave, one in a town of another world map.
	roaming.add(_world.pokemon.make(&"rattata", 5), [&"cave"])
	roaming.add(_world.pokemon.make(&"rattata", 6), [&"town"])
	await _world.maps.go_to(&"cave", &"Spawn")
	var screen := _open({"mode": &"view"})
	assert_bool(latias.spotted).is_true()
	assert_bool(other.spotted).is_true()
	assert_str(screen.world_map.id).is_equal("south")
	# Latias's cave, then the Zubat's lake, each cell once; the town's is not here.
	assert_array(_cells(screen)).is_equal([Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)])
	assert_array(screen.roamers).has_size(3)
	assert_array([Vector2i(0, 0), Vector2i(1, 1)]).contains([screen.roamers[0]["cell"]])
	# Only Latias has an icon: centred on its cell.
	var icons := screen.get_node("Area/Layers/Markers").get_children()
	assert_array(icons).has_size(1)
	var cell: Vector2i = screen.roamers[0]["cell"]
	assert_object((icons[0] as Control).position).is_equal(Vector2(cell * 8) - Vector2(4, 4))


func test_the_town_map_shows_a_script_s_markers_the_species_habitat_does_not() -> void:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/interface/worldmap/icons")
	image.save_png(_world.sandbox.root + "graphics/interface/worldmap/icons/star.png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.zones.add_world_map_marker(&"star", &"north", Vector2i(2, 1))
	_world.zones.add_world_map_marker(&"star", &"north", Vector2i(3, 0), &"base", &"base")
	_world.zones.add_world_map_marker(&"none", &"north", Vector2i(0, 0))
	var screen := _open({"mode": &"view"})
	# No roamer here, and no "Unknown Zone" in view.
	assert_bool(_label(screen, "Unknown").visible).is_false()
	var icons := screen.get_node("Area/Layers/Markers").get_children()
	(
		assert_array(icons.map(func(icon: Control) -> Vector2: return icon.position))
		. is_equal([Vector2(18, 10), Vector2(24, 0)])
	)
	screen.close()
	screen = _open({"mode": &"habitat", "species": &"rattata"})
	screen.show_map(&"north")
	assert_array(screen.get_node("Area/Layers/Markers").get_children()).is_empty()


func test_the_town_map_opens_on_the_world_map_asked_else_the_player_s() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	var screen := _open({"mode": &"view", "world_map": &"north"})
	assert_str(screen.world_map.id).is_equal("north")
	screen.close()
	screen = _open({"mode": &"view", "world_map": &"nowhere"})
	assert_str(screen.world_map.id).is_equal("south")


func test_a_wrong_mode_or_a_habitat_without_species_closes_at_once() -> void:
	for args: Dictionary in [{"mode": &"soar"}, {"mode": &"habitat"}]:
		var screen := _open(args)
		assert_bool(screen == null or screen.is_closed()).is_true()


func test_the_entry_s_habitat_key_opens_the_world_map_on_its_species() -> void:
	_entry()
	_press("ui_accept")
	var screen := _world.screens.top() as WgWorldMapScreen
	assert_object(screen).is_not_null()
	assert_str(screen.mode).is_equal("habitat")
	assert_str(screen.species).is_equal("rattata")
	assert_array([screen.form, screen.female]).is_equal([0, false])
	_press("ui_cancel")
	assert_object(_world.screens.top()).is_instanceof(WgPokedexEntryScreen)
	# The form and gender shown go with it, for its icon.
	var entry := _world.screens.top() as WgPokedexEntryScreen
	entry.forms = [{"form": 0, "female": false}, {"form": 1, "female": true}]
	entry.form_shown = 1
	_press("ui_accept")
	screen = _world.screens.top() as WgWorldMapScreen
	assert_array([screen.species, screen.form, screen.female]).is_equal([&"rattata", 1, true])


func test_the_entry_s_habitat_key_does_nothing_when_its_look_shows_no_habitat() -> void:
	var entry := _entry()
	entry.shows_habitat = false
	_press("ui_accept")
	assert_object(_world.screens.top()).is_same(entry)


## The pointer onto `at` in the map's area.
func _onto(screen: WgWorldMapScreen, at: Vector2) -> void:
	Mouse.move_onto(screen.get_node("Area/Pointer") as Control, at)


func test_the_pointer_puts_the_cursor_on_the_cell_under_it_naming_its_zone() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _open({"mode": &"view"})
	_world.screens.advance(1.0)
	var part := screen.get_node("Area/Pointer") as Control
	assert_that(part.get_rect()).is_equal(Rect2(Vector2.ZERO, Vector2(304, 184)))
	# The map, 32 × 16, centred in the area: its corner at (136, 84).
	_onto(screen, Vector2(136 + 24 + 7, 84 + 1))
	assert_object(screen.cursor).is_equal(Vector2i(3, 0))
	assert_str(_label(screen, "Place").text).is_equal("Route")
	assert_object((screen.get_node("Area/Layers/Cursor") as Control).position).is_equal(
		Vector2(24, 0)
	)
	_onto(screen, Vector2(136 + 31, 84 + 15))
	assert_object(screen.cursor).is_equal(Vector2i(3, 1))
	assert_str(_label(screen, "Place").text).is_equal("...")
	# Off the map: the cursor stays.
	for at: Vector2 in [Vector2(135, 90), Vector2(150, 83), Vector2(168, 90), Vector2(150, 100)]:
		_onto(screen, at)
		assert_object(screen.cursor).is_equal(Vector2i(3, 1))
	# The right button is cancel, the wheel nothing.
	assert_bool(_key(MOUSE_BUTTON_WHEEL_UP)).is_false()
	assert_object(screen.cursor).is_equal(Vector2i(3, 1))
	_key(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()


func test_on_a_map_larger_than_the_area_the_pointer_leaves_it_where_it_is() -> void:
	var grid: Array = []
	grid.resize(50 * 30)
	grid.fill(&"")
	grid[13 * 1 + 50] = &"town"
	_world.zones.register_world_map(_world_map(&"big", 50, grid))
	var screen := _open({"mode": &"view", "world_map": &"big"})
	_world.screens.advance(1.0)
	var layers := screen.get_node("Area/Layers") as Control
	assert_object(layers.position).is_equal(Vector2.ZERO)
	_onto(screen, Vector2(300, 100))
	assert_object(screen.cursor).is_equal(Vector2i(37, 12))
	assert_object(layers.position).is_equal(Vector2.ZERO)
	# A key moves the map; the pointer reads it where it went.
	_press("ui_right")
	assert_object(layers.position).is_equal(Vector2(-96, -8))
	_onto(screen, Vector2(10, 2))
	assert_object(screen.cursor).is_equal(Vector2i(13, 1))
	assert_str(_label(screen, "Place").text).is_equal("Town")
	assert_object(layers.position).is_equal(Vector2(-96, -8))
	# Zoomed out, the map at half size, centred: its corner at (52, 32).
	_press("ui_focus_next")
	assert_object(layers.position).is_equal(Vector2(52, 32))
	_onto(screen, Vector2(52 + 9, 32 + 13))
	assert_object(screen.cursor).is_equal(Vector2i(2, 3))
	_onto(screen, Vector2(51, 40))
	assert_object(screen.cursor).is_equal(Vector2i(2, 3))


func test_a_click_on_a_cell_is_confirm_there_its_sound_as_the_key_s() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _open({"mode": &"habitat", "species": &"rattata"})
	_world.screens.advance(1.0)
	var taken: Array[bool] = []
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: taken.append(event.has_meta(&"quiet"))
	)
	var part := screen.get_node("Area/Pointer") as Control
	# The south, 16 × 16, centred: its corner at (144, 84).
	Mouse.press_on(part, Vector2(144 + 9, 84 + 9))
	assert_object(screen.cursor).is_equal(Vector2i(1, 1))
	assert_array(taken).is_equal([false])
	assert_bool(screen.is_closed()).is_false()
	# Off the map: nothing.
	Mouse.press_on(part, Vector2(10, 10))
	assert_array(taken).is_equal([false])
	screen.close()
	screen = _open({"mode": &"view"})
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Area/Pointer") as Control, Vector2(144 + 1, 84 + 1))
	assert_array(taken).is_equal([false, true])


## The pointer's `button` as the engine gives it; true if taken.
func _key(button: MouseButton) -> bool:
	return Mouse.key(_world.screens, _world.dialogue, button)
