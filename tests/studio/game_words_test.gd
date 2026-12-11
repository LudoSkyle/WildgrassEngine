extends GdUnitTestSuite

# A game's own words beside the Studio layer's lines (feature 10 bis): the
# game's text for a key wins, in the languages it gives.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _studio: StudioProject.Studio
var _game: Translation


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	if _game != null:
		TranslationServer.remove_translation(_game)
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func test_a_game_s_own_text_for_a_key_wins_over_studio_s_line_in_its_language() -> void:
	_world.sandbox.write(
		"Data/Text/Dialogs/100014.csv", "en,fr\nPOKÉMON,Pokémon\nPOKÉDEX,Pokédex\nBAG,Sac\n"
	)
	TranslationServer.clear()
	# The game's words, given to Godot before the layer, as a project's are.
	_game = Translation.new()
	_game.locale = "en"
	_game.add_message("wg.menu.bag", "Satchel")
	TranslationServer.add_translation(_game)
	_studio = StudioProject.install(_world)
	_world.texts.language = "en"
	assert_str(_world.texts.label("wg.menu.bag")).is_equal("Satchel")
	assert_str(_world.texts.label("wg.menu.pokedex")).is_equal("POKÉDEX")
	# A language the game does not give: Studio's line.
	_world.texts.language = "fr"
	assert_str(_world.texts.label("wg.menu.bag")).is_equal("Sac")
