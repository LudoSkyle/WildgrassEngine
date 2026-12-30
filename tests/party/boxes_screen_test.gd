extends GdUnitTestSuite

# The PC's box screen (feature 37): Pokémon made by the tests' maker, keys
# simulated, the message box written at once.

const World := preload("res://tests/support/boxes_screen_world.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_box_shown_is_the_current_one_its_places_the_party_s_its_name_and_wallpaper() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"held": &"potion"}]])
	var stored := _world.stored(2, 7, &"ralts")
	_world.boxes.set_wallpaper(2, 4)
	_world.boxes.current = 2
	var screen := _world.open()
	assert_int(screen.box).is_equal(2)
	assert_str(_world.label(screen, "Box/Name")).is_equal("Box 3")
	var colors := screen.wallpaper_colors
	assert_that((screen.get_node("Box/Wallpaper") as ColorRect).color).is_equal(colors[3])
	assert_int(screen.get_node("Box/Places").get_child_count()).is_equal(30)
	assert_int(screen.get_node("Party").get_child_count()).is_equal(6)
	assert_object(_world.box_place(screen, 7).pokemon).is_same(stored)
	assert_object(_world.box_place(screen, 6).pokemon).is_null()
	assert_object(_world.party_place(screen, 1).pokemon).is_same(_world.party.at(1))
	assert_bool(_world.held(_world.party_place(screen, 1))).is_true()
	assert_bool(_world.held(_world.party_place(screen, 0))).is_false()
	assert_object(_world.party_place(screen, 2).pokemon).is_null()
	(
		assert_that(_world.box_place(screen, 1).position - _world.box_place(screen, 0).position)
		. is_equal(screen.place_step * Vector2(1, 0))
	)
	assert_that(_world.box_place(screen, 6).position).is_equal(screen.place_step * Vector2(0, 1))
	assert_that(_world.party_place(screen, 3).position).is_equal(screen.party_positions[3])
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: select  Cancel: quit")
	assert_str(_world.prompt(screen)).is_empty()
	# A wallpaper past the colors wraps to the first.
	_world.boxes.set_wallpaper(2, colors.size() + 1)
	assert_that((screen.get_node("Box/Wallpaper") as ColorRect).color).is_equal(colors[0])


func test_its_places_are_made_once_a_box_shown_fills_them_again() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(1, 0, &"eevee")
	var screen := _world.open()
	var first := _world.box_place(screen, 0)
	_world.press("ui_up")
	_world.press("ui_right")
	assert_int(screen.box).is_equal(1)
	assert_object(_world.box_place(screen, 0)).is_same(first)
	assert_int(screen.get_node("Box/Places").get_child_count()).is_equal(30)
	assert_str(first.pokemon.species).is_equal("eevee")
	# The party or the box changed from elsewhere: shown at once.
	_world.party.add(_world.made(&"ralts"))
	assert_object(_world.party_place(screen, 1).pokemon).is_same(_world.party.at(1))
	_world.boxes.put(1, 3, _world.made(&"pichu"))
	assert_object(_world.box_place(screen, 3).pokemon).is_same(_world.boxes.at(1, 3))


func test_the_cursor_steps_through_the_box_into_the_party_s_nearer_column_and_back() -> void:
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	assert_str(_world.where(screen)).is_equal("box 0")
	var walked: Array[String] = []
	for key: String in [
		"ui_left", "ui_left", "ui_left", "ui_right", "ui_right", "ui_right", "ui_right"
	]:
		_world.press(key)
		walked.append(_world.where(screen))
	assert_array(walked).is_equal(
		["party 1", "party 0", "box 5", "party 0", "party 1", "box 0", "box 1"]
	)
	# Each row faces the party's row before its middle.
	var rows: Array[String] = []
	for row in 5:
		screen.zone = WgBoxesScreen.Zone.BOX
		screen.index = row * 6 + 5
		_world.press("ui_right")
		rows.append(_world.where(screen))
		screen.zone = WgBoxesScreen.Zone.BOX
		screen.index = row * 6
		_world.press("ui_left")
		rows.append(_world.where(screen))
	assert_array(rows).is_equal(
		[
			"party 0",
			"party 1",
			"party 0",
			"party 1",
			"party 2",
			"party 3",
			"party 4",
			"party 5",
			"party 4",
			"party 5"
		]
	)
	# Back from the party to the row it was left from.
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 17
	_world.press("ui_right")
	_world.press("ui_right")
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("box 12")
	screen.index = 12
	_world.press("ui_left")
	_world.press("ui_left")
	assert_str(_world.where(screen)).is_equal("party 2")
	_world.press("ui_left")
	assert_str(_world.where(screen)).is_equal("box 17")


func test_down_wraps_up_from_the_top_row_reaches_the_name_the_party_wraps() -> void:
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	var walked: Array[String] = []
	screen.index = 2
	for key: String in ["ui_down", "ui_down", "ui_down", "ui_down", "ui_down", "ui_up", "ui_up"]:
		_world.press(key)
		walked.append(_world.where(screen))
	assert_array(walked).is_equal(
		["box 8", "box 14", "box 20", "box 26", "box 2", "name", "box 26"]
	)
	_world.press("ui_down")
	assert_str(_world.where(screen)).is_equal("box 2")
	_world.press("ui_up")
	_world.press("ui_down")
	assert_str(_world.where(screen)).is_equal("box 2")
	# Up from the second row's first place: the first row.
	screen.index = 6
	_world.press("ui_up")
	assert_str(_world.where(screen)).is_equal("box 0")
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	walked.clear()
	for key: String in ["ui_up", "ui_up", "ui_down", "ui_down", "ui_down"]:
		_world.press(key)
		walked.append(_world.where(screen))
	assert_array(walked).is_equal(["party 5", "party 3", "party 5", "party 1", "party 3"])
	# No key repeats.
	assert_bool(screen._repeats("ui_down")).is_false()


func test_a_box_of_another_size_steps_the_same_way() -> void:
	_world.sandbox.write_json("config/boxes.json", {"size": 12})
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	assert_int(screen.get_node("Box/Places").get_child_count()).is_equal(12)
	var walked: Array[String] = []
	screen.index = 3
	for key: String in ["ui_down", "ui_down", "ui_up", "ui_up", "ui_down"]:
		_world.press(key)
		walked.append(_world.where(screen))
	assert_array(walked).is_equal(["box 9", "box 3", "name", "box 9", "box 3"])
	screen.index = 11
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("party 4")


func test_on_the_name_left_and_right_change_the_current_box_wrapping() -> void:
	_world.fill_party([&"pichu"])
	_world.sandbox.write_json("config/boxes.json", {"current_value": "box_shown"})
	var screen := _world.open()
	_world.press("ui_up")
	_world.press("ui_right")
	assert_array([screen.box, _world.boxes.current]).is_equal([1, 1])
	assert_str(_world.label(screen, "Box/Name")).is_equal("Box 2")
	assert_int(int(_world.story.value(&"box_shown"))).is_equal(1)
	_world.press("ui_left", 2)
	assert_array([screen.box, _world.boxes.current]).is_equal([14, 14])
	_world.press("ui_right")
	assert_int(screen.box).is_equal(0)
	assert_str(_world.where(screen)).is_equal("name")


func test_a_pokemon_s_choices_release_only_in_a_box_while_the_party_has_an_able_one() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"held": &"potion"}]])
	_world.stored(0, 0, &"ralts", {"held": &"potion"})
	_world.stored(0, 1, &"ralts")
	var screen := _world.open()
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("What to do with Ralts?")
	assert_array(_world.choices()).is_equal(["Move", "Give", "Take", "Release"])
	_world.press("ui_cancel")
	await _world.settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	screen.index = 1
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Move", "Give", "Release"])
	_world.press("ui_cancel")
	await _world.settle()
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Move", "Give", "Take"])
	_world.press("ui_cancel")
	await _world.settle()
	for pokemon: WgPokemon in _world.party.all():
		pokemon.hp = 0
	screen.zone = WgBoxesScreen.Zone.BOX
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Move", "Give"])


