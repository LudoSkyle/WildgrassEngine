extends GdUnitTestSuite

const TextWorld := preload("res://tests/support/text_world.gd")
const EngineWords := preload("res://tests/support/engine_words.gd")

var _world: TextWorld
var _added_actions: Array[String] = []
var _french: Translation


func before_test() -> void:
	_world = TextWorld.new()
	_added_actions = []


func after_test() -> void:
	if _french != null:
		TranslationServer.remove_translation(_french)
		_french = null
	for action in _added_actions:
		InputMap.erase_action(action)
	_world.cleanup()


func _format(text: String, escape := false) -> String:
	return _world.texts.format(text, escape)


func _action(action: String, event: InputEvent) -> void:
	InputMap.add_action(action)
	InputMap.action_add_event(action, event)
	_added_actions.append(action)


func test_a_value_fills_its_placeholder_and_a_callable_is_called_each_time() -> void:
	var calls := [0]
	_world.texts.set_value(&"player", "Ludo")
	_world.texts.set_value(
		&"steps",
		func() -> int:
			calls[0] += 1
			return calls[0]
	)
	assert_str(_format("{player} walked {steps} steps.")).is_equal("Ludo walked 1 steps.")
	assert_str(_format("{steps}")).is_equal("2")
	_world.texts.set_value(&"player", null)
	assert_str(_format("{player}")).is_equal("{player}")


func test_a_choice_follows_the_truth_of_its_value() -> void:
	var cases := {
		true: "yes",
		false: "no",
		1: "yes",
		0: "no",
		0.5: "yes",
		"x": "yes",
		"": "no",
		Vector2.ZERO: "yes"
	}
	for shown: Variant in cases:
		_world.texts.set_value(&"it", shown)
		assert_str(_format("{it?yes|no}")).override_failure_message(str(shown)).is_equal(
			cases[shown]
		)
	_world.texts.set_value(&"player_girl", true)
	assert_str(_format("Ready{player_girl?e|}?")).is_equal("Readye?")


func test_the_text_value_hook_gives_computed_values() -> void:
	_world.texts.set_value(&"badges", 1)
	_world.hooks.add(
		&"text_value",
		&"game",
		func(found: Variant, value_name: StringName) -> Variant:
			return 8 if value_name == &"badges" else found
	)
	assert_str(_format("{badges} badges")).is_equal("8 badges")


func test_key_names_the_key_bound_to_an_action_else_its_first_input() -> void:
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	_action("wg_talk", space)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	_action("wg_pad", button)
	assert_str(_format("Press {key:wg_talk}.")).is_equal("Press Space.")
	assert_str(_format("{key:wg_pad}")).is_equal(button.as_text())
	_world.hooks.add(
		&"key_name",
		&"glyphs",
		func(shown: String, action: String) -> String: return "Ⓐ" if action == "wg_pad" else shown
	)
	assert_str(_format("{key:wg_pad}")).is_equal("Ⓐ")
	assert_str(_format("{key:wg_none}")).is_equal("{key:wg_none}")


func test_what_is_missing_stays_as_written_and_is_logged_once() -> void:
	# A branch on a value never set takes its second form, quietly: a plural
	# not said is one.
	assert_str(_format("{nobody} {nobody} {it?a|b} {key:wg_none}")).is_equal(
		"{nobody} {nobody} b {key:wg_none}"
	)
	_format("{nobody}")
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"WARN no value for {nobody}",
				"WARN no value for {key:wg_none}",
			]
		)
	)


func test_escaping_applies_to_what_values_put_in_only() -> void:
	_world.texts.set_value(&"player", "[page]Bob")
	_world.texts.set_value(&"flag", true)
	assert_str(_format("{player} [b]x[/b] {flag?[i]y[/i]|}", true)).is_equal(
		"[lb]page]Bob [b]x[/b] [i]y[/i]"
	)
	assert_str(_format("{player}")).is_equal("[page]Bob")


func _shout(argument: String) -> Variant:
	return argument.to_upper() if argument != "none" else null


func test_a_plugin_adds_placeholders_and_rewrites_texts_first() -> void:
	_world.texts.add_placeholder("shout", _shout)
	assert_str(_format("Hey {shout:you}! {shout:none}")).is_equal("Hey YOU! {shout:none}")
	_world.hooks.add(
		&"text_tokens",
		&"test",
		func(text: String) -> String: return text.replace("<<", "{shout:").replace(">>", "}")
	)
	assert_str(_format("<<loud>>")).is_equal("LOUD")
	assert_array(_world.logged).is_equal(["WARN no value for {shout:none}"])


func test_a_label_is_translated_then_filled() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("File {slot}", "Partie {slot}")
	TranslationServer.add_translation(french)
	_world.texts.language = "fr"
	assert_str(_world.texts.label("File {slot}", {"slot": 2})).is_equal("Partie 2")
	TranslationServer.remove_translation(french)


func test_money_is_grouped_as_the_language_writes_it_and_digits_only_with_no_group() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("wg.number.group", "\u202f")
	french.add_message("Cost", "{money} $")
	TranslationServer.add_translation(french)
	var texts := _world.texts
	(
		assert_array([texts.money(0), texts.money(999), texts.money(1000), texts.money(-1234567)])
		. is_equal(["0", "999", "1,000", "-1,234,567"])
	)
	# `{money}` a whole number is money; any other value, or a text, as it is.
	assert_str(texts.format("${money}, {count}", false, {"money": 12000, "count": 12000})).is_equal(
		"$12,000, 12000"
	)
	assert_str(texts.format("{money}", false, {"money": "12000"})).is_equal("12000")
	assert_str(texts.label_in("fr", "Cost", {"money": 12000})).is_equal("12\u202f000 $")
	TranslationServer.remove_translation(french)
	# No group given: digits only.
	TranslationServer.clear()
	assert_str(texts.money(12000)).is_equal("12000")
	EngineWords.reset()


