extends GdUnitTestSuite

# Fly (feature 42): the world map in mode `fly`, the zones visited with a fly
# point, the flight by the engine's own or by a common event, as the
# reference's.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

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
