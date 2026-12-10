extends GdUnitTestSuite

# The shops' words on Studio's lines (feature 34): each key its line, its
# codes the engine's placeholders, French's article by `{vowel}`, a plural
# branch said for one, a count after the line that has none.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var buying := {
		9: ["$[VAR NUM7(0000,002C)]", "[VAR NUM7(0000,E07F)] $", "[VAR NUM7(0000,E07F)] $", ""],
		17: ["In Bag:", "Dans le Sac :", "Llevas:", "가지고 있는 개수"],
		23:
		[
			"[VAR ITEMPLUR1][VAR ITEM2(0000)]? Certainly. How many would you like?",
			"Combien [VAR ITEMPLUR1][VAR 1408(0000)][VAR ITEM2(0000)] vous faut-il ?",
			"",
			""
		],
		24: ["You don’t have enough money.", "", "", ""],
		25:
		[
			(
				"You want [VAR NUM2(0001)] [VAR ITEMPLUR0][VAR ITEM2(0000)]. That will be "
				+ "$[VAR NUM7(0002,002C)]. Is that OK?"
			),
			"",
			"",
			""
		],
		29: ["Here you go. Thank you.", "", "", ""],
		31: ["You can’t take any more of this item.", "", "", ""],
		32: ["You also get a Premier Ball as an added bonus.", "", "", ""],
		35: ["No. [VAR NUM3(0000)], [VAR MOVE(0001)]? That will be $[VAR NUM7(0002,002C)]. OK?"],
		94:
		[
			(
				"So [VAR NUM2(0001)] [VAR ITEM2(0000)]... Your total comes to "
				+ "$[VAR NUM7(0002,002C)], OK?"
			),
			"",
			(
				"Pues [VAR NUM2(0001)] [VAR ITEM2(0000)] te saldrá[VAR NUMBRNCH(0001,0100)]n "
				+ "por [VAR NUM7(0002,E07F)] $."
			),
			""
		],
	}
	_write(100011, "en,fr,es,ko", buying)
	var selling := {
		170:
		[
			"How many [VAR ITEMPLUR1][VAR ITEM2(0000)] will you sell?",
			"Combien voulez-vous vendre [VAR ITEMPLUR1][VAR 1408(0000)][VAR ITEM2(0000)] ?"
		],
		171: ["I can pay $[VAR NUM7(0000,002C)]. Would that be OK?", ""],
		172: ["Turned over the [VAR ITEM2(0000)] and received $[VAR NUM7(0001,002C)].", ""],
		174: ["[VAR ITEM2(0000)]? Oh no, I can’t buy th[VAR NUMBRNCH(0000,0302)]atose.", ""],
	}
	_write(100022, "en,fr", selling)
	_write(100055, "en", {16: ["There’s no room for another Pokémon."]})
	_write(9003, "en,ko", {0: ["In stock : ", ""]})
	var keys := {
		152: [": use", ": utiliser"],
		155: [": sell", ": vendre"],
		156: [": plant", ": planter"],
		157: [": give", ": donner"],
	}
	_write(9000, "en,fr", keys)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


## Studio's file `file`, columns `header`, its lines `said` (line ->
## cells), each other line "x".
func _write(file: int, header: String, said: Dictionary) -> void:
	var rows := PackedStringArray([header])
	for line in (said.keys().max() as int) + 1:
		var cells: Array = said.get(line, [])
		var quoted := PackedStringArray()
		for column in header.split(",").size():
			var cell: String = cells[column] if column < cells.size() else "x"
			quoted.append('"%s"' % cell)
		rows.append(",".join(quoted))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


## `key`'s words in `language`, with `values`.
func _said(language: String, key: String, values := {}) -> String:
	_world.texts.language = language
	return _world.texts.label(key, values)


func test_buying_says_studio_s_lines_their_codes_the_engine_s_placeholders() -> void:
	var item := {"count": 3, "item": "Potions", "money": 900}
	var said := [
		_said("en", "wg.shop.no_money"),
		_said("en", "wg.shop.full"),
		_said("en", "wg.shop.thanks"),
		_said("en", "wg.shop.bonus", {"count": 1, "item": "Premier Ball"}),
		_said("en", "wg.shop.how_many", {"item": "Potions", "vowel": false}),
		_said("en", "wg.shop.confirm", item),
		_said("en", "wg.shop.one", {"count": 1, "item": "Bell", "money": 500}),
		_said("en", "wg.shop.tm", {"number": "06", "move": "Toxic", "money": 3000}),
		_said("en", "wg.shop.no_room"),
	]
	(
		assert_array(said)
		. is_equal(
			[
				"You don’t have enough money.",
				"You can’t take any more of this item.",
				"Here you go. Thank you.",
				"You also get a Premier Ball as an added bonus.",
				"Potions? Certainly. How many would you like?",
				"You want 3 Potions. That will be $900. Is that OK?",
				"So 1 Bell... Your total comes to $500, OK?",
				"No. 06, Toxic? That will be $3,000. OK?",
				"There’s no room for another Pokémon.",
			]
		)
	)


func test_french_says_its_article_by_the_vowel_and_one_bought_is_said_singular() -> void:
	var said := [
		_said("fr", "wg.shop.how_many", {"item": "Potions", "vowel": false}),
		_said("fr", "wg.shop.how_many", {"item": "Antidotes", "vowel": true}),
		_said("fr", "wg.shop.sell_how_many", {"item": "Antidotes", "vowel": true}),
		_said("es", "wg.shop.one", {"count": 1, "item": "Poké Ball", "money": 1200}),
	]
	(
		assert_array(said)
		. is_equal(
			[
				"Combien de Potions vous faut-il ?",
				"Combien d’Antidotes vous faut-il ?",
				"Combien voulez-vous vendre d’Antidotes ?",
				"Pues 1 Poké Ball te saldrá por 1\u202f200 $.",
			]
		)
	)


func test_selling_says_studio_s_lines_a_refused_item_said_singular() -> void:
	var said := [
		_said("en", "wg.shop.sell_how_many", {"item": "Potions", "vowel": false}),
		_said("en", "wg.shop.sell_confirm", {"money": 1500}),
		_said("en", "wg.shop.sold", {"item": "Potion", "money": 1500}),
		_said("en", "wg.shop.cannot_sell", {"item": "Bell", "count": 2}),
	]
	(
		assert_array(said)
		. is_equal(
			[
				"How many Potions will you sell?",
				"I can pay $1,500. Would that be OK?",
				"Turned over the Potion and received $1,500.",
				"Bell? Oh no, I can’t buy that.",
			]
		)
	)


func test_the_counts_follow_their_line_spaced_once() -> void:
	var said := [
		_said("en", "wg.shop.held", {"count": 3}),
		_said("fr", "wg.shop.held", {"count": 3}),
		_said("ko", "wg.shop.held", {"count": 3}),
		_said("en", "wg.shop.in_stock", {"count": 2}),
		# No line of its own in Korean: English's.
		_said("ko", "wg.shop.in_stock", {"count": 2}),
	]
	assert_array(said).is_equal(
		["In Bag: 3", "Dans le Sac : 3", "가지고 있는 개수 3", "In stock : 2", "In stock : 2"]
	)


func test_the_bag_s_first_key_says_sell_when_selling_studio_s_word() -> void:
	var said: Array[String] = []
	for key: String in ["action", "sell", "plant", "give"]:
		said.append(_said("fr", "wg.bag.key_" + key))
	assert_array(said).is_equal([": utiliser", ": vendre", ": planter", ": donner"])