func test_an_article_follows_its_name_s_gender_elided_before_a_vowel() -> void:
	var french := Translation.new()
	french.locale = "fr"
	var words := {
		"wg.article.definite.m": "le ",
		"wg.article.definite.f": "la ",
		"wg.article.definite.elided": "l’",
		"wg.article.definite.plural": "les ",
	}
	var items := {
		"scizorite": ["Cizayoxite", "f"],
		"mega_glasses": ["Méga-Lunettes", "fp"],
		"white_herb": ["Herbe Blanche", "f'"],
		"elixir": ["Élixir", "m"],
		"mega_bracelet": ["Méga-Bracelet", "m"],
		"potion": ["Potion", ""],
	}
	for item: String in items:
		words["item.%s.name" % item] = items[item][0]
		if not str(items[item][1]).is_empty():
			words["item.%s.gender" % item] = items[item][1]
	for key: String in words:
		french.add_message(key, words[key])
	TranslationServer.add_translation(french)
	_world.texts.language = "fr"
	var said: Array[String] = []
	for item: String in items:
		var values := _world.texts.named({"item": "item.%s.name" % item})
		said.append(_world.texts.format("{article:definite:item}{item}", false, values))
	(
		assert_array(said)
		. is_equal(
			[
				"la Cizayoxite",
				"les Méga-Lunettes",
				"l’Herbe Blanche",
				"l’Élixir",
				"le Méga-Bracelet",
				"Potion",
			]
		)
	)
	assert_bool(_world.texts.named({"item": "item.mega_glasses.name"})["item_plural"]).is_true()
	assert_bool(_world.texts.named({"item": "item.scizorite.name"})["item_plural"]).is_false()
	assert_bool(_world.texts.named({"item": "item.potion.name"}).has("item_gender")).is_false()
	# Only a name key: a key that does not end `.name` has no gender beside it.
	french.add_message("item.potion.gender", "f")
	assert_bool(_world.texts.named({"item": "item.potion"}).has("item_gender")).is_false()
	assert_array(_world.logged).is_empty()
	TranslationServer.remove_translation(french)


func test_a_vowel_said_as_a_consonant_marked_star_does_not_elide() -> void:
	_french_names(
		{
			"species.eevee": ["Évoli", "m"],
			"species.yanma": ["Yanma", "m*"],
			"species.chimchar": ["Ouisticram", "m*"],
			"species.yveltal": ["Yveltal", "m"],
		}
	)
	(
		assert_array(
			_said_with_article(
				["species.eevee", "species.yanma", "species.chimchar", "species.yveltal"]
			)
		)
		. is_equal(["L’Évoli", "Le Yanma", "Le Ouisticram", "L’Yveltal"])
	)
	assert_array(_world.logged).is_empty()


func test_a_species_and_a_trainer_class_take_the_gender_beside_their_name() -> void:
	var names := {
		"species.pichu": ["Pichu", "m"],
		"species.swellow": ["Hélédelle", "m'"],
		"species.hoothoot": ["Hoothoot", "m"],
		"species.stantler": ["Cerfrousse", ""],
		"trainer_class.youngster": ["Gamin", "m"],
		"trainer_class.ace_trainer": ["Topdresseuse", "f"],
		"trainer_class.expert": ["Expert", "m"],
		"trainer_class.staff": ["Staff", ""],
	}
	_french_names(names)
	(
		assert_array(_said_with_article(names.keys()))
		. is_equal(
			[
				"Le Pichu",
				"L’Hélédelle",
				"Le Hoothoot",
				"Cerfrousse",
				"Le Gamin",
				"La Topdresseuse",
				"L’Expert",
				"Staff",
			]
		)
	)
	# A nickname is no key: no gender, no article.
	var nicknamed := _world.texts.named({"name": "Razor"})
	assert_bool(nicknamed.has("name_gender")).is_false()
	(
		assert_str(_world.texts.format("{article:definite_capital:name}{name}", false, nicknamed))
		. is_equal("Razor")
	)
	assert_array(_world.logged).is_empty()


## The game's French definite articles, and `names` (a key before `.name`:
## [its French name, its gender, none if empty]), French shown.
func _french_names(names: Dictionary) -> void:
	_french = Translation.new()
	_french.locale = "fr"
	var words := {
		"wg.article.definite_capital.m": "Le ",
		"wg.article.definite_capital.f": "La ",
		"wg.article.definite_capital.elided": "L’",
		"wg.article.definite_capital.plural": "Les ",
	}
	for key: String in names:
		words[key + ".name"] = names[key][0]
		if not str(names[key][1]).is_empty():
			words[key + ".gender"] = names[key][1]
	for key: String in words:
		_french.add_message(key, words[key])
	TranslationServer.add_translation(_french)
	_world.texts.language = "fr"


## Each name key `keys` (before `.name`) named, then said with its article.
func _said_with_article(keys: Array) -> Array[String]:
	var said: Array[String] = []
	for key: String in keys:
		var values := _world.texts.named({"name": key + ".name"})
		said.append(_world.texts.format("{article:definite_capital:name}{name}", false, values))
	return said
