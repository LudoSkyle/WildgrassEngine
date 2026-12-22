extends GdUnitTestSuite

# A Pokémon's summary (feature 26): Pokémon made by the tests' maker, their
# names keys as an imported game's, keys simulated.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _words := Translation.new()
var _front: Texture2D
var _egg_front := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	_front = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	_words.locale = "en"
	for pair: Array in [
		["species.pichu", "Pichu"],
		["species.ralts", "Ralts"],
		["type.electric", "Electric"],
		["type.fairy", "Fairy"],
		["nature.lonely", "Lonely"],
		["ability.static", "Static"],
		["ability.static.text", "May paralyze on contact."],
		["move.cut", "Cut"],
		["move.cut.text", "Cuts the foe."],
		["move.growl", "Growl"],
		["move.tackle", "Tackle"],
		["zone.route", "Route 1"],
		["zone.cave", "Dark Cave"],
		["item.potion", "Potion"],
		["item.poke_ball", "Poké Ball"]
	]:
		_words.add_message(pair[0], pair[1])
	TranslationServer.add_translation(_words)
	for id: StringName in [&"electric", &"fairy"]:
		var type := WgType.new()
		type.id = id
		type.name = "type.%s" % id
		_world.types.register(type)
	for pair: Array in [
		[&"pichu", 172, [&"electric"]],
		[&"ralts", 280, [&"electric", &"fairy"]],
		[&"nidoranf", 29, [&"poison"]],
		[&"nidoranm", 32, [&"poison"]]
	]:
		var species := WgSpecies.new()
		species.id = pair[0]
		species.number = pair[1]
		species.name = "species.%s" % pair[0]
		var form := WgSpeciesForm.new()
		form.base_stats.assign(
			{
				&"hp": 40,
				&"attack": 40,
				&"defense": 40,
				&"speed": 40,
				&"special_attack": 40,
				&"special_defense": 40
			}
		)
		form.abilities.assign([&"static", &"static", &"static"])
		form.types.assign(pair[2])
		form.growth_rate = WgExperience.Growth.NORMAL
		form.female_rate = -1.0
		form.pictures[&"front"] = _front
		form.pictures[&"egg_front"] = _egg_front
		species.forms.append(form)
		_world.species.register(species)
	for pair: Array in [
		[&"cut", WgMove.Category.PHYSICAL, 50, 95],
		[&"growl", WgMove.Category.STATUS, 0, 0],
		[&"tackle", WgMove.Category.PHYSICAL, 40, 100]
	]:
		var move := WgMove.new()
		move.id = pair[0]
		move.name = "move.%s" % pair[0]
		move.description = "move.%s.text" % pair[0]
		move.type = &"electric"
		move.category = pair[1]
		move.power = pair[2]
		move.accuracy = pair[3]
		move.pp = 30
		_world.moves.register(move)
	var ability := WgAbility.new()
	ability.id = &"static"
	ability.name = "ability.static"
	ability.description = "ability.static.text"
	_world.abilities.register(ability)
	# Lonely: Attack raised, Defense lowered.
	var nature := WgNature.new()
	nature.id = &"lonely"
	nature.name = "nature.lonely"
	nature.stats.assign({&"attack": 110, &"defense": 90})
	_world.natures.register(nature)
	for id: StringName in [&"route", &"cave"]:
		var zone := WgZone.new()
		zone.id = id
		zone.name = "zone.%s" % id
		_world.zones.register(zone)
	for pair: Array in [[&"potion", "item.potion"], [&"poke_ball", "item.poke_ball"]]:
		var item := WgItem.new()
		item.id = pair[0]
		item.name = pair[1]
		_world.items.register(item)


func after_test() -> void:
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


func _made(id: StringName, options := {}) -> WgPokemon:
	var made := _world.pokemon.make(
		id,
		int(options.get("level", 10)),
		{"moves": options.get("moves", [&"tackle"]), "nature": &"lonely"}
	)
	made.trainer_name = "Alex"
	made.trainer_id = 1234567
	made.caught_in = &"route"
	made.caught_at = 1700000000
	made.caught_level = 5
	made.held_item = options.get("held", &"")
	made.steps_left = options.get("egg", 0)
	made.egg_how = options.get("how", &"")
	made.egg_in = &"cave"
	made.egg_at = options.get("egg_at", 1600000000)
	made.pokerus = options.get("pokerus", 0)
	made.status = options.get("status", &"")
	# Its code drawn at random: shiny one time in 4096, a ★ among its marks.
	made.set_shiny(false)
	return made


