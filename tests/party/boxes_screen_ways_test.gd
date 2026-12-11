extends GdUnitTestSuite

# The PC's box screen (feature 37), its ways of choosing and its views: the
# quick and grouped ways, several Pokémon moved, the item view; keys
# simulated, the message box written at once.

const World := preload("res://tests/support/boxes_screen_world.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_keys_go_to_the_next_view_and_way_of_choosing_their_names_shown() -> void:
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	assert_str(_world.label(screen, "View")).is_equal("Pokémon")
	assert_str(_world.label(screen, "Mode")).is_equal("One at a time")
	var shown: Array[String] = []
	for _time in 3:
		_world.press(World.MODE_KEY)
		shown.append(_world.label(screen, "Mode"))
	assert_array(shown).is_equal(["Quick", "Grouped", "One at a time"])
	_world.press(World.VIEW_KEY)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.ITEM)
	assert_str(_world.label(screen, "View")).is_equal("Items")
	_world.press(World.VIEW_KEY)
	assert_str(_world.label(screen, "View")).is_equal("Pokémon")
	assert_array(_world.loud).is_equal(
		[World.MODE_KEY, World.MODE_KEY, World.MODE_KEY, World.VIEW_KEY, World.VIEW_KEY]
	)
	# Opened again: one at a time, the Pokémon.
	_world.press(World.MODE_KEY)
	_world.press(World.VIEW_KEY)
	_world.press("ui_cancel")
	screen = _world.open()
	assert_int(screen.mode).is_equal(WgBoxesScreen.Mode.ONE)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)
	assert_str(_world.label(screen, "Mode")).is_equal("One at a time")


func test_while_moving_the_view_and_mode_keys_buzz_marks_keep_the_view() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 0, &"ralts")
	_world.stored(0, 1, &"eevee")
	var sounds := _world.sounds()
	var screen := _world.open()
	await _world.lift()
	_world.press(World.VIEW_KEY)
	_world.press(World.MODE_KEY)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)
	assert_int(screen.mode).is_equal(WgBoxesScreen.Mode.ONE)
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer"])
	_world.press("ui_cancel")
	# Marked: the view stays, the way of choosing changes, the marks kept.
	_world.mark(screen, [1])
	_world.press(World.VIEW_KEY)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)
	_world.press(World.MODE_KEY)
	assert_int(screen.mode).is_equal(WgBoxesScreen.Mode.ONE)
	assert_bool(_world.box_place(screen, 1).picked).is_true()


func test_quick_confirm_lifts_a_pokemon_the_next_lays_it_an_empty_place_buzzes() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts")
	var eevee := _world.stored(0, 3, &"eevee")
	var sounds := _world.sounds()
	var screen := _world.open()
	_world.choose_mode(screen, WgBoxesScreen.Mode.QUICK)
	screen.index = 1
	_world.press("ui_accept")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer"])
	screen.index = 0
	_world.press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE)
	assert_str(_world.prompt(screen)).is_equal("Choose where to move Ralts.")
	assert_bool(_world.box_place(screen, 0).picked).is_true()
	screen.index = 3
	# While it is lifted, move_marked buzzes.
	_world.press(World.MARKED_KEY)
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer"])
	_world.press("ui_accept")
	await _world.settle()
	assert_array([_world.boxes.at(0, 0), _world.boxes.at(0, 3)]).is_equal([eevee, ralts])
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: select  Cancel: quit")
	# Marked in the grouped way, then quick: confirm lays them down.
	_world.mark(screen, [0, 3])
	_world.choose_mode(screen, WgBoxesScreen.Mode.QUICK)
	screen.index = 10
	_world.press("ui_accept")
	await _world.settle()
	assert_array([_world.boxes.at(0, 10), _world.boxes.at(0, 11)]).is_equal([eevee, ralts])