## The choices greyed (shown, never taken), in the order asked.
func _greyed() -> Array[String]:
	var found: Array[String] = []
	for button: Node in _world.dialogue.box.get_node("Choices").find_children(
		"*", "Button", true, false
	):
		if (button as Button).toggle_mode and (button as Button).disabled:
			found.append((button as Button).text)
	return found


func test_with_grey_impossible_the_impossible_choices_are_shown_greyed() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 0, &"ralts")
	var screen := _world.open()
	screen.grey_impossible = true
	screen.zone = WgBoxesScreen.Zone.PARTY
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Move", "Give", "Take", "Release"])
	assert_array(_greyed()).is_equal(["Take", "Release"])
	# Confirmed, a greyed choice is not taken: still asking.
	_world.press("ui_down", 2)
	_world.press("ui_accept")
	await _world.settle()
	assert_bool(_world.dialogue.is_open()).is_true()
	_world.press("ui_cancel")
	await _world.settle()
	screen.zone = WgBoxesScreen.Zone.BOX
	_world.press("ui_up")
	_world.press("ui_accept")
	_world.write()
	assert_array(_greyed()).is_equal(["Remove box"])
	_world.press("ui_cancel")
	await _world.settle()
	# Marked in a box while the party has no able one: Release greyed.
	_world.party.at(0).hp = 0
	_world.mark(screen, [0])
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	_world.press("ui_accept")
	_world.write()
	assert_array(_greyed()).is_equal(["Release"])