func _open(shown: WgPokemon, list: Array = []) -> WgSummaryScreen:
	return (
		_world.screens.open(
			&"summary", {"pokemon": shown, "list": list if not list.is_empty() else [shown]}
		)
		as WgSummaryScreen
	)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The page's texts, in the order written.
func _page(screen: WgSummaryScreen) -> Array[String]:
	var shown: Array[String] = []
	for child in screen.get_node("Page").get_children():
		if child is Label and (child as Label).visible:
			shown.append((child as Label).text)
	return shown


## `at`'s day on the machine, as the memo says it.
func _day(at: int) -> String:
	var day := Time.get_datetime_dict_from_unix_time(
		at + Time.get_time_zone_from_system().get("bias", 0) * 60
	)
	return "%02d/%02d/%04d" % [day["month"], day["day"], day["year"]]


func _top(screen: WgSummaryScreen, node: String) -> String:
	return (screen.get_node("Top/" + node) as Label).text


func test_memo_shows_where_it_comes_from_its_level_and_its_memo() -> void:
	var pichu := _made(&"pichu", {"held": &"potion", "pokerus": 0x13, "status": &"burn"})
	var screen := _open(pichu)
	assert_array([_top(screen, "Name"), _top(screen, "Marks")]).is_equal(
		["Pichu", "Poké Ball  PKRS  BRN"]
	)
	assert_object((screen.get_node("Top/Picture") as TextureRect).texture).is_same(_front)
	var to_next := WgExperience.total(WgExperience.Growth.NORMAL, 11) - pichu.experience
	var day := Time.get_datetime_dict_from_unix_time(
		1700000000 + Time.get_time_zone_from_system().get("bias", 0) * 60
	)
	assert_array(_page(screen)).is_equal(
		[
			"Name",
			"Pichu",
			"Dex No.",
			"172",
			"Lv.",
			"10",
			"Type",
			"Electric",
			"OT",
			"Alex",
			"ID No.",
			"34567",
			"Exp. Points",
			str(pichu.experience),
			"To Next Lv.",
			str(to_next),
			"Item",
			"Potion",
			(
				(
					"We first met one another on %02d/%02d/%04d, and it was "
					+ "Route 1! At the time, this Pokémon was Lv. 5."
				)
				% [day["month"], day["day"], day["year"]]
			)
		]
	)
	assert_int(screen.dex_number()).is_equal(172)
	assert_float(screen.level_progress()).is_equal(0.0)


func test_the_level_limit_needs_nothing_more_and_a_cured_pokemon_says_so() -> void:
	var pichu := _made(&"pichu", {"level": 100, "pokerus": 0x10})
	var screen := _open(pichu)
	assert_array([screen.to_next_level(), screen.level_progress()]).is_equal([0, 1.0])
	assert_str(_top(screen, "Marks")).is_equal("Poké Ball  PKRS ✓")
	assert_str(_page(screen)[17]).is_equal("None")


func test_an_egg_says_how_close_it_is_to_hatching_and_stays_on_memo() -> void:
	var expected := {
		10241: "It looks like this Egg will take a long time yet to hatch.",
		2561: "What will hatch from this? It doesn't seem close to hatching.",
		1281: "It appears to move occasionally. It may be close to hatching.",
		1280: "Sounds can be heard coming from inside! It will hatch soon!"
	}
	var got := "A mysterious Pokémon Egg that I was given in Dark Cave on %s.\n" % _day(1600000000)
	for steps: int in expected:
		var screen := _open(_made(&"ralts", {"egg": steps, "how": &"received"}))
		assert_array(_page(screen)).is_equal(["Name", "Egg", got + expected[steps]])
		(
			assert_array([_top(screen, "Name"), _top(screen, "Gender"), _top(screen, "Marks")])
			. is_equal(["Egg", "", "Poké Ball"])
		)
		assert_object((screen.get_node(screen.picture) as TextureRect).texture).is_same(_egg_front)
		_press("ui_right")
		assert_str(screen.page_shown).is_equal("memo")
		screen.close()
		await get_tree().process_frame


