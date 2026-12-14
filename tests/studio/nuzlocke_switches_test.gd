extends GdUnitTestSuite

# Studio's Nuzlocke mode (feature 33): on while the reference's switch 16
# is, a defeat allowed while its switch 46 is.

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_studio = StudioProject.install(_world)


func after_test() -> void:
	_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func test_studio_s_nuzlocke_reads_switches_16_and_46() -> void:
	var rules := _world.config.get_config(&"nuzlocke") as WgNuzlockeConfig
	assert_array([rules.on_flag, rules.defeat_allowed_flag, rules.duplicates_free]).is_equal(
		["switch_16", "switch_46", false]
	)