func test_grouped_confirm_marks_or_unmarks_move_marked_lays_them_from_the_cursor() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts")
	var eevee := _world.stored(0, 1, &"eevee")
	var pichu := _world.stored(0, 2, &"pichu")
	var sounds := _world.sounds()
	var screen := _world.open()
	# With nothing marked, or one at a time, move_marked buzzes.
	_world.press(World.MARKED_KEY)
	_world.mark(screen, [])
	_world.press(World.MARKED_KEY)
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer"])
	_world.mark(screen, [0, 1, 2, 5])
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer", &"buzzer"])
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: mark  Cancel: clear")
	_world.mark(screen, [2])
	(
		assert_array(
			[0, 1, 2].map(func(slot: int) -> bool: return _world.box_place(screen, slot).picked)
		)
		. is_equal([true, true, false])
	)
	screen.index = 10
	_world.press(World.MARKED_KEY)
	await _world.settle()
	(
		assert_array(
			[0, 1, 2, 10, 11].map(func(slot: int) -> Object: return _world.boxes.at(0, slot))
		)
		. is_equal([null, null, pichu, ralts, eevee])
	)
	assert_bool(_world.box_place(screen, 10).picked).is_false()
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: select  Cancel: quit")


func test_several_laid_on_their_own_places_go_to_those_freed_not_shuffled() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts")
	var eevee := _world.stored(0, 1, &"eevee")
	var pichu := _world.stored(0, 2, &"pichu")
	var screen := _world.open()
	_world.mark(screen, [0, 1])
	screen.index = 1
	_world.press(World.MARKED_KEY)
	await _world.settle()
	(
		assert_array([0, 1, 2, 3].map(func(slot: int) -> Object: return _world.boxes.at(0, slot)))
		. is_equal([null, ralts, pichu, eevee])
	)
	# From the last place on, wrapping to the first.
	_world.mark(screen, [1, 3])
	screen.index = 29
	_world.press(World.MARKED_KEY)
	await _world.settle()
	(
		assert_array([29, 0, 1, 3].map(func(slot: int) -> Object: return _world.boxes.at(0, slot)))
		. is_equal([ralts, eevee, null, null])
	)


func test_several_with_too_few_free_places_buzz_nothing_moved_the_marks_kept() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts")
	var eevee := _world.stored(0, 1, &"eevee")
	for slot in 29:
		_world.stored(1, slot, &"pichu")
	var sounds := _world.sounds()
	var screen := _world.open()
	_world.mark(screen, [0, 1])
	_world.press("ui_up")
	_world.press("ui_right")
	_world.press("ui_down")
	_world.press(World.MARKED_KEY)
	await _world.settle()
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer"])
	assert_array([_world.boxes.at(0, 0), _world.boxes.at(0, 1)]).is_equal([ralts, eevee])
	assert_object(_world.boxes.at(1, 29)).is_null()
	# Laid among the party past its size: the same.
	for species: StringName in [&"eevee", &"eevee", &"eevee", &"eevee"]:
		_world.fill_party([species])
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	_world.press(World.MARKED_KEY)
	await _world.settle()
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer"])
	assert_int(_world.party.size()).is_equal(5)
	_world.press("ui_up")
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_left")
	assert_bool(_world.box_place(screen, 0).picked).is_true()


func test_several_laid_in_the_party_come_after_the_last_box_s_first() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"hp": 0}]])
	var pichu := _world.party.at(0)
	var fainted := _world.party.at(1)
	var ralts := _world.stored(0, 4, &"ralts")
	ralts.hp = 1
	var eevee := _world.stored(2, 0, &"eevee")
	var screen := _world.open()
	_world.mark(screen, [4])
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	_world.press("ui_accept")
	screen.box = 2
	_world.mark(screen, [0])
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	_world.press(World.MARKED_KEY)
	await _world.settle()
	assert_array(_world.party.all()).is_equal([fainted, ralts, eevee, pichu])
	assert_int(ralts.hp).is_equal(1)
	assert_object(_world.boxes.at(0, 4)).is_null()
	assert_object(_world.boxes.at(2, 0)).is_null()