func test_an_egg_found_or_long_to_hatch_says_so_one_of_no_known_day_today() -> void:
	var form: WgSpeciesForm = _world.species.find(&"ralts").forms[0]
	var watch := "\nSounds can be heard coming from inside! It will hatch soon!"
	var shown := []
	for row: Array in [[10239, &"found"], [10240, &"found"], [10240, &""]]:
		form.hatch_steps = row[0]
		var egg := _made(&"ralts", {"egg": 5, "how": row[1]})
		shown.append(_open(egg)._egg_text())
	var today := _day(int(Time.get_unix_time_from_system()))
	shown.append(_open(_made(&"ralts", {"egg": 5, "egg_at": 0}))._egg_text())
	(
		assert_array(shown)
		. is_equal(
			[
				(
					(
						"A mysterious Pokémon Egg that I found in Route 1. That was on %s!"
						% _day(1600000000)
					)
					+ watch
				),
				(
					(
						"A very mysterious Pokémon Egg I found in Route 1. That was on %s!"
						% _day(1600000000)
					)
					+ watch
				),
				(
					(
						"A very mysterious Pokémon Egg I received in Dark Cave. That was on %s!"
						% _day(1600000000)
					)
					+ watch
				),
				(
					"A very mysterious Pokémon Egg I received in Dark Cave. That was on %s!" % today
					+ watch
				),
			]
		)
	)


func test_a_pokemon_hatched_from_an_egg_says_when_and_where_the_egg_was_got() -> void:
	var received := _made(&"pichu", {"how": &"received"})
	var found := _made(&"pichu", {"how": &"found", "egg_at": 0})
	(
		assert_array([_open(received).memo(), _open(found).memo()])
		. is_equal(
			[
				(
					(
						"I first met it when it hatched from an Egg. I received the Egg on %s from "
						+ "Dark Cave. It hatched on %s when I was in Route 1!"
					)
					% [_day(1600000000), _day(1700000000)]
				),
				(
					(
						"I first met it when it hatched from an Egg. I found the Egg on %s in Dark "
						+ "Cave. It hatched on %s when I was in Route 1!"
					)
					% [_day(1700000000), _day(1700000000)]
				),
			]
		)
	)


func test_stats_mark_the_nature_s_stats_and_show_the_ability() -> void:
	var pichu := _made(&"pichu")
	pichu.evs[&"attack"] = 12
	pichu.ivs[&"attack"] = 31
	var screen := _open(pichu)
	_press("ui_right")
	var shown := _page(screen)
	assert_str(shown[0]).is_equal("This Pokémon is pretty Lonely by nature.")
	assert_array(shown.slice(1, 3)).is_equal(["HP", "%d/%d" % [pichu.hp, pichu.max_hp()]])
	var attack := shown.find("Attack ▲")
	assert_array([shown[attack + 1], shown[attack + 2], shown[attack + 3]]).is_equal(
		[str(pichu.stat(&"attack")), "EV: 12", "IV: 31"]
	)
	assert_bool(shown.has("Defense ▼")).is_true()
	assert_bool(shown.has("Speed")).is_true()
	assert_array(shown.slice(shown.size() - 2)).is_equal(
		["Ability : Static", "May paralyze on contact."]
	)
	var labels := screen.get_node("Page").get_children().filter(
		func(node: Node) -> bool: return node is Label and (node as Label).visible
	)
	var colors := {}
	for label: Label in labels:
		colors[label.text] = label.modulate
	assert_array([colors["Attack ▲"], colors["Defense ▼"], colors["Speed"]]).is_equal(
		[WgSummaryConfig.new().raised_color, WgSummaryConfig.new().lowered_color, Color.WHITE]
	)


