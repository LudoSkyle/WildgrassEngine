## The builder of the engine's services (feature 0 bis): every service made,
## every link between them set, once, for the engine and the tests' world.
extends GdUnitTestSuite

const Sandbox := preload("res://tests/support/sandbox.gd")
const GameHooks := preload("res://tests/support/game_hooks.gd")

var _sandbox: Sandbox
var _parent: Node


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()
	_parent = auto_free(Node.new())
	add_child(_parent)


func after_test() -> void:
	_sandbox.cleanup()


## Services built under `_parent`, with a log that writes nothing.
func _build() -> WgServices:
	var services := WgServices.new()
	services.log = WgLogService.new()
	services.log.echo = false
	services.build(_parent, _parent)
	return services


## The names of the public fields of `object` its script declares.
static func _fields(object: Object) -> Array[String]:
	var names: Array[String] = []
	for property: Dictionary in object.get_property_list():
		if (
			int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE
			and not str(property["name"]).begins_with("_")
		):
			names.append(str(property["name"]))
	return names


func test_the_builder_makes_every_service() -> void:
	var services := _build()
	var fields := _fields(services)
	assert_array(fields).contains(["paths", "log", "party", "battles", "debug_tools"])
	for field in fields:
		(
			assert_object(services.get(field))
			. override_failure_message("services.%s is empty" % field)
			. is_not_null()
		)


func test_no_service_keeps_a_link_to_another_one_empty() -> void:
	var services := _build()
	var names := _fields(services)
	# Given as the engine starts, once the options file is read
	# (`add_engine_options`): the builder reads no file.
	var given_at_start: Array[String] = ["options._dialogue", "options._texts"]
	for service_name in names:
		var service: Object = services.get(service_name)
		for property: Dictionary in service.get_property_list():
			var field := str(property["name"])
			var declared := str(property["class_name"])
			# A field named after a service and typed as one, or not typed
			# yet (`Object`, `RefCounted`): `menu.screen`, a screen, is not the
			# screen service.
			var as_service := (
				declared in ["", "Object", "RefCounted"] or declared.ends_with("Service")
			)
			if (
				not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE
				or int(property["type"]) != TYPE_OBJECT
				or not field.trim_prefix("_") in names
				or not as_service
			):
				continue
			var link := "%s.%s" % [service_name, field]
			if link in given_at_start:
				continue
			(
				assert_object(service.get(field))
				. override_failure_message("%s is not linked" % link)
				. is_not_null()
			)


func test_a_link_holds_the_service_the_holder_holds() -> void:
	var services := _build()
	assert_object(services.battles.party).is_same(services.party)
	assert_object(services.events.bag).is_same(services.bag)
	assert_object(services.encounters.party).is_same(services.party)
	assert_object(services.walkers.menu).is_same(services.menu)


func test_a_wild_encounter_starts_a_battle() -> void:
	var services := _build()
	assert_bool(services.encounters.start == services.battles.start_wild).is_true()
	assert_bool(services.encounters.allied == services.battles.wild_allies).is_true()


func test_the_screen_s_scroll_goes_back_when_the_player_reaches_a_map() -> void:
	var services := _build()
	services.screen.scroll_offset = Vector2(48, 16)
	services.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	assert_vector(services.screen.scroll_offset).is_equal(Vector2.ZERO)


func test_a_scene_s_tone_goes_at_once_when_the_player_reaches_a_map_while_the_day_is_on() -> void:
	var services := _build()
	services.screen.tone_to(Vector4(-255, -255, -255, 0), 0.5)
	services.screen.advance(1.0 / 60.0)
	services.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	services.screen.advance(1.0 / 60.0)
	assert_vector(services.screen.tone).is_equal(Vector4.ZERO)
	assert_float(services.screen.day_share).is_equal(1.0)
	services.daytime.config().load_data({"on_flag": "lit"}, "test")
	services.screen.tone_to(Vector4(-255, -255, -255, 0))
	services.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	assert_vector(services.screen.tone).is_equal(Vector4(-255, -255, -255, 0))


func test_a_service_given_before_the_build_is_kept() -> void:
	var services := WgServices.new()
	var given_log := WgLogService.new()
	given_log.echo = false
	var given_paths := WgPathsService.new(false)
	services.log = given_log
	services.paths = given_paths
	services.build(_parent, _parent)
	assert_object(services.log).is_same(given_log)
	assert_object(services.paths).is_same(given_paths)
	assert_object(services.config.get(&"_log")).is_same(given_log)


func test_a_game_s_replacement_is_the_one_every_service_links_to() -> void:
	_sandbox.set_setting("wildgrass/services/hooks", "res://tests/support/game_hooks.gd")
	var services := _build()
	assert_object(services.hooks).is_instanceof(GameHooks)
	assert_object(services.story.get(&"_hooks")).is_same(services.hooks)
