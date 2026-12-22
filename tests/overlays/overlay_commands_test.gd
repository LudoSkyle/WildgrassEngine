extends GdUnitTestSuite

# The overlays' event commands (feature 48): lists built by the tests, run
# on the world's overlays, moved on by hand; RPG Maker's map fog and
# panorama of an event, until the next map.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const MapPanorama := preload("res://addons/wildgrass/maps/map_panorama.gd")
const TICK := WgOverlaysService.TICK

var _world: World
var _overlays: WgOverlaysService


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_overlays = _world.services.overlays


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Runs `commands` as an event's list, once; true when it ran to its end.
func _run(commands: Array[WgEventCommand]) -> bool:
	commands.append(Events.switch_on(9))
	var event := WgEvent.new()
	event.name = "Event%d" % _world.maps.current.entities_node().get_child_count()
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(2, 2))
	event.pages = [Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN})]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(TICK)
	event.pages = []
	_world.events.refresh(event)
	var done := _world.story.has(&"switch_9")
	_world.story.clear_flag(&"switch_9")
	return done


## The player arrives on a new map `id` with `panorama`, its panorama drawn.
func _arrive(id: StringName, panorama: Texture2D = null) -> WgMap:
	var map := _world.map({}, Vector2i(12, 12))
	map.panorama = panorama
	MapPanorama.add(map, _world.maps.tile_size())
	_world.maps.current_id = id
	_world.maps.map_changed.emit(map)
	return map


static func _picture(size: Vector2i) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(size.x, size.y, false, Image.FORMAT_RGBA8))


static func _shown(map: WgMap) -> Sprite2D:
	return map.get_node_or_null(NodePath(MapPanorama.NODE)) as Sprite2D


func test_the_overlay_command_starts_a_preset_and_none_takes_it_off() -> void:
	var started := WgEventOverlay.new()
	started.preset = &"water"

	assert_bool(_run([started] as Array[WgEventCommand])).is_true()
	assert_str(String(_overlays.current.preset)).is_equal("water")

	assert_bool(_run([WgEventOverlay.new()] as Array[WgEventCommand])).is_true()
	assert_object(_overlays.current).is_null()


func test_the_map_fog_command_shows_a_copy_until_the_next_map() -> void:
	var fog := WgOverlaysService.new_map_fog(_picture(Vector2i(4, 4)))
	fog.opacity = 0.25
	var shown := WgEventMapFog.new()
	shown.fog = fog

	assert_bool(_run([shown] as Array[WgEventCommand])).is_true()
	assert_object(_overlays.map_fog).is_not_same(fog)
	assert_float(_overlays.map_fog.opacity).is_equal(0.25)
	_overlays.map_fog.opacity = 1.0
	assert_float(fog.opacity).is_equal(0.25)

	assert_bool(_run([WgEventMapFog.new()] as Array[WgEventCommand])).is_true()
	assert_object(_overlays.map_fog).is_null()
	_run([shown] as Array[WgEventCommand])
	_arrive(&"house")
	assert_object(_overlays.map_fog).is_null()


func test_the_fog_tones_and_fades_in_rpg_makers_steps_and_the_list_goes_on() -> void:
	var fog := WgOverlaysService.new_map_fog()
	fog.opacity = 0.5
	_overlays.set_map_fog(fog)
	var toned := WgEventFogTone.new()
	toned.tone = Vector4(30, 0, -30, 60)
	toned.seconds = 3 * TICK
	var faded := WgEventFogOpacity.new()
	faded.opacity = 0.2
	faded.seconds = 3 * TICK

	assert_bool(_run([toned, faded] as Array[WgEventCommand])).is_true()
	_overlays.advance(TICK)

	assert_vector(_overlays.map_fog.tone).is_equal_approx(
		Vector4(10, 0, -10, 20), Vector4.ONE * 0.0001
	)
	assert_float(_overlays.map_fog.opacity).is_equal_approx(0.4, 0.0001)
	_overlays.advance(2 * TICK)
	assert_float(_overlays.map_fog.opacity).is_equal_approx(0.2, 0.0001)


func test_the_panorama_command_shows_a_picture_until_the_next_map() -> void:
	var own := _picture(Vector2i(8, 8))
	var other := _picture(Vector2i(4, 4))
	var map := _arrive(&"marsh", own)
	var shown := WgEventPanorama.new()
	shown.picture = other

	assert_bool(_run([shown] as Array[WgEventCommand])).is_true()
	assert_object(_shown(map).texture).is_same(other)
	assert_object(_overlays.panorama).is_same(other)
	assert_object(map.panorama).is_same(own)

	_run([WgEventPanorama.new()] as Array[WgEventCommand])
	assert_bool(_shown(map).visible).is_false()
	assert_object(_overlays.panorama).is_null()

	var next := _arrive(&"house")
	assert_object(_shown(map).texture).is_same(own)
	assert_bool(_shown(map).visible).is_true()
	assert_object(_overlays.panorama).is_null()
	_run([shown] as Array[WgEventCommand])
	assert_object(_shown(next).texture).is_same(other)
	assert_vector(_shown(next).region_rect.size).is_equal(Vector2(12, 12) * _world.maps.tile_size())
	_arrive(&"cliff")
	assert_bool(_shown(next).visible).is_false()


func test_the_save_keeps_the_panorama_of_an_event_on_its_map_only() -> void:
	var map := _arrive(&"marsh", _picture(Vector2i(8, 8)))
	var path := _world.sandbox.root + "graphics/panoramas/sky.png"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Image.create(2, 2, false, Image.FORMAT_RGBA8).save_png(path)
	var sky := _world.services.paths.texture(path)
	sky.resource_path = path
	_overlays.set_panorama(sky)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_overlays.state()))

	_overlays.reset()
	assert_object(_overlays.panorama).is_same(map.panorama)
	_overlays.restore(saved)
	assert_str(_overlays.panorama.resource_path).is_equal(path)
	assert_object(_shown(map).texture).is_same(_overlays.panorama)

	_world.maps.current_id = &"elsewhere"
	_overlays.restore(saved)
	assert_object(_overlays.panorama).is_same(map.panorama)


func test_a_panorama_of_none_saved_comes_back_as_none() -> void:
	var map := _arrive(&"marsh", _picture(Vector2i(8, 8)))
	var missing: Array[String] = []
	_world.services.paths.asset_missing.connect(
		func(path: String, _by: String) -> void: missing.append(path)
	)
	_overlays.set_panorama(null)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_overlays.state()))

	_overlays.reset()
	_overlays.restore(saved)

	assert_object(_overlays.panorama).is_null()
	assert_bool(_shown(map).visible).is_false()
	assert_array(missing).is_empty()
