extends GdUnitTestSuite

# What is seen, heard and said of the Poké Radar: the item from the bag, the
# patches moving on the map, the shining one, the sounds, the counter.

const Meadow := preload("res://tests/support/radar_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const TICK := 1.0 / 60.0

var _meadow: Meadow
var _radar: WgPokeRadar
var _audio: Audio


## The audio service, each role asked of it kept instead of played.
class Audio:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_new_meadow()


func after_test() -> void:
	_meadow.cleanup()


func _new_meadow(cells := {}) -> void:
	if _meadow != null and is_instance_valid(_meadow.world.root):
		_meadow.cleanup()
	_meadow = Meadow.new(self, cells, true)
	_radar = _meadow.radar
	var world := _meadow.world
	_audio = Audio.new(world.paths, world.services.log, world.config, world.species, world.root)
	world.services.radar_view.audio = _audio
	world.trainer.name = "Red"
	var item := WgItem.new()
	item.id = &"my_radar"
	item.kind = &"poke_radar"
	item.name = "Radar"
	item.usable = true
	world.items.register(item)
	world.bag.add(&"my_radar", 1)


func _particles() -> Array[WgParticlesService.Shown]:
	return _meadow.world.particles.shown.filter(
		func(item: WgParticlesService.Shown) -> bool: return not item.ended
	)


func _advance(ticks: int) -> void:
	_meadow.world.particles.advance(ticks * TICK)


## The item used from the bag, its message passed: what was said, and
## whether it was used.
func _use_item() -> Array:
	var world := _meadow.world
	var answer := [null]
	var using := func() -> void: answer[0] = await world.bag.use(&"my_radar")
	using.call()
	var said := ""
	for _frame in 100:
		if answer[0] != null:
			break
		var box := world.dialogue.box
		if is_instance_valid(box):
			box.set_process(false)
			box.advance(10.0)
			if box.visible and said.is_empty():
				said = box.shown_text()
		var event := InputEventAction.new()
		event.action = &"ui_accept"
		event.pressed = true
		world.screens.handle_input(event)
		await get_tree().process_frame
	return [said, answer[0]]


func test_the_item_shuts_the_bag_then_the_grass_rustles() -> void:
	assert_array(await _use_item()).is_equal(["", true])
	# Found, but neither seen nor heard: they wait for the screens to be shut.
	assert_int(_radar.patches.size()).is_equal(4)
	assert_array(_particles()).is_empty()
	assert_array(_audio.played).not_contains([&"radar_grass"])
	var commons := _meadow.world.events.commons
	assert_bool(commons.is_common_wanted()).is_true()
	var waiting: WgEventCall = commons.wanted_list[0]
	commons.wanted_list = []
	await waiting.callable.call()
	assert_int(_particles().size()).is_equal(8)
	assert_array(_audio.played).contains([&"radar_grass"])
	assert_int(_radar.steps_left).is_equal(50)


func test_the_item_says_its_charge_while_the_battery_fills() -> void:
	_radar.use()
	_radar.steps_left = 38
	assert_array(await _use_item()).is_equal(["Battery: 12. Walk to charge it!", false])
	assert_bool(_meadow.world.events.commons.is_common_wanted()).is_false()


func test_the_item_says_nothing_is_here_off_the_grass() -> void:
	_new_meadow({Meadow.CENTRE: T.GROUND})
	assert_array(await _use_item()).is_equal(["There doesn't seem to be anything here...", false])


func test_the_bag_stays_open_if_no_patch_can_rustle() -> void:
	_meadow.config({"radar_rates": []})
	_meadow.chained(3)
	assert_array(await _use_item()).is_equal(["There doesn't seem to be anything here...", false])
	assert_bool(_meadow.world.events.commons.is_common_wanted()).is_false()
	assert_array([_radar.steps_left, _radar.chain]).is_equal([0, 0])
	# The next patches do not wait.
	_meadow.config({"radar_rates": [28.0]})
	_radar.use()
	assert_int(_particles().size()).is_equal(2)


func test_the_item_refused_the_grass_moving_later_does_not_wait() -> void:
	_radar.use()
	assert_array(await _use_item()).is_equal(["Battery: 0. Walk to charge it!", false])
	_radar.steps_left = 0
	_radar.use()
	assert_int(_particles().size()).is_equal(8)
	assert_that(_particles()[0].cell).is_equal(_radar.patches[0].cell)


func test_patches_gone_before_the_bag_shuts_hold_back_none_after() -> void:
	await _use_item()
	_radar.stop()
	_radar.steps_left = 0
	_radar.use()
	assert_int(_particles().size()).is_equal(8)


func test_the_item_is_refused_on_a_bike() -> void:
	_meadow.world.services.ride._mode = &"bike"
	assert_array(await _use_item()).is_equal(["Red! This isn't the time for that!", false])


func test_each_patch_jolts_with_the_grass_s_own_tile_on_its_own_layer() -> void:
	assert_array(_particles()).is_empty()
	_radar.use()
	assert_int(_particles().size()).is_equal(8)
	var tile := _particles()[0]
	assert_that(tile.cell).is_equal(_radar.patches[0].cell)
	_advance(1)
	var ground := tile.layer
	assert_object(tile.node.get_parent()).is_same(
		ground.get_parent().get_child(ground.get_index() + 1)
	)
	assert_int((tile.node.get_parent() as Node2D).z_index).is_equal(ground.z_index)
	var source := ground.tile_set.get_source(0) as TileSetAtlasSource
	assert_object(tile.sprite.texture).is_same(source.texture)
	assert_that(tile.sprite.region_rect).is_equal(Rect2(source.get_tile_texture_region(T.GRASS)))
	# From one side to the other, then at rest, over and over.
	var seen := {}
	for _tick in 120:
		_advance(1)
		seen[tile.sprite.offset.x] = seen.get(tile.sprite.offset.x, 0) + 1
	assert_array(seen.keys()).contains_exactly_in_any_order([-6.0, -10.0, -9.0, -8.0])
	assert_int(seen[-8.0]).is_greater(50)


func test_a_hidden_layer_naming_the_grass_lends_its_place_to_the_tile_seen() -> void:
	# As an imported map's: its marks hidden, over the ground, under a canopy.
	var map := _meadow.world.maps.current
	var marks := map.get_children().filter(func(node: Node) -> bool: return node is TileMapLayer)
	(marks[0] as TileMapLayer).visible = false
	var cells := {}
	for x in 25:
		for y in 25:
			cells[Vector2i(x, y)] = T.FLOWER
	var tiles := _meadow.world.tile_set
	var seen := T.layer(map, tiles, cells, -1)
	T.layer(map, tiles, cells, 5)
	_meadow.world.tiles.forget_layers()
	_radar.use()
	assert_int(_radar.patches.size()).is_equal(4)
	for item in _particles():
		assert_object(item.layer).is_same(seen)


func test_the_patches_calm_nothing_is_left_on_the_map_nor_counted() -> void:
	_radar.use()
	_advance(3)
	var nodes := _particles().map(func(item: WgParticlesService.Shown) -> Node: return item.node)
	_radar.stop()
	assert_array(_particles()).is_empty()
	_advance(1)
	assert_array(_meadow.world.particles.shown).is_empty()
	for node: Node in nodes:
		assert_bool(node.is_queued_for_deletion()).is_true()


func test_a_patch_that_shines_sparkles_over_its_grass() -> void:
	_radar.use()
	var plain := _particles().size()
	_radar.patches[1].shiny = true
	_radar.patches_changed.emit()
	assert_int(_particles().size()).is_equal(plain + 1)
	var sparkle := _particles()[4]
	assert_that(sparkle.cell).is_equal(_radar.patches[1].cell)
	assert_int(sparkle.node.get_index()).is_greater(_particles()[3].node.get_index())


func test_the_sounds_play_once_as_the_grass_starts_to_move() -> void:
	_radar.use()
	_advance(300)
	assert_array(_audio.played).is_equal([&"radar_grass"])
	_radar.patches[0].shiny = true
	_radar.patches_changed.emit()
	assert_array(_audio.played).is_equal([&"radar_grass", &"radar_grass", &"radar_shiny"])
	_radar.stop()
	assert_int(_audio.played.size()).is_equal(3)
	assert_array([WgAudioConfig.ROLES["radar_grass"], WgAudioConfig.ROLES["radar_shiny"]]).is_equal(
		["effect", "effect"]
	)


func test_a_game_s_own_particles_take_the_engine_s_place() -> void:
	var world := _meadow.world
	var own := WgParticle.new()
	own.enter = WgParticleState.new()
	own.stay = WgParticleState.new()
	own.leave = WgParticleState.new()
	own.leave.ticks = 5
	world.particles._loaded["radar_grass"] = own
	_radar.use()
	(
		assert_array(
			_particles().map(func(item: WgParticlesService.Shown) -> StringName: return item.id)
		)
		. is_equal([&"radar_grass", &"radar_grass", &"radar_grass", &"radar_grass"])
	)
	# On its cell, no character's, it stays; let go, it leaves its own way.
	_advance(200)
	assert_int(_particles().size()).is_equal(4)
	_radar.stop()
	_advance(3)
	assert_int(_particles().size()).is_equal(4)
	_advance(4)
	assert_array(_particles()).is_empty()


func test_a_map_left_takes_its_patches_away() -> void:
	_radar.use()
	_meadow.world.maps.map_changed.emit(_meadow.world.maps.current)
	assert_array(_particles()).is_empty()


func test_the_counter_shows_the_chain_only_for_a_game_that_wants_it() -> void:
	var view := _meadow.world.services.radar_view
	_radar.chain_changed.emit(3)
	assert_object(view.counter).is_null()
	_meadow.config({"show_radar_chain": true})
	_radar.chain_changed.emit(4)
	var label := view.counter.get_node(view.counter.label) as Label
	assert_array([view.counter.visible, label.text]).is_equal([true, "Chain: 4"])
	assert_int(view.counter.get_index()).is_equal(0)
	_radar.chain_changed.emit(0)
	assert_bool(view.counter.visible).is_false()
	_radar.chain_changed.emit(5)
	assert_bool(view.counter.visible).is_true()
	_meadow.config({"show_radar_chain": false})
	_radar.chain_changed.emit(6)
	assert_bool(view.counter.visible).is_false()


func test_a_scene_that_is_no_counter_is_said_and_none_shows() -> void:
	_meadow.config({"show_radar_chain": true})
	_meadow.world.screens.register(
		&"radar_counter", "res://addons/wildgrass/events/timer_display.tscn"
	)
	_radar.chain_changed.emit(4)
	assert_object(_meadow.world.services.radar_view.counter).is_null()
	assert_str("\n".join(_meadow.world.logged)).contains("no WgRadarCounter")
