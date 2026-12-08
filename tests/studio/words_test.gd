extends GdUnitTestSuite

# The Studio layer's words (feature 5): it writes keys only, the engine's
# and its own; its own are in its tests' words, not the engine's.

const WrittenKeys := preload("res://tests/support/written_keys.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

const FOLDER := "res://addons/wildgrass/studio/"
const ENGINE_WORDS := "res://tests/support/engine_words.en.po"


func test_every_key_the_layer_writes_has_its_english_and_its_line_in_the_list() -> void:
	var keys := WrittenKeys.keys_in(FOLDER)
	assert_array(keys).contains(["wg.bag.key_action", "wg.slots.badges", "wg.yes"])
	var own := load(StudioWords.PATH) as Translation
	var engine := load(ENGINE_WORDS) as Translation
	assert_array(WrittenKeys.missing(keys, own, [engine])).is_empty()
	# None of its own is the engine's too.
	var shared: Array[String] = []
	for key: String in own.get_message_list():
		if not key.is_empty() and not String(engine.get_message(key)).is_empty():
			shared.append(key)
	assert_array(shared).is_empty()
