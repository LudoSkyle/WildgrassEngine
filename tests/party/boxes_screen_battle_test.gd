extends GdUnitTestSuite

# The PC's box screen (feature 37), its battle view: a battle box in place
# of the party, its name, another shown by the keys, Pokémon moved, marked
# and released there; keys simulated, the message box written at once.

const World := preload("res://tests/support/boxes_screen_world.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.boxes.config().battle_boxes = 3
	_world.boxes.config().battle_size = 4


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Pokémon put in battle box `battle` at `slot`.
func _in_battle(battle: int, slot: int, species_id: StringName) -> WgPokemon:
	var made_one := _world.made(species_id)
	_world.boxes.battle_put(battle, slot, made_one)
	return made_one


## The screen in the battle view, from the Pokémon view.
func _battle_view(screen: WgBoxesScreen) -> void:
	_world.press(World.VIEW_KEY, 2)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.BATTLE)


func _right_shown(screen: WgBoxesScreen) -> Array:
	var shown := []
	for slot in screen.get_node("Party").get_child_count():
		var place := _world.party_place(screen, slot)
		shown.append(place.pokemon.species if place.visible and place.pokemon != null else &"")
	return shown


func test_the_battle_view_shows_a_battle_box_in_place_of_the_party_its_name_and_keys() -> void:
	_world.fill_party([&"pichu"])
	_in_battle(0, 1, &"eevee")
	var screen := _world.open()
	var name_label := screen.get_node("BattleName") as Label
	assert_bool(name_label.visible).is_false()
	# Six places: the party's, more than a battle box's four.
	assert_array(_right_shown(screen)).is_equal([&"pichu", &"", &"", &"", &"", &""])
	_battle_view(screen)
	assert_array(_right_shown(screen)).is_equal([&"", &"eevee", &"", &"", &"", &""])
	(
		assert_array(
			range(6).map(func(slot: int) -> bool: return _world.party_place(screen, slot).visible)
		)
		. is_equal([true, true, true, true, false, false])
	)
	assert_bool(name_label.visible).is_true()
	assert_str(name_label.text).is_equal("#1")
	assert_str(_world.label(screen, "View")).is_equal("Battle boxes")
	assert_str(_world.label(screen, "Keys")).is_equal(
		"Confirm: select  Battle box: previous, next  Cancel: quit"
	)
	# From the box's fourth row, right: the battle box's row facing it.
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 23
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("battle 2")
	var cursor := screen.get_node("Cursor") as Control
	assert_object(cursor.global_position).is_equal(
		_world.party_place(screen, 2).global_position - Vector2(1, 1)
	)
	# The next view: the Pokémon's again.
	_world.press(World.VIEW_KEY)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)
	assert_bool(name_label.visible).is_false()
	assert_str(_world.label(screen, "Keys")).is_equal("Confirm: select  Cancel: quit")
	assert_array(_right_shown(screen)).is_equal([&"pichu", &"", &"", &"", &"", &""])


func test_battle_boxes_larger_than_the_party_show_all_their_places() -> void:
	_world.boxes.config().battle_size = 8
	_world.fill_party([&"pichu"])
	_in_battle(0, 7, &"eevee")
	var screen := _world.open()
	assert_int(screen.get_node("Party").get_child_count()).is_equal(8)
	(
		assert_array(
			range(8).map(func(slot: int) -> bool: return _world.party_place(screen, slot).visible)
		)
		. is_equal([true, true, true, true, true, true, false, false])
	)
	_battle_view(screen)
	assert_bool(_world.party_place(screen, 7).visible).is_true()
	assert_object(_world.party_place(screen, 7).pokemon).is_same(_world.boxes.battle_at(0, 7))


func test_without_battle_boxes_the_views_are_the_pokemon_and_the_items() -> void:
	_world.boxes.config().battle_boxes = 0
	_world.fill_party([&"pichu"])
	var screen := _world.open()
	var seen := []
	for _time in 3:
		_world.press(World.VIEW_KEY)
		seen.append(screen.view)
	assert_array(seen).is_equal(
		[WgBoxesScreen.View.ITEM, WgBoxesScreen.View.POKEMON, WgBoxesScreen.View.ITEM]
	)