func test_moves_show_their_pp_and_the_one_under_the_cursor() -> void:
	var pichu := _made(&"pichu", {"moves": [&"cut", &"growl"]})
	var screen := _open(pichu)
	_press("ui_left")
	assert_str(screen.page_shown).is_equal("moves")
	assert_array(_page(screen)).is_equal(
		[
			"Cut",
			"Electric",
			"PP 30/30",
			"Growl",
			"Electric",
			"PP 30/30",
			"Type",
			"Electric",
			"Category",
			"Physical",
			"Power",
			"50",
			"Accuracy",
			"95",
			"Cuts the foe."
		]
	)
	_press("ui_accept")
	_press("ui_right")
	assert_array(_page(screen).slice(6)).is_equal(
		[
			"Type",
			"Electric",
			"Category",
			"Status",
			"Power",
			"---",
			"Accuracy",
			"---",
			"move.growl.text"
		]
	)


func test_moves_are_picked_and_swapped_cancel_letting_go_then_stopping() -> void:
	var pichu := _made(&"pichu", {"moves": [&"cut", &"growl", &"tackle"]})
	var screen := _open(pichu)
	_press("ui_left")
	_press("ui_accept")
	assert_bool(screen.picking).is_true()
	assert_str((screen.get_node("Keys") as Label).text).is_equal("Confirm: switch  Cancel: cancel")
	_press("ui_accept")
	assert_int(screen.move_held).is_equal(0)
	_press("ui_down")
	_press("ui_accept")
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"growl", &"cut"])
	)
	assert_int(screen.move_held).is_equal(-1)
	# While picking, the Pokémon and the page stay.
	_press("ui_accept")
	_press("ui_cancel")
	assert_array([screen.picking, screen.move_held, screen.page_shown]).is_equal(
		[true, -1, &"moves"]
	)
	_press("ui_cancel")
	assert_bool(screen.picking).is_false()
	assert_bool(screen.is_closed()).is_false()
	_press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_the_move_cursor_wraps_as_the_reference_s() -> void:
	(
		assert_array(
			[
				WgSummaryScreen.move_above(0, 4),
				WgSummaryScreen.move_above(1, 4),
				WgSummaryScreen.move_above(0, 2),
				WgSummaryScreen.move_above(1, 3),
				WgSummaryScreen.move_above(3, 4)
			]
		)
		. is_equal([2, 3, 0, 1, 1])
	)
	(
		assert_array(
			[
				WgSummaryScreen.move_below(0, 4),
				WgSummaryScreen.move_below(2, 4),
				WgSummaryScreen.move_below(3, 4),
				WgSummaryScreen.move_below(1, 3)
			]
		)
		. is_equal([2, 0, 1, 1])
	)
	var screen := _open(_made(&"pichu", {"moves": [&"cut", &"growl", &"tackle"]}))
	_press("ui_left")
	_press("ui_accept")
	var seen: Array[int] = []
	for action: String in ["ui_left", "ui_right", "ui_right", "ui_up"]:
		_press(action)
		seen.append(screen.move_cursor)
	assert_array(seen).is_equal([2, 0, 1, 1])


func test_up_and_down_show_the_list_s_other_pokemon_an_egg_on_memo() -> void:
	var pichu := _made(&"pichu")
	var egg := _made(&"ralts", {"egg": 100})
	var screen := _open(pichu, [pichu, egg])
	_press("ui_right")
	_press("ui_down")
	assert_array([screen.pokemon, screen.page_shown, _top(screen, "Name")]).is_equal(
		[egg, &"memo", "Egg"]
	)
	_press("ui_down")
	assert_object(screen.pokemon).is_same(pichu)
	_press("ui_up")
	assert_object(screen.pokemon).is_same(egg)
	assert_str((screen.get_node("Keys") as Label).text).is_equal("Up/Down: next  Cancel: quit")


func test_the_pages_turn_round_and_the_keys_name_where_they_lead() -> void:
	var screen := _open(_made(&"pichu"))
	assert_str((screen.get_node("Keys") as Label).text).is_equal("< Moves  Stats >  Cancel: quit")
	var seen: Array[StringName] = []
	for _turn in 3:
		_press("ui_right")
		seen.append(screen.page_shown)
	assert_array(seen).is_equal([&"stats", &"moves", &"memo"])