func test_confirm_on_an_empty_place_buzzes() -> void:
	_world.fill_party([&"pichu"])
	var sounds := _world.sounds()
	var screen := _world.open()
	screen.index = 4
	_world.press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer"])
	assert_array(_world.loud).is_empty()


func test_the_summary_browses_the_box_s_pokemon_or_the_party() -> void:
	_world.screens.register(&"summary", _world.sandbox.scene("summary.tscn", RecordingScreen))
	_world.fill_party([&"pichu", &"eevee"])
	var first := _world.stored(0, 3, &"ralts")
	var second := _world.stored(0, 9, &"eevee")
	var screen := _world.open()
	screen.index = 9
	await _world.choose("Summary")
	var summary := _world.screens.top() as RecordingScreen
	assert_object(summary.opened_with["pokemon"]).is_same(second)
	assert_array(summary.opened_with["list"]).is_equal([first, second])
	summary.close()
	await _world.settle()
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	await _world.choose("Summary")
	summary = _world.screens.top() as RecordingScreen
	assert_array(summary.opened_with["list"]).is_equal(_world.party.all())


func test_a_pokemon_moved_between_boxes_swaps_with_the_place_under_the_cursor() -> void:
	_world.fill_party([&"pichu"])
	var lifted := _world.stored(0, 0, &"ralts")
	var other := _world.stored(1, 2, &"eevee")
	var screen := _world.open()
	await _world.lift()
	assert_str(_world.prompt(screen)).is_equal("Choose where to move Ralts.")
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: place  Cancel: stop")
	assert_bool(_world.box_place(screen, 0).picked).is_true()
	var look := _world.box_place(screen, 0).get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_that(look.bg_color).is_equal(_world.box_place(screen, 0).picked_color)
	_world.press("ui_up")
	_world.press("ui_right")
	# Only on its own box is it marked; its look, the same, colored again.
	assert_bool(_world.box_place(screen, 0).picked).is_false()
	assert_object(_world.box_place(screen, 0).get_theme_stylebox(&"panel")).is_same(look)
	assert_that(look.bg_color).is_equal(_world.box_place(screen, 0).normal_color)
	_world.press("ui_down")
	_world.press("ui_right", 2)
	_world.press("ui_accept")
	await _world.settle()
	assert_array([_world.boxes.at(1, 2), _world.boxes.at(0, 0)]).is_equal([lifted, other])
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_str(_world.prompt(screen)).is_empty()
	assert_bool(_world.box_place(screen, 2).picked).is_false()


func test_a_move_laid_on_its_own_place_or_cancelled_changes_nothing() -> void:
	_world.fill_party([&"pichu", &"eevee"])
	var stored := _world.stored(0, 0, &"ralts")
	var screen := _world.open()
	await _world.lift()
	_world.press("ui_accept")
	await _world.settle()
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_object(_world.boxes.at(0, 0)).is_same(stored)
	await _world.lift()
	_world.press("ui_right")
	_world.press("ui_cancel")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_bool(screen.is_closed()).is_false()
	_world.press("ui_accept")
	await _world.settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array([_world.boxes.at(0, 0), _world.boxes.at(0, 1)]).is_equal([stored, null])
	# A party's Pokémon put back on its own place stays.
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	await _world.lift()
	_world.press("ui_accept")
	await _world.settle()
	assert_array(_world.species_of(_world.party.all())).is_equal([&"pichu", &"eevee"])


