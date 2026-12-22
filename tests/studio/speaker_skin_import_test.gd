extends GdUnitTestSuite

# The skin a Studio project gives its speakers' windows, imported.

const World := preload("res://tests/support/walking_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_project_s_skin_for_its_speakers_is_read() -> void:
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	var styles := []
	_world.sandbox.write_json("config/dialogue.json", {"speaker_style": "own"})
	for skin: Variant in [null, "m_3"]:
		_world.sandbox.write_json(
			"Data/configs/texts_config.json", {"messages": {"any": {"nameWindowSkin": skin}}}
		)
		importer.write_look()
		var written: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(_world.sandbox.root + "config/dialogue.json")
		)
		styles.append(written["speaker_style"])
	assert_array(styles).is_equal(["own", "m_3"])