func test_several_that_take_the_last_able_pokemon_out_of_the_party_are_refused() -> void:
	_world.fill_party([&"pichu", [&"eevee", {"hp": 0}]])
	var pichu := _world.party.at(0)
	var ralts := _world.stored(0, 0, &"ralts")
	var screen := _world.open()
	_world.mark(screen, [0])
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	_world.press("ui_accept")
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 5
	_world.press(World.MARKED_KEY)
	await _world.settle()
	_world.write()
	assert_str(_world.box_text()).is_equal("You need to keep a healthy Pokémon!")
	await _world.answer()
	assert_object(_world.party.at(0)).is_same(pichu)
	assert_object(_world.boxes.at(0, 0)).is_same(ralts)
	assert_bool(_world.box_place(screen, 0).picked).is_true()
	# The fainted one marked in its place, laid in the party with the box's
	# able one: done.
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	_world.press("ui_accept")
	screen.index = 1
	_world.press("ui_accept")
	_world.press(World.MARKED_KEY)
	await _world.settle()
	assert_array(_world.species_of(_world.party.all())).is_equal([&"pichu", &"ralts", &"eevee"])


func test_cancel_clears_the_marks_or_stops_a_move_then_leaves_in_every_way() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts")
	var screen := _world.open()
	_world.mark(screen, [0])
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()
	assert_bool(_world.box_place(screen, 0).picked).is_false()
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: select  Cancel: quit")
	_world.press(World.MODE_KEY, 2)
	_world.press("ui_accept")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE)
	_world.press("ui_right")
	_world.press("ui_cancel")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_object(_world.boxes.at(0, 0)).is_same(ralts)
	assert_bool(screen.is_closed()).is_false()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_true()


func test_one_at_a_time_with_pokemon_marked_asks_what_to_do_with_them() -> void:
	_world.fill_party([&"pichu", &"eevee"])
	var ralts := _world.stored(0, 0, &"ralts")
	var eevee := _world.stored(0, 1, &"eevee")
	var from_party := _world.party.at(1)
	var sounds := _world.sounds()
	var screen := _world.open()
	_world.mark(screen, [0, 1])
	# On the box's name, then one at a time, move_marked buzzes.
	_world.press("ui_up")
	_world.press(World.MARKED_KEY)
	_world.press("ui_down")
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	_world.press(World.MARKED_KEY)
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer"])
	assert_object(_world.boxes.at(0, 0)).is_same(ralts)
	screen.index = 7
	_world.press("ui_accept")
	_world.write()
	assert_str(_world.box_text()).is_equal("What to do with 2 Pokémon?")
	assert_array(_world.choices()).is_equal(["Move", "Release"])
	_world.press("ui_cancel")
	await _world.settle()
	assert_bool(_world.box_place(screen, 0).picked).is_true()
	# A party's Pokémon marked too: no Release.
	_world.choose_mode(screen, WgBoxesScreen.Mode.GROUPED)
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 1
	_world.press("ui_accept")
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Move"])
	_world.press("ui_cancel")
	await _world.settle()
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 7
	await _world.choose("Move")
	assert_str(_world.prompt(screen)).is_equal("Choose where to move 3 Pokémon.")
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: place  Cancel: stop")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE)
	_world.press("ui_accept")
	await _world.settle()
	(
		assert_array([7, 8, 9].map(func(slot: int) -> Object: return _world.boxes.at(0, slot)))
		. is_equal([ralts, eevee, from_party])
	)
	assert_array(_world.species_of(_world.party.all())).is_equal([&"pichu"])
	# With no able Pokémon in the party, no Release.
	_world.party.at(0).hp = 0
	_world.mark(screen, [7, 8])
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	_world.press("ui_accept")
	_world.write()
	assert_array(_world.choices()).is_equal(["Move"])