func test_a_party_pokemon_laid_in_a_box_leaves_the_party_healed() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"hp": 3}]])
	var screen := _world.open()
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	var eevee := _world.party.at(1)
	await _world.lift()
	assert_bool(_world.party_place(screen, 1).picked).is_true()
	_world.press("ui_left")
	_world.press("ui_left")
	_world.press("ui_accept")
	await _world.settle()
	assert_object(_world.boxes.at(0, 5)).is_same(eevee)
	assert_int(eevee.hp).is_equal(eevee.max_hp())
	assert_array(_world.species_of(_world.party.all())).is_equal([&"pichu"])
	assert_object(_world.party_place(screen, 1).pokemon).is_null()


func test_a_party_pokemon_swapped_with_a_box_s_takes_its_place_in_the_party() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"hp": 3}]])
	var stored := _world.stored(0, 5, &"ralts")
	var screen := _world.open()
	var eevee := _world.party.at(1)
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	await _world.lift()
	_world.press("ui_left", 2)
	_world.press("ui_accept")
	await _world.settle()
	assert_array(_world.party.all()).is_equal([_world.party.at(0), stored])
	assert_object(_world.boxes.at(0, 5)).is_same(eevee)
	assert_int(eevee.hp).is_equal(eevee.max_hp())


func test_a_box_pokemon_laid_in_the_party_comes_after_the_last_or_swaps_unhealed() -> void:
	_world.fill_party([[&"pichu", {"hp": 3}]])
	var first := _world.stored(0, 5, &"ralts", {"hp": 2})
	var second := _world.stored(0, 4, &"eevee")
	first.hp = 2
	var screen := _world.open()
	screen.index = 5
	await _world.lift()
	_world.press("ui_right", 2)
	_world.press("ui_down", 2)
	assert_str(_world.where(screen)).is_equal("party 5")
	_world.press("ui_accept")
	await _world.settle()
	assert_array(_world.species_of(_world.party.all())).is_equal([&"pichu", &"ralts"])
	assert_int(first.hp).is_equal(2)
	assert_object(_world.boxes.at(0, 5)).is_null()
	# Swapped with a party's: that one goes to the box, healed.
	var pichu := _world.party.at(0)
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 4
	await _world.lift()
	_world.press("ui_right", 2)
	_world.press("ui_accept")
	await _world.settle()
	assert_array(_world.party.all()).is_equal([second, first])
	assert_object(_world.boxes.at(0, 4)).is_same(pichu)
	assert_int(pichu.hp).is_equal(pichu.max_hp())


func test_two_party_places_swap_one_laid_on_an_empty_place_goes_last() -> void:
	_world.fill_party([&"pichu", &"eevee", &"ralts"])
	var screen := _world.open()
	screen.zone = WgBoxesScreen.Zone.PARTY
	await _world.lift()
	_world.press("ui_right")
	_world.press("ui_accept")
	await _world.settle()
	assert_array(_world.species_of(_world.party.all())).is_equal([&"eevee", &"pichu", &"ralts"])
	screen.index = 0
	await _world.lift()
	_world.press("ui_down", 2)
	_world.press("ui_accept")
	await _world.settle()
	assert_array(_world.species_of(_world.party.all())).is_equal([&"pichu", &"ralts", &"eevee"])


func test_the_party_s_only_able_pokemon_moves_within_the_party() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"hp": 0}]])
	var screen := _world.open()
	screen.zone = WgBoxesScreen.Zone.PARTY
	await _world.lift()
	_world.press("ui_right")
	_world.press("ui_accept")
	await _world.settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(_world.species_of(_world.party.all())).is_equal([&"eevee", &"pichu"])


