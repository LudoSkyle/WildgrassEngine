extends GdUnitTestSuite

# Import modules (foundation): found by their file one folder deep, their
# kinds of folder added to the paths, found by id; the engine names none.

const Sandbox := preload("res://tests/support/sandbox.gd")
const Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Modules := preload("res://addons/wildgrass/core/modules/modules.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")

const MODULE := """extends WgImportModule


func _init() -> void:
	id = &"%s"


func path_defaults() -> Dictionary[StringName, String]:
	return {&"%s_files": "res://%s/"}
"""

var _sandbox: Sandbox
var _roots: Array[String] = []


func before_test() -> void:
	_sandbox = Sandbox.new()
	_roots.assign([_sandbox.root + "first/", _sandbox.root + "second/"])


func after_test() -> void:
	_sandbox.cleanup()


func _module(folder: String, id: String) -> void:
	_sandbox.write(folder + "/wildgrass_module.gd", MODULE % [id, id, id])


func test_a_module_is_found_one_folder_deep_in_each_root_in_order() -> void:
	_module("second/zeta", "zeta")
	_module("first/maker", "maker")
	_module("first/alpha", "alpha")
	_module("first/nested/deeper", "deeper")
	_sandbox.write("first/plain/readme.txt", "no module")
	var ids: Array[StringName] = []
	for module in _Modules.find(_roots):
		ids.append(module.id)
	assert_array(ids).is_equal([&"alpha", &"maker", &"zeta"])
	assert_array(_Modules.folders(_roots)).is_equal(
		[_roots[0] + "alpha/", _roots[0] + "maker/", _roots[1] + "zeta/"]
	)
	# A root given twice finds each once.
	var twice: Array[String] = [_roots[1], _roots[1]]
	assert_array(_Modules.folders(twice)).is_equal([_roots[1] + "zeta/"])


func test_a_module_s_kinds_of_folder_are_added_to_the_paths() -> void:
	# A kind no other test adds: the kinds added stay for the run.
	_module("first/drawer", "drawer")
	assert_str(Paths.new(false).resolve(&"drawer_files", "a.json")).is_empty()
	_Modules.find(_roots)
	assert_str(Paths.new(false).resolve(&"drawer_files", "a.json")).is_equal("res://drawer/a.json")


func test_a_module_file_that_is_no_import_module_is_left_out() -> void:
	_sandbox.write("first/odd/wildgrass_module.gd", "extends RefCounted\n")
	_sandbox.write("first/node/wildgrass_module.gd", "extends Node\n")
	_module("first/maker", "maker")
	var found := _Modules.find(_roots)
	assert_array(found).has_size(1)
	assert_str(found[0].id).is_equal("maker")


func test_the_engine_finds_a_module_by_its_id() -> void:
	var engine: _Engine = auto_free(_Engine.new())
	engine.log.echo = false
	var maker: WgImportModule = (
		(load(_sandbox.write("maker.gd", MODULE % ["maker", "m", "m"])) as GDScript).new()
	)
	engine.modules.append(maker)
	assert_object(engine.module(&"maker")).is_same(maker)
	assert_object(engine.module(&"nobody")).is_null()


func test_an_import_module_does_nothing_of_itself() -> void:
	var module := WgImportModule.new()
	module.start(null)
	module.stop()
	assert_array([module.id, module.is_installed(), module.path_defaults()]).is_equal(
		[&"", false, {}]
	)
