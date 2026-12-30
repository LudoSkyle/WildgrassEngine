extends GdUnitTestSuite

# The tool that makes a mystery gift's fingerprint, run in its own Godot as a
# game's author runs it: what it prints is what the game compares.

const Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")
const TOOL := "res://addons/wildgrass/mystery_gift/make_code.gd"


## The tool's exit code, then what it printed.
func _run(args: Array[String]) -> Array:
	var output := []
	var given := [
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", TOOL, "--"
	]
	var code := OS.execute(OS.get_executable_path(), given + args, output, true)
	return [code, str(output[0])]


func test_it_prints_the_fingerprint_the_game_compares() -> void:
	var result := _run(["spring", "Hello26"])
	assert_int(result[0]).is_equal(0)
	assert_str(result[1]).contains(Codes.fingerprint("spring", "HELLO26"))


func test_a_code_no_player_could_type_prints_none() -> void:
	assert_int(_run(["spring", "ABCDEFGHIJKLMNOP"])[0]).is_equal(1)
	assert_int(_run(["spring"])[0]).is_equal(1)