func test_a_move_that_takes_the_last_able_pokemon_out_of_the_party_is_refused() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"hp": 0}]])
	var egg := _world.stored(0, 3, &"ralts", {"egg": 100})
	var able := _world.stored(0, 4, &"ralts")
	var screen := _world.open()
	screen.zone = WgBoxesScreen.Zone.PARTY
	var pichu := _world.party.at(0)
	await _world.lift()
	_world.press("ui_left", 2)
	assert_str(_world.where(screen)).is_equal("box 4")
	# Into an empty place, or for an egg: refused, the move going on.
	for slot: int in [5, 3]:
		screen.index = slot
		_world.press("ui_accept")
		await _world.settle()
		_world.write()
		assert_str(_world.box_text()).is_equal("You need to keep a healthy Pokémon!")
		await _world.answer()
		assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE)
		assert_object(_world.party.at(0)).is_same(pichu)
		assert_object(_world.boxes.at(0, 3)).is_same(egg)
	# For an able one: done.
	screen.index = 4
	_world.press("ui_accept")
	await _world.settle()
	assert_object(_world.party.at(0)).is_same(able)
	assert_object(_world.boxes.at(0, 4)).is_same(pichu)


func test_a_party_with_none_able_may_take_any_but_is_never_emptied() -> void:
	_world.fill_party([[&"eevee", {"hp": 0}]])
	var egg := _world.stored(0, 0, &"ralts", {"egg": 100})
	var screen := _world.open()
	await _world.lift()
	_world.press("ui_left", 2)
	_world.press("ui_accept")
	await _world.settle()
	assert_object(_world.party.at(0)).is_same(egg)
	# The egg alone, moved out: the party would be empty.
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	await _world.lift()
	_world.press("ui_left")
	_world.press("ui_accept")
	await _world.settle()
	_world.write()
	assert_str(_world.box_text()).is_equal("You need to keep a healthy Pokémon!")
	await _world.answer()
	assert_array(_world.party.all()).is_equal([egg])


func test_release_asks_then_says_goodbye_the_pokemon_and_its_item_gone() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 2, &"ralts", {"held": &"potion"})
	var screen := _world.open()
	screen.index = 2
	await _world.choose("Release")
	_world.write()
	assert_str(_world.box_text()).is_equal("Do you want to release Ralts?")
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.settle()
	assert_object(_world.boxes.at(0, 2)).is_not_null()
	await _world.choose("Release")
	_world.write()
	_world.press("ui_accept")
	await _world.settle()
	_world.write()
	assert_str(_world.box_text()).is_equal("Ralts was released.")
	assert_object(_world.boxes.at(0, 2)).is_not_null()
	await _world.answer()
	_world.write()
	assert_str(_world.box_text()).is_equal("Bye-bye, Ralts!")
	assert_object(_world.boxes.at(0, 2)).is_null()
	assert_object(_world.box_place(screen, 2).pokemon).is_null()
	assert_int(_world.bag.count(&"potion")).is_equal(0)


func test_a_fused_pokemon_of_the_species_kept_is_not_released_and_that_is_said() -> void:
	_world.fill_party([&"pichu"])
	var fused := _world.stored(0, 1, &"ralts")
	fused.fusion = _world.made(&"eevee")
	var other := _world.stored(0, 2, &"eevee")
	other.fusion = _world.made(&"pichu")
	_world.stored(0, 3, &"ralts")
	var screen := _world.open()
	assert_array(screen.unreleasable_fused).is_equal([&"kyurem"])
	screen.unreleasable_fused = [&"ralts"]
	screen.index = 1
	await _world.choose("Release")
	_world.write()
	assert_str(_world.box_text()).is_equal("You cannot release the fused Ralts.")
	await _world.answer()
	assert_object(_world.boxes.at(0, 1)).is_same(fused)
	# Fused but of another species, or of that species but not fused: asked.
	for slot: int in [2, 3]:
		screen.index = slot
		await _world.choose("Release")
		_world.write()
		assert_str(_world.box_text()).starts_with("Do you want to release")
		_world.press("ui_down")
		_world.press("ui_accept")
		await _world.settle()


