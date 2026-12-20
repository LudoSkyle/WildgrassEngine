extends GdUnitTestSuite

# Fly (feature 42): the world map in mode `fly`, the zones visited with a fly
# point, the flight by the engine's own or by a common event, as the
# reference's.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for spec: Array in [
		[&"town", [&"town"], {"map": &"town", "cell": Vector2i(2, 3)}],
		[&"route", [&"route"], {"map": &"route", "cell": Vector2i(1, 1)}],
		[&"cave", [&"cave"], {}],
	]:
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.name = String(spec[0]).capitalize()
		zone.world_maps.assign([&"north"])
		zone.maps.assign(spec[1])
		zone.fly_point = spec[2]
		_world.zones.register(zone)
	var north := WgWorldMap.new()
	north.id = &"north"
	north.width = 4
	north.grid.assign([&"town", &"town", &"route", &"cave", &"", &"", &"", &""])
	_world.zones.register_world_map(north)
	var build := MapBuilder.new(_world.sandbox)
	for id: StringName in [&"town", &"route", &"cave"]:
		var map := build.map(id, Vector2i(6, 6))
		map.outside = id != &"cave"
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		build.save(String(id), map)
	_world.map()
	_world.maps.traveller = _world.walker(Vector2i.ZERO, null)
	var pichu := WgSpecies.new()
	pichu.id = &"pichu"
	pichu.name = "Pichu"
	var form := WgSpeciesForm.new()
	form.female_rate = -1.0
	pichu.forms.append(form)
	_world.species.register(pichu)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	# Studio's wrong map use (the Old Rod's 22): the engine's own use wins.
	var fly := WgMove.new()
	fly.id = &"fly"
	fly.name = "Fly"
	fly.pp = 15
	fly.map_use = 22
	_world.moves.register(fly)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


## Asks what to do with the Pokémon under the cursor and takes `what`.
func _choose(what: String) -> void:
	_press("ui_accept")
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	var shown: Array[String] = []
	for child: Node in box.get_node("Choices").get_children():
		if (child as Button).visible:
			shown.append((child as Button).text)
	var at := shown.find(what)
	assert_int(at).override_failure_message("no %s in %s" % [what, shown]).is_greater_equal(0)
	for _down in at:
		_press("ui_down")
	_press("ui_accept")
	await _settle()


## Runs the events' frames until `done` holds, or a while.
func _run_until(done: Callable) -> void:
	for _frame in 200:
		if done.call():
			return
		_world.events.advance(0.016)
		await get_tree().create_timer(0.02).timeout


func test_the_fly_mode_shows_the_zones_visited_with_a_fly_point_and_closes_on_one() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _world.screens.open(&"world_map", {"mode": &"fly"}) as WgWorldMapScreen
	# The route not visited, the cave with no fly point: the town's only.
	assert_array(screen.cells).is_equal([Vector2i(0, 0), Vector2i(1, 0)])
	var square := screen.get_node("Area/Layers/Cells").get_child(0) as ColorRect
	assert_object(square.color).is_equal(screen.fly_color)
	# On the cave, on no zone: nothing.
	for _right in 3:
		_press("ui_right")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	_press("ui_down")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	_press("ui_up")
	for _left in 3:
		_press("ui_left")
	var flown := []
	screen.closed.connect(func() -> void: flown.append(screen.flown_to.id))
	_press("ui_accept")
	assert_array(flown).is_equal([&"town"])


func test_a_click_on_a_zone_with_a_fly_point_flies_there_elsewhere_nothing() -> void:
	await _world.maps.go_to(&"cave", &"Spawn")
	await _world.maps.go_to(&"town", &"Spawn")
	var screen := _world.screens.open(&"world_map", {"mode": &"fly"}) as WgWorldMapScreen
	_world.screens.advance(1.0)
	var part := screen.get_node("Area/Pointer") as Control
	# The map, 32 × 16, centred in the area: its corner at (136, 84).
	Mouse.press_on(part, Vector2(136 + 25, 84 + 3))
	assert_object(screen.cursor).is_equal(Vector2i(3, 0))
	assert_bool(screen.is_closed()).is_false()
	var flown := []
	screen.closed.connect(func() -> void: flown.append(screen.flown_to.id))
	Mouse.press_on(part, Vector2(136 + 9, 84 + 3))
	assert_array(flown).is_equal([&"town"])


func test_fly_is_refused_where_one_may_not_fly_out() -> void:
	var pokemon := _world.pokemon.make(&"pichu", 20, {"nature": &"hardy"})
	var moves := _world.party.field_moves
	await _world.maps.go_to(&"cave", &"Spawn")
	assert_bool(moves.can_fly(pokemon)).is_false()
	await _world.maps.go_to(&"town", &"Spawn")
	assert_bool(moves.can_fly(pokemon)).is_true()
	_world.maps.current.warp_out = false
	assert_bool(moves.can_fly(pokemon)).is_false()
	assert_dict(moves.use_of(&"fly")).contains_keys(["callable", "on_map", "test"])