## Each label shown: its text, its alignment, its colour.
func _looks(screen: WgSummaryScreen) -> Array:
	var looks := []
	for child in screen.get_node("Page").get_children():
		if child is Label and (child as Label).visible:
			looks.append(
				[
					(child as Label).text,
					(child as Label).horizontal_alignment,
					(child as Label).modulate
				]
			)
	return looks


func test_the_page_s_labels_are_made_once_and_reused_without_what_another_page_set() -> void:
	var pichu := _made(&"pichu", {"moves": [&"cut", &"growl"]})
	var other := _made(&"pichu", {"moves": [&"cut"]})
	var screen := _open(pichu, [pichu, other])
	for _turn in 3:
		_press("ui_right")
	var made := screen.get_node("Page").get_children()
	# Every page, the other Pokémon, the move cursor: nothing more is made.
	for _turn in 3:
		_press("ui_right")
		_press("ui_down")
	_press("ui_right")
	_press("ui_right")
	_press("ui_accept")
	_press("ui_right")
	assert_array(screen.get_node("Page").get_children()).is_equal(made)
	# The moves show no bar.
	assert_str(screen.page_shown).is_equal("moves")
	(
		assert_array(
			made.filter(
				func(node: Node) -> bool: return node is ColorRect and (node as ColorRect).visible
			)
		)
		. is_empty()
	)
	# Back on Memo, as a screen opened on it: the stats' colours and the
	# values' right alignment stayed on their page.
	_press("ui_cancel")
	_press("ui_right")
	_press("ui_down")
	assert_array([screen.page_shown, screen.pokemon]).is_equal([&"memo", pichu])
	var fresh := _open(pichu, [pichu, other])
	assert_array(_looks(screen)).is_equal(_looks(fresh))


func test_the_party_screen_opens_it_on_the_pokemon_with_its_party() -> void:
	var pichu := _made(&"pichu")
	var ralts := _made(&"ralts")
	_world.party.add(pichu)
	_world.party.add(ralts)
	_world.screens.open(&"party")
	_press("ui_right")
	_press("ui_accept")
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	_press("ui_accept")
	for _frame in 3:
		await get_tree().process_frame
	var screen := _world.screens.top() as WgSummaryScreen
	assert_object(screen).is_not_null()
	assert_array([screen.pokemon, screen.list.size(), screen.index]).is_equal([ralts, 2, 1])
	assert_object(screen.zones).is_same(_world.zones)
	assert_str(_page(screen)[1]).is_equal("Ralts")


## Counts the cries asked for.
class CountingAudio:
	extends WgAudioService
	var cries: Array[StringName] = []

	func cry(species: StringName, _form := 0, _volume := 1.0, _force := false) -> bool:
		cries.append(species)
		return true


func test_its_cry_plays_on_opening_and_on_each_other_pokemon_never_an_egg_s() -> void:
	var audio := CountingAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = audio
	var pichu := _made(&"pichu")
	var egg := _made(&"ralts", {"egg": 100})
	var given := {"pokemon": pichu, "list": [pichu, egg]}
	_world.screens.open(&"summary", given)
	_press("ui_down")
	_press("ui_down")
	assert_array(audio.cries).is_equal([&"pichu", &"pichu"])
	# Alone in its list: up and down do nothing, no cry again.
	given["list"] = [pichu]
	_world.screens.top().close()
	await get_tree().process_frame
	audio.cries.clear()
	_world.screens.open(&"summary", given)
	_press("ui_down")
	assert_array(audio.cries).is_equal([&"pichu"])


func test_its_number_is_the_shown_pokedex_s_and_000_when_not_in_it() -> void:
	_world.sandbox.write_json("config/pokedex.json", {"dexes": ["local"]})
	var local := WgDex.new()
	local.id = &"local"
	local.creatures.assign([{"species": &"ralts", "form": 0}, {"species": &"pichu", "form": 0}])
	_world.pokedex.register(local)
	assert_int(_open(_made(&"pichu")).dex_number()).is_equal(2)
	local.creatures.assign([{"species": &"ralts", "form": 0}])
	var screen := _open(_made(&"pichu"))
	assert_str(_page(screen)[3]).is_equal("000")