func test_previous_and_next_show_another_battle_box_wrapping_the_one_shown_kept() -> void:
	_world.fill_party([&"pichu"])
	_in_battle(1, 0, &"ralts")
	var sounds := _world.sounds()
	var screen := _world.open()
	# Outside the battle view: the buzzer.
	_world.press(World.NEXT_KEY)
	assert_int(screen.battle).is_equal(0)
	assert_array(sounds.played).is_equal([&"pc_on", &"buzzer"])
	_battle_view(screen)
	_world.press(World.NEXT_KEY)
	assert_array([screen.battle, _world.boxes.current_battle]).is_equal([1, 1])
	assert_str(_world.label(screen, "BattleName")).is_equal("#2")
	assert_array(_right_shown(screen).slice(0, 4)).is_equal([&"ralts", &"", &"", &""])
	_world.press(World.PREVIOUS_KEY, 2)
	assert_array([screen.battle, _world.boxes.current_battle]).is_equal([2, 2])
	_world.press(World.NEXT_KEY)
	assert_int(screen.battle).is_equal(0)
	_world.press(World.PREVIOUS_KEY)
	_world.press("ui_cancel")
	await _world.settle()
	# Opened again: on the battle box shown last, in the Pokémon view.
	screen = _world.open()
	assert_int(screen.battle).is_equal(2)
	assert_int(screen.view).is_equal(WgBoxesScreen.View.POKEMON)


func test_the_cursor_on_the_right_goes_to_the_battle_box_and_its_places_only() -> void:
	_world.boxes.config().battle_size = 3
	_world.fill_party([&"pichu", &"eevee"])
	var screen := _world.open()
	screen.zone = WgBoxesScreen.Zone.PARTY
	screen.index = 5
	_battle_view(screen)
	# On the right still, in the battle box's last place.
	assert_str(_world.where(screen)).is_equal("battle 2")
	_world.press("ui_down")
	assert_str(_world.where(screen)).is_equal("battle 1")
	_world.press("ui_up")
	assert_str(_world.where(screen)).is_equal("battle 2")
	# Its last place has none beside it: right goes back to the box.
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("box 0")
	# From the box's last row, right lands in the battle box's last place.
	screen.index = 29
	_world.press("ui_right")
	assert_str(_world.where(screen)).is_equal("battle 2")
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 24
	_world.press("ui_left")
	assert_str(_world.where(screen)).is_equal("battle 2")
	# Back to the Pokémon view: the party's place under it.
	_world.press(World.VIEW_KEY)
	assert_str(_world.where(screen)).is_equal("party 2")


func test_a_pokemon_moves_between_a_box_and_battle_boxes_healed_swapped_with_one_there() -> void:
	_world.fill_party([&"pichu"])
	var ralts := _world.stored(0, 0, &"ralts")
	ralts.hp = 1
	var eevee := _in_battle(1, 2, &"eevee")
	var screen := _world.open()
	_battle_view(screen)
	await _world.lift()
	screen.zone = WgBoxesScreen.Zone.BATTLE
	screen.index = 1
	_world.press("ui_accept")
	await _world.settle()
	assert_object(_world.boxes.battle_at(0, 1)).is_same(ralts)
	assert_object(_world.boxes.at(0, 0)).is_null()
	assert_int(ralts.hp).is_equal(ralts.max_hp())
	# From battle box 1 to the next, onto the one there: swapped, neither
	# healed, both in battle boxes already.
	eevee.hp = 1
	await _world.lift()
	_world.press(World.NEXT_KEY)
	screen.index = 2
	_world.press("ui_accept")
	await _world.settle()
	assert_array([_world.boxes.battle_at(0, 1), _world.boxes.battle_at(1, 2)]).is_equal(
		[eevee, ralts]
	)
	assert_int(eevee.hp).is_equal(1)
	# From the battle box onto a box's Pokémon: swapped, both healed.
	var pichu := _world.stored(0, 5, &"pichu")
	await _world.lift()
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 5
	_world.press("ui_accept")
	await _world.settle()
	assert_array([_world.boxes.battle_at(1, 2), _world.boxes.at(0, 5)]).is_equal([pichu, ralts])
	# Within the box: moved there, the battle boxes left as they are.
	screen.index = 5
	await _world.lift()
	screen.index = 6
	_world.press("ui_accept")
	await _world.settle()
	assert_array([_world.boxes.at(0, 5), _world.boxes.at(0, 6)]).is_equal([null, ralts])
	assert_object(_world.boxes.battle_at(0, 1)).is_same(eevee)
	assert_int(eevee.hp).is_equal(1)