func test_give_and_take_work_on_a_box_s_pokemon_an_egg_holds_nothing() -> void:
	_world.bag.add(&"oran_berry")
	_world.fill_party([&"pichu"])
	var stored := _world.stored(0, 1, &"ralts", {"held": &"potion"})
	_world.stored(0, 2, &"ralts", {"egg": 100})
	var screen := _world.open()
	screen.index = 1
	await _world.choose("Give")
	var bag := _world.screens.top() as WgBagScreen
	assert_array([bag.mode, bag.pockets]).is_equal([&"hold", [&"berries", &"medicine"]])
	_world.press("ui_accept")
	await _world.settle()
	_world.write()
	assert_str(_world.box_text()).is_equal("Took the Pokémon's Potion and gave it the Oran Berry.")
	assert_array([stored.held_item, _world.bag.count(&"potion")]).is_equal([&"oran_berry", 1])
	await _world.answer()
	await _world.choose("Take")
	_world.write()
	assert_str(_world.box_text()).is_equal("Received the Oran Berry from Ralts.")
	assert_array([stored.held_item, _world.bag.count(&"oran_berry")]).is_equal([&"", 1])
	assert_bool(_world.held(_world.box_place(screen, 1))).is_false()
	await _world.answer()
	await _world.choose("Give")
	_world.press("ui_accept")
	await _world.settle()
	_world.write()
	assert_str(_world.box_text()).is_equal("Ralts is now holding the Oran Berry.")
	assert_bool(_world.held(_world.box_place(screen, 1))).is_true()
	await _world.answer()
	screen.index = 2
	await _world.choose("Give")
	_world.write()
	assert_str(_world.box_text()).is_equal("An Egg cannot hold an item.")


func test_an_item_given_or_taken_that_cannot_be_changes_nothing() -> void:
	_world.bag.add(&"oran_berry")
	_world.fill_party([&"pichu"])
	var stored := _world.stored(0, 1, &"ralts", {"held": &"oran_berry"})
	var unknown := _world.stored(0, 2, &"ralts", {"held": &"mystery_item"})
	var sounds := _world.sounds()
	var screen := _world.open()
	screen.index = 1
	# The bag left without an item, then the item held chosen again.
	await _world.choose("Give")
	_world.press("ui_cancel")
	await _world.settle()
	await _world.choose("Give")
	_world.press("ui_accept")
	await _world.settle()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array([stored.held_item, _world.bag.count(&"oran_berry")]).is_equal([&"oran_berry", 1])
	# Taken back, said, no buzzer; an item the bag cannot take, the buzzer.
	await _world.choose("Take")
	_world.write()
	assert_str(_world.box_text()).is_equal("Received the Oran Berry from Ralts.")
	await _world.answer()
	assert_array(sounds.played).is_equal([&"pc_on"])
	screen.index = 2
	await _world.choose("Take")
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer"])
	assert_str(unknown.held_item).is_equal("mystery_item")
	# Without a bag screen, nothing is given.
	_world.screens.register(&"bag", "")
	screen.index = 1
	await _world.choose("Give")
	assert_str(stored.held_item).is_empty()
	assert_bool(_world.dialogue.is_open()).is_false()


func test_the_box_s_choices_remove_only_an_empty_box_while_another_is_left() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 0, &"ralts")
	var screen := _world.open()
	_world.press("ui_up")
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("What to do with Box 1?")
	assert_array(_world.choices()).is_equal(
		["Name", "Wallpaper", "Add box", "Sort this box", "Sort all boxes"]
	)
	_world.press("ui_cancel")
	await _world.settle()
	_world.press("ui_right")
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).contains(["Remove box"])
	_world.press("ui_cancel")
	await _world.settle()
	# The last box left, emptied: never removed.
	for _box in 14:
		_world.boxes.remove_box(1)
	_world.boxes.take(0, 0)
	_world.press("ui_left")
	assert_int(screen.box).is_equal(0)
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).not_contains(["Remove box"])