func test_fly_opens_the_map_and_flies_to_the_zone_chosen_facing_down() -> void:
	var pokemon := _world.pokemon.make(&"pichu", 20, {"nature": &"hardy"})
	await _world.maps.go_to(&"route", &"Spawn")
	await _world.maps.go_to(&"town", &"Spawn")
	(_world.maps.traveller as WgWalker).facing = Vector2i.UP
	var done := [false]
	var flying := func() -> void:
		await _world.party.field_moves.fly(pokemon)
		done[0] = true
	flying.call()
	await _settle()
	var screen := _world.screens.top() as WgWorldMapScreen
	assert_str(screen.mode).is_equal("fly")
	_press("ui_right")
	_press("ui_right")
	_press("ui_accept")
	for _wait in 200:
		if done[0]:
			break
		await get_tree().create_timer(0.03).timeout
	assert_bool(done[0]).is_true()
	assert_str(_world.maps.current_id).is_equal("route")
	var player := _world.maps.traveller as WgWalker
	assert_array([player.cell, player.facing]).is_equal([Vector2i(1, 1), Vector2i.DOWN])


func test_fly_cancelled_stays_and_a_fly_event_takes_the_flight_with_its_values() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	var done := [false]
	var flying := func() -> void:
		await _world.party.field_moves.fly(null)
		done[0] = true
	flying.call()
	await _settle()
	_press("ui_cancel")
	await _settle()
	assert_bool(done[0]).is_true()
	assert_str(_world.maps.current_id).is_equal("town")
	var rules := _world.config.get_config(&"map") as WgMapConfig
	rules.fly_event = 15
	rules.fly_values.assign(["fly_map", "fly_x", "fly_y"])
	rules.numbers[4] = &"town"
	await _world.party.field_moves.fly_to(_world.zones.find(&"town"))
	(
		assert_array(
			[
				_world.story.value(&"fly_map"),
				_world.story.value(&"fly_x"),
				_world.story.value(&"fly_y")
			]
		)
		. is_equal([4, 2, 3])
	)
	assert_int(_world.events.commons.wanted).is_equal(15)


func test_the_fly_flag_named_says_where_one_may_fly_a_script_changing_it() -> void:
	var rules := _world.config.get_config(&"map") as WgMapConfig
	rules.fly_flag = "fly_here"
	var moves := _world.party.field_moves
	await _world.maps.go_to(&"town", &"Spawn")
	assert_bool(moves.can_fly(null)).is_true()
	_world.story.clear_flag(&"fly_here")
	assert_bool(moves.can_fly(null)).is_false()
	await _world.maps.go_to(&"cave", &"Spawn")
	assert_bool(moves.can_fly(null)).is_false()
	_world.story.set_flag(&"fly_here")
	assert_bool(moves.can_fly(null)).is_true()


func test_flying_ends_the_surf_lets_the_hold_go_and_lands_keeping_the_bike() -> void:
	await _world.maps.go_to(&"route", &"Spawn")
	await _world.maps.go_to(&"town", &"Spawn")
	var ride := _world.services.ride
	ride.restore({"mode": "surf", "before": "bike", "held": true})
	var player := _world.maps.traveller as WgWalker
	player.level = 1
	await _world.party.field_moves.fly_to(_world.zones.find(&"route"))
	assert_array([ride.mode, ride.held, player.level]).is_equal([&"bike", false, 0])
	ride.restore({"mode": "surf"})
	await _world.party.field_moves.fly_to(_world.zones.find(&"town"))
	assert_str(ride.mode).is_empty()
	ride.restore({"mode": "acro_bike"})
	await _world.party.field_moves.fly_to(_world.zones.find(&"route"))
	assert_str(ride.mode).is_equal("acro_bike")
	# By the fly event, the ride is ready before the event takes the player.
	(_world.config.get_config(&"map") as WgMapConfig).fly_event = 15
	ride.restore({"mode": "surf", "before": "bike"})
	await _world.party.field_moves.fly_to(_world.zones.find(&"town"))
	assert_array([ride.mode, _world.events.commons.wanted]).is_equal([&"bike", 15])


func test_fly_chosen_on_the_party_screen_runs_the_fly_event_once_the_screens_are_shut() -> void:
	var event := WgCommonEvent.new()
	var command := WgEventSetSwitches.new()
	command.first = 7
	command.last = 7
	event.commands.append(command)
	_world.sandbox.set_setting(
		"wildgrass/paths/common_events", _world.sandbox.root + "common_events/"
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "common_events")
	ResourceSaver.save(event, _world.sandbox.root + "common_events/15.tres")
	var rules := _world.config.get_config(&"map") as WgMapConfig
	rules.fly_event = 15
	rules.fly_values.assign(["fly_map", "fly_x", "fly_y"])
	rules.numbers[20] = &"route"
	await _world.maps.go_to(&"route", &"Spawn")
	await _world.maps.go_to(&"town", &"Spawn")
	_world.party.add(_world.pokemon.make(&"pichu", 20, {"moves": [&"fly"], "nature": &"hardy"}))
	var screen := _world.screens.open(&"party", {"mode": &"menu"}) as WgPartyScreen
	var used := []
	screen.closed.connect(func() -> void: used.append(screen.used_call))
	await _choose("Fly")
	assert_bool((used[0] as Callable).is_valid()).is_true()
	_world.events.commons.start_call(used[0])
	await _run_until(func() -> bool: return _world.screens.top() is WgWorldMapScreen)
	_press("ui_right")
	_press("ui_right")
	_press("ui_accept")
	await _run_until(func() -> bool: return _world.story.has(&"switch_7"))
	assert_bool(_world.story.has(&"switch_7")).is_true()
	(
		assert_array(
			[
				_world.story.value(&"fly_map"),
				_world.story.value(&"fly_x"),
				_world.story.value(&"fly_y")
			]
		)
		. is_equal([20, 1, 1])
	)
	assert_bool(_world.events.main.is_running()).is_false()