func test_the_marked_released_together_asked_first_their_summary_browses_them() -> void:
	_world.screens.register(&"summary", _world.sandbox.scene("summary.tscn", RecordingScreen))
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 3, &"ralts")
	var eevee := _world.stored(0, 1, &"eevee")
	var screen := _world.open()
	_world.mark(screen, [3, 1])
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	await _world.choose("Summary")
	var summary := _world.screens.top() as RecordingScreen
	assert_object(summary.opened_with["pokemon"]).is_same(eevee)
	assert_array(summary.opened_with["list"]).is_equal([eevee, ralts])
	summary.close()
	await _world.settle()
	await _world.choose("Release")
	_world.write()
	assert_str(_world.box_text()).is_equal("Do you want to release 2 Pokémon?")
	_world.press("ui_down")
	_world.press("ui_accept")
	await _world.settle()
	assert_object(_world.boxes.at(0, 3)).is_same(ralts)
	await _world.choose("Release")
	await _world.answer()
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_array([_world.boxes.at(0, 1), _world.boxes.at(0, 3)]).is_equal([null, null])
	assert_bool(_world.box_place(screen, 1).picked).is_false()


func test_the_box_s_choices_clear_the_marks() -> void:
	_world.fill_party([&"pichu"])
	_world.stored(0, 4, &"ralts")
	var screen := _world.open()
	_world.mark(screen, [4])
	screen.index = 0
	_world.press("ui_up")
	_world.press("ui_accept")
	_world.write()
	_world.press("ui_cancel")
	await _world.settle()
	assert_bool(_world.box_place(screen, 4).picked).is_false()
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: select  Cancel: quit")


func test_the_item_view_dims_the_icons_confirm_lifts_an_item_the_next_gives_it() -> void:
	_world.fill_party([[&"pichu", {"held": &"oran_berry"}]])
	var ralts := _world.stored(0, 0, &"ralts", {"held": &"potion"})
	var eevee := _world.stored(0, 1, &"eevee")
	var screen := _world.open()
	_world.press(World.VIEW_KEY)
	var icon := _world.box_place(screen, 0).get_node("Icon") as CanvasItem
	assert_float(icon.modulate.a).is_equal_approx(_world.box_place(screen, 0).dimmed_alpha, 0.001)
	assert_bool(_world.party_place(screen, 0).dimmed).is_true()
	_world.press("ui_accept")
	assert_bool(_world.dialogue.is_open()).is_false()
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE_ITEM)
	assert_str(_world.prompt(screen)).is_equal("Move to where?")
	assert_bool(_world.box_place(screen, 0).picked).is_true()
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: place  Cancel: stop")
	screen.index = 1
	_world.press("ui_accept")
	assert_array([ralts.held_item, eevee.held_item]).is_equal([&"", &"potion"])
	assert_bool(_world.held(_world.box_place(screen, 1))).is_true()
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	# Onto a Pokémon holding one: swapped.
	_world.press("ui_accept")
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	_world.press("ui_accept")
	assert_array([eevee.held_item, _world.party.at(0).held_item]).is_equal(
		[&"oran_berry", &"potion"]
	)
	_world.press(World.VIEW_KEY)
	assert_float(icon.modulate.a).is_equal(1.0)


func test_in_the_item_view_no_item_an_egg_or_an_empty_place_buzz_its_own_place_puts_back() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts", {"held": &"potion"})
	var egg := _world.stored(0, 2, &"ralts", {"egg": 100})
	egg.held_item = &"oran_berry"
	var sounds := _world.sounds()
	var screen := _world.open()
	_world.choose_mode(screen, WgBoxesScreen.Mode.GROUPED)
	_world.press(World.VIEW_KEY)
	for slot: int in [1, 2, 3]:
		screen.index = slot
		_world.press("ui_accept")
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 0
	_world.press("ui_accept")
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer", &"buzzer", &"buzzer", &"buzzer"])
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 0
	_world.press("ui_accept")
	for slot: int in [3, 2]:
		screen.index = slot
		_world.press("ui_accept")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.MOVE_ITEM)
	_world.press(World.MARKED_KEY)
	assert_int(sounds.played.size()).is_equal(8)
	_world.press("ui_cancel")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_bool(screen.is_closed()).is_false()
	screen.index = 0
	_world.press("ui_accept")
	_world.press("ui_accept")
	assert_int(screen.step).is_equal(WgBoxesScreen.Step.NORMAL)
	assert_array([ralts.held_item, egg.held_item]).is_equal([&"potion", &"oran_berry"])
	assert_int(sounds.played.size()).is_equal(8)