func test_a_shiny_one_is_marked_and_a_species_naming_its_gender_shows_no_sign() -> void:
	_world.sandbox.write_json("config/summary.json", {"gender_in_name": ["pichu"]})
	var pichu := _made(&"pichu")
	pichu.set_shiny(true)
	pichu.gender = WgPokemon.Gender.MALE
	var ralts := _made(&"ralts")
	ralts.gender = WgPokemon.Gender.FEMALE
	var screen := _open(pichu, [pichu, ralts])
	assert_array([_top(screen, "Gender"), _top(screen, "Marks")]).is_equal(["", "Poké Ball  ★"])
	_press("ui_down")
	assert_str(_top(screen, "Gender")).is_equal("♀")


func test_by_default_the_two_nidoran_show_no_gender_sign() -> void:
	var female := _made(&"nidoranf")
	female.gender = WgPokemon.Gender.FEMALE
	var male := _made(&"nidoranm")
	male.gender = WgPokemon.Gender.MALE
	var pichu := _made(&"pichu")
	pichu.gender = WgPokemon.Gender.MALE
	var screen := _open(female, [female, male, pichu])
	var signs: Array[String] = [_top(screen, "Gender")]
	for _next in 2:
		_press("ui_down")
		signs.append(_top(screen, "Gender"))
	assert_array(signs).is_equal(["", "", "♂"])


func test_the_memo_s_date_is_the_machine_s_day() -> void:
	var pichu := _made(&"pichu")
	# 23:30 in Greenwich: another day east of it.
	pichu.caught_at = 1700004600
	var day := Time.get_datetime_dict_from_unix_time(
		1700004600 + Time.get_time_zone_from_system().get("bias", 0) * 60
	)
	assert_str(_open(pichu).memo()).contains(
		"%02d/%02d/%04d" % [day["month"], day["day"], day["year"]]
	)


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


## The audio service, what the screen plays recorded instead.
class Recorded:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)

	func cry(_species: StringName, _form := 0, _volume := 1.0, _force := false) -> bool:
		return true


func _recorded() -> Recorded:
	var audio := Recorded.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = audio
	return audio


# Feature 45: while moves are picked, the pointer moves the cursor on a
# move and a click holds it or swaps it; the wheel and the right button
# are keys.
func test_the_pointer_moves_the_cursor_on_a_move_a_click_holds_and_swaps() -> void:
	var audio := _recorded()
	var pichu := _made(&"pichu", {"moves": [&"cut", &"growl", &"tackle"]})
	var screen := _open(pichu, [pichu, _made(&"pichu")])
	await get_tree().process_frame
	var place := func(at: int) -> Control:
		return screen.get_node("Page/MovePointer%d" % at) as Control
	_press("ui_left")
	# Not picking: the moves take nothing.
	Mouse.move_onto(place.call(1))
	Mouse.press_on(place.call(1))
	assert_array([screen.move_cursor, screen.picking]).is_equal([0, false])
	_press("ui_accept")
	Mouse.move_onto(place.call(1))
	Mouse.move_onto(place.call(1))
	assert_int(screen.move_cursor).is_equal(1)
	assert_bool(_page(screen).has("> Growl")).is_true()
	Mouse.press_on(place.call(3))
	assert_array([screen.move_cursor, screen.move_held]).is_equal([1, -1])
	Mouse.press_on(place.call(2))
	assert_array([screen.move_cursor, screen.move_held]).is_equal([2, 2])
	Mouse.press_on(place.call(0))
	(
		assert_array(pichu.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"growl", &"cut"])
	)
	assert_array(audio.played).is_equal([&"cursor", &"confirm", &"confirm"])
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(screen.move_cursor).is_equal(2)
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.picking).is_false()
	# On another page, the moves' places take nothing.
	_press("ui_left")
	screen.picking = true
	Mouse.move_onto(place.call(1))
	assert_int(screen.move_cursor).is_equal(2)
	screen.picking = false
	_button(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(screen.index).is_equal(1)
	_button(MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_true()