func test_remove_box_asks_then_removes_the_empty_box_shown() -> void:
	_world.fill_party([&"pichu"])
	_world.boxes.rename(2, "Last")
	var screen := _world.open()
	_world.press("ui_up")
	_world.press("ui_right")
	await _world.choose("Remove box")
	_world.write()
	assert_str(_world.box_text()).is_equal("Remove Box 2?")
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.settle()
	assert_int(_world.boxes.count()).is_equal(15)
	await _world.choose("Remove box")
	await _world.answer()
	assert_int(_world.boxes.count()).is_equal(14)
	# The box shown is the current one: the box that came after.
	assert_array([screen.box, _world.boxes.current]).is_equal([1, 1])
	assert_str(_world.label(screen, "Box/Name")).is_equal("Last")
	# The last box removed: the one before shows.
	_world.press("ui_left", 2)
	assert_int(screen.box).is_equal(13)
	await _world.choose("Remove box")
	await _world.answer()
	assert_array([screen.box, _world.boxes.current]).is_equal([12, 12])
	assert_str(_world.label(screen, "Box/Name")).is_equal("Box 13")


func test_naming_a_box_renames_it_its_name_left_as_shown_stays_a_key() -> void:
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	_world.press("ui_up")
	await _world.choose("Name")
	var naming := _world.screens.top() as WgNamingScreen
	assert_str(naming.result).is_equal("Box 1")
	assert_int(naming.max_length).is_equal(12)
	assert_str((naming.get_node("Window/Phrase") as Label).text).is_equal(
		"What would you like to name this Box?"
	)
	naming.close()
	await _world.settle()
	assert_array(_world.boxes.state()["boxes"]).is_empty()
	await _world.choose("Name")
	naming = _world.screens.top() as WgNamingScreen
	naming.result = "Mine"
	naming.close()
	await _world.settle()
	assert_str(_world.boxes.name(0)).is_equal("Mine")
	assert_str(_world.label(screen, "Box/Name")).is_equal("Mine")


func test_add_box_names_a_new_box_after_the_last_and_shows_it() -> void:
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	_world.press("ui_up")
	await _world.choose("Add box")
	var naming := _world.screens.top() as WgNamingScreen
	assert_str(naming.result).is_equal("Box 16")
	naming.close()
	await _world.settle()
	assert_int(_world.boxes.count()).is_equal(16)
	assert_array([screen.box, _world.boxes.current]).is_equal([15, 15])
	assert_str(str(_world.boxes.state()["boxes"][15]["name"])).is_empty()
	await _world.choose("Add box")
	naming = _world.screens.top() as WgNamingScreen
	naming.result = "Spare"
	naming.close()
	await _world.settle()
	assert_str(_world.label(screen, "Box/Name")).is_equal("Spare")
	assert_int(screen.box).is_equal(16)


func test_wallpaper_shows_each_with_left_and_right_keeps_one_or_puts_back_the_old() -> void:
	_world.fill_party([&"pichu"])
	_world.sandbox.write_json("config/boxes.json", {"wallpapers": 3})
	var screen := _world.open()
	_world.press("ui_up")
	await _world.choose("Wallpaper")
	assert_str(_world.prompt(screen)).is_equal("Choose the theme for Box 1.")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.WALLPAPER)
	_world.press("ui_right")
	assert_int(_world.boxes.wallpaper(0)).is_equal(2)
	assert_that((screen.get_node("Box/Wallpaper") as ColorRect).color).is_equal(
		screen.wallpaper_colors[1]
	)
	_world.press("ui_right", 2)
	assert_int(_world.boxes.wallpaper(0)).is_equal(1)
	_world.press("ui_left")
	assert_int(_world.boxes.wallpaper(0)).is_equal(3)
	_world.press("ui_cancel")
	assert_int(_world.boxes.wallpaper(0)).is_equal(1)
	assert_bool(screen.is_closed()).is_false()
	assert_str(_world.prompt(screen)).is_empty()
	await _world.choose("Wallpaper")
	_world.press("ui_left", 2)
	_world.press("ui_accept")
	assert_int(_world.boxes.wallpaper(0)).is_equal(2)
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	# Other keys are not the wallpaper's.
	await _world.choose("Wallpaper")
	var up := InputEventAction.new()
	up.action = "ui_up"
	up.pressed = true
	assert_bool(screen._on_input(up)).is_false()
	# Cancel puts back the one it had, not the first.
	_world.press("ui_right")
	_world.press("ui_cancel")
	assert_int(_world.boxes.wallpaper(0)).is_equal(2)