func test_a_battle_box_s_pokemon_is_released_its_summary_browses_its_battle_box() -> void:
	_world.screens.register(&"summary", _world.sandbox.scene("summary.tscn", RecordingScreen))
	_world.fill_party([&"pichu"])
	var eevee := _in_battle(0, 0, &"eevee")
	var ralts := _in_battle(0, 3, &"ralts")
	_in_battle(1, 0, &"pichu")
	var screen := _world.open()
	_battle_view(screen)
	screen.zone = WgBoxesScreen.Zone.BATTLE
	screen.index = 3
	await _world.choose("Summary")
	var summary := _world.screens.top() as RecordingScreen
	assert_object(summary.opened_with["pokemon"]).is_same(ralts)
	assert_array(summary.opened_with["list"]).is_equal([eevee, ralts])
	summary.close()
	await _world.settle()
	await _world.choose("Release")
	for _said in 3:
		await _world.answer()
	assert_object(_world.boxes.battle_at(0, 3)).is_null()
	assert_object(_world.boxes.at(0, 3)).is_null()
	assert_object(_world.boxes.battle_at(0, 0)).is_same(eevee)


func test_marks_in_battle_boxes_stay_across_them_and_are_laid_or_released_together() -> void:
	_world.fill_party([&"pichu"])
	var eevee := _in_battle(0, 0, &"eevee")
	var ralts := _in_battle(1, 1, &"ralts")
	var screen := _world.open()
	_battle_view(screen)
	_world.choose_mode(screen, WgBoxesScreen.Mode.GROUPED)
	screen.zone = WgBoxesScreen.Zone.BATTLE
	screen.index = 1
	_world.press(World.NEXT_KEY)
	_world.press("ui_accept")
	_world.press(World.PREVIOUS_KEY)
	screen.index = 0
	_world.press("ui_accept")
	# Marked on the battle box shown only.
	(
		assert_array([_world.party_place(screen, 0).picked, _world.party_place(screen, 1).picked])
		. is_equal([true, false])
	)
	screen.zone = WgBoxesScreen.Zone.BOX
	screen.index = 4
	_world.press(World.MARKED_KEY)
	await _world.settle()
	assert_array([_world.boxes.at(0, 4), _world.boxes.at(0, 5)]).is_equal([eevee, ralts])
	# Two of the box marked, laid in the battle box from the cursor on.
	_world.mark(screen, [4, 5])
	screen.zone = WgBoxesScreen.Zone.BATTLE
	screen.index = 3
	_world.press(World.MARKED_KEY)
	await _world.settle()
	assert_array([_world.boxes.battle_at(0, 3), _world.boxes.battle_at(0, 0)]).is_equal(
		[eevee, ralts]
	)
	# Marked in battle boxes, one at a time: Release, asked once.
	screen.index = 0
	_world.press("ui_accept")
	screen.index = 3
	_world.press("ui_accept")
	_world.choose_mode(screen, WgBoxesScreen.Mode.ONE)
	await _world.choose("Release")
	await _world.answer()
	assert_array([_world.boxes.battle_at(0, 0), _world.boxes.battle_at(0, 3)]).is_equal(
		[null, null]
	)
