extends GdUnitTestSuite

# Studio's import saves its files so that writing them again gives the same
# bytes: the built-in resources named after where they sit.

const StudioSave := preload("res://addons/wildgrass/studio/studio_save.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()


func after_test() -> void:
	_sandbox.cleanup()


func test_a_resource_of_a_file_of_its_own_keeps_its_names() -> void:
	var other := WgSpecies.new()
	other.forms.append(WgSpeciesForm.new())
	ResourceSaver.save(other, _sandbox.root + "other.tres")
	var read := load(_sandbox.root + "other.tres") as WgSpecies
	var kept := read.forms[0].resource_scene_unique_id
	var holder := WgSpecies.new()
	holder.forms.append(WgSpeciesForm.new())
	holder.forms[0].set_meta(&"other", read)
	assert_int(StudioSave.save(holder, _sandbox.root + "holder.tres")).is_equal(OK)
	assert_str(read.forms[0].resource_scene_unique_id).is_equal(kept)
	assert_str(holder.forms[0].resource_scene_unique_id).is_equal(
		"Resource_%08x" % "forms/0".hash()
	)