func test_sort_packs_this_box_or_all_boxes() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 7, &"ralts")
	_world.stored(0, 3, &"eevee")
	_world.stored(2, 0, &"pichu")
	var screen := _world.open()
	_world.press("ui_up")
	await _world.choose("Sort this box")
	assert_object(_world.boxes.at(0, 2)).is_null()
	assert_int(_world.boxes.filled(0)).is_equal(2)
	assert_object(_world.box_place(screen, 1).pokemon).is_not_null()
	await _world.choose("Sort all boxes")
	assert_int(_world.boxes.filled(0)).is_equal(3)
	assert_int(_world.boxes.filled(2)).is_equal(0)


func test_the_box_s_choices_while_a_pokemon_is_moved_put_it_back_first() -> void:
	_world.fill_party([&"pichu"])
	var stored := _world.stored(0, 4, &"ralts")
	var screen := _world.open()
	screen.index = 4
	await _world.lift()
	screen.index = 0
	_world.press("ui_up")
	await _world.choose("Sort this box")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_object(_world.boxes.at(0, 0)).is_same(stored)
	assert_bool(_world.box_place(screen, 0).picked).is_false()


func test_it_opens_and_closes_with_the_pc_s_sounds_cancel_silent() -> void:
	_world.fill_party([&"pichu"])
	var sounds := _world.sounds()
	var screen := _world.open()
	assert_array(sounds.played).is_equal([&"pc_on"])
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_array(sounds.played).is_equal([&"pc_on", &"pc_off"])
	assert_array(_world.loud).is_empty()


func test_opened_without_its_start_sound_it_plays_only_its_closing_one() -> void:
	_world.fill_party([&"pichu"])
	var sounds := _world.sounds()
	var screen := _world.screens.open(&"boxes", {"start_sound": false})
	assert_array(sounds.played).is_empty()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()
	assert_array(sounds.played).is_equal([&"pc_off"])


func test_opened_without_its_end_sound_it_closes_silently_then_with_it_again() -> void:
	_world.fill_party([&"pichu"])
	var sounds := _world.sounds()
	_world.screens.open(&"boxes", {"start_sound": false, "end_sound": false})
	_world.press("ui_cancel")
	assert_array(sounds.played).is_empty()
	_world.open()
	_world.press("ui_cancel")
	assert_array(sounds.played).is_equal([&"pc_on", &"pc_off"])


func test_its_sounds_are_read_as_the_game_starts() -> void:
	var sounds := _world.sounds()
	WgBoxesScreen._prepare(_world.services)
	assert_array(sounds.prepared).is_equal([&"pc_on", &"pc_off", &"buzzer"])
	_world.services.audio = null
	WgBoxesScreen._prepare(_world.services)


func test_a_box_place_s_icon_moves_unless_it_is_an_egg_or_empty() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 0, &"ralts")
	_world.stored(0, 1, &"ralts", {"egg": 100, "held": &"potion"})
	var screen := _world.open()
	# An egg holds nothing to show.
	assert_bool(_world.held(_world.box_place(screen, 1))).is_false()
	(
		assert_array(
			[0, 1, 2].map(
				func(slot: int) -> bool: return _world.box_place(screen, slot).is_moving()
			)
		)
		. is_equal([true, false, false])
	)
	var shown := _world.box_place(screen, 0).get_node("Icon") as TextureRect
	var cut := shown.texture as AtlasTexture
	assert_that(cut.region).is_equal(Rect2(0, 0, 16, 16))
	_world.box_place(screen, 0)._process(0.2)
	assert_that((shown.texture as AtlasTexture).region).is_equal(Rect2(16, 0, 16, 16))


func test_without_its_services_it_closes_at_once() -> void:
	_world.services.boxes = null
	var screen := _world.open()
	assert_bool(screen.is_closed()).is_true()


func test_an_event_s_pc_opens_the_boxes_the_list_waiting_until_they_close() -> void:
	_world.map({}, Vector2i(8, 8))
	_world.fill_party([&"pichu"])
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.pages = [
		Events.page(
			[WgEventBoxes.new(), Events.switch_on(9)] as Array[WgEventCommand],
			{"trigger": WgEventPage.Trigger.AUTORUN}
		)
	]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)
	var screen := _world.screens.top() as WgBoxesScreen
	assert_object(screen).is_not_null()
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_world.press("ui_cancel")
	await _world.settle()
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_true()
