extends GdUnitTestSuite

# Studio's Pokédex lines for the weight and the height (feature 13): the
# numbers Studio writes with printf, in the units the line ends with.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func test_the_pokedex_weight_and_height_take_the_number_studio_writes_with_printf() -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 72:
		rows.append("x,x")
	rows[71] = "Weight: %.2f kg,Poids : %.2f kg"
	rows[72] = "Height: %.2f m,Taille : %d m"
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	assert_str(_world.texts.label("wg.pokedex.weight", {"weight": "6.90"})).is_equal(
		"Weight: 6.90 kg"
	)
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.pokedex.weight", {"weight": "6,90"})).is_equal(
		"Poids : 6,90 kg"
	)
	assert_str(_world.texts.label("wg.pokedex.height", {"height": "0,70"})).is_equal(
		"Taille : 0,70 m"
	)


func test_a_weight_or_height_line_not_ending_in_its_unit_is_imperial_as_the_reference_tells(
) -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in 72:
		rows.append("x,x")
	rows[71] = "Weight: %.2f lbs.,Poids : %.2f KG"
	# A cell with a quote is quoted, the quote doubled.
	rows[72] = '"Height: %d\'%02d""",Taille : %.2f M'
	_world.sandbox.write("Data/Text/Dialogs/9000.csv", "\n".join(rows) + "\n")
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var sizes := {"weight": "6.90", "pounds": "15.22", "height": "0.70", "feet": 2, "inches": "03"}
	assert_str(_world.texts.label("wg.pokedex.weight", sizes)).is_equal("Weight: 15.22 lbs.")
	assert_str(_world.texts.label("wg.pokedex.height", sizes)).is_equal("Height: 2'03\"")
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.pokedex.weight", sizes)).is_equal("Poids : 6.90 KG")
	assert_str(_world.texts.label("wg.pokedex.height", sizes)).is_equal("Taille : 0.70 M")
