extends GdUnitTestSuite

# Studio's switches and variables bound to the engine's services
# (`studio_bindings.gd`) keep none of them alive as the game quits.

const StudioBindings := preload("res://addons/wildgrass/studio/studio_bindings.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()


func after_test() -> void:
	_sandbox.cleanup()


func test_the_services_bound_are_all_freed_as_the_game_quits() -> void:
	var parent := Node.new()
	add_child(parent)
	var services := WgServices.new()
	services.log = WgLogService.new()
	services.log.echo = false
	services.build(parent, parent)
	var bindings := StudioBindings.new(services)
	services.story.set_flag(&"switch_1")
	assert_bool(services.trainer.girl).is_true()
	var held: Dictionary[String, WeakRef] = {}
	for property: Dictionary in services.get_property_list():
		if (
			int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE
			and int(property["type"]) == TYPE_OBJECT
		):
			var field := str(property["name"])
			held[field] = weakref(services.get(field) as Object)
	bindings = null
	services = null
	parent.free()
	var left: Array[String] = []
	for field in held:
		if held[field].get_ref() != null:
			left.append(field)
	assert_object(bindings).is_null()
	assert_array(left).is_empty()
