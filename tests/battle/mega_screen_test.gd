extends GdUnitTestSuite

# Mega Evolution on the battle screen (feature 33, step 11): the button on
# the moves, shown when the chosen Pokémon may, its key asking and taking
# back, the buzzer when it may not, asked again each time the moves open;
# the Mega Evolution's sound, picture and cry.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
var _pictures: Array[ImageTexture] = []


func before_test() -> void:
	_world = World.new(self)
	_pictures.clear()
	var species := WgSpecies.new()
	species.id = &"megamon"
	species.name = "Megamon"
	for form_id: int in [0, 30]:
		var form := WgSpeciesForm.new()
		form.form = form_id
		form.types.assign([&"normal"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100
		if form_id == 0:
			form.evolutions.append(
				{"species": &"", "form": 30, "conditions": [{"type": "mega", "value": "megastone"}]}
			)
		form.female_rate = -1.0
		var picture := ImageTexture.create_from_image(
			Image.create(8 + form_id, 8, false, Image.FORMAT_RGBA8)
		)
		form.pictures[&"front"] = picture
		form.pictures[&"back"] = picture
		_pictures.append(picture)
		species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"mega_bracelet", &"megastone"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		item.data = {"allows_mega": id == &"mega_bracelet"}
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The battle screen on the moves, its Pokémon a Megamon holding `item`,
## the bag holding the Mega Bracelet if `bracelet`.
func _on_the_moves(bracelet := true, item := &"megastone") -> WgBattleScreen:
	if bracelet:
		_world.bag.add(&"mega_bracelet")
	_world.add_party([_world.make(&"megamon", [&"tackle"], 30, {"held_item": item})])
	var battle := _world.wild(_world.make(&"plainmon", [&"splash"], 5))
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"moves")
	_world.fake_audio.played.clear()
	return screen


func _button(screen: WgBattleScreen) -> Label:
	return screen.get_node(screen.mega_button) as Label


func test_the_button_shows_dimmed_when_it_may_its_key_lights_it_and_back() -> void:
	var screen := _on_the_moves()
	var button := _button(screen)
	assert_bool(button.visible).is_true()
	assert_str(button.text).is_equal(screen._label("wg.battle.mega.button"))
	assert_float(button.modulate.a).is_equal(0.5)
	_world.press("ui_focus_prev")
	assert_bool(screen.mega_asked).is_true()
	assert_float(button.modulate.a).is_equal(1.0)
	assert_array(_world.fake_audio.played).is_equal(["play confirm"])
	_world.press("ui_focus_prev")
	assert_bool(screen.mega_asked).is_false()
	assert_float(button.modulate.a).is_equal(0.5)
	assert_str(screen.phase).is_equal(&"moves")


func test_asked_the_move_chosen_carries_it_and_it_mega_evolves() -> void:
	var screen := _on_the_moves()
	_world.press("ui_focus_prev")
	_world.press("ui_accept")
	var own: WgBattler = screen.battle.sides[0][0]
	assert_bool(own.mega).is_true()
	assert_int(own.form).is_equal(30)


func test_not_asked_it_does_not_and_the_moves_open_again_unasked() -> void:
	var screen := _on_the_moves()
	_world.press("ui_focus_prev")
	_world.press("ui_cancel")
	assert_str(screen.phase).is_equal(&"menu")
	_world.press("ui_accept")
	assert_str(screen.phase).is_equal(&"moves")
	assert_bool(screen.mega_asked).is_false()
	assert_float(_button(screen).modulate.a).is_equal(0.5)
	_world.press("ui_accept")
	assert_bool(screen.battle.sides[0][0].mega).is_false()


func test_without_the_bracelet_the_button_is_hidden_its_key_buzzes() -> void:
	var screen := _on_the_moves(false)
	assert_bool(_button(screen).visible).is_false()
	_world.press("ui_focus_prev")
	assert_bool(screen.mega_asked).is_false()
	assert_array(_world.fake_audio.played).is_equal(["play buzzer"])
	assert_str(screen.phase).is_equal(&"moves")


func test_its_key_none_or_unknown_does_nothing() -> void:
	var screen := _on_the_moves()
	screen.battle.config.mega_action = ""
	_world.press("ui_focus_prev")
	assert_bool(screen.mega_asked).is_false()
	screen.battle.config.mega_action = "wg_no_such_action"
	assert_error(func() -> void: _world.press("ui_focus_prev")).is_success()
	assert_bool(screen.mega_asked).is_false()


func test_a_mega_evolution_sounds_shows_its_new_picture_then_cries() -> void:
	var screen := _on_the_moves()
	var own: WgBattler = screen.battle.sides[0][0]
	assert_object(screen._picture(0).texture).is_same(_pictures[0])
	own.change_form(30)
	var event := WgBattleEvent.of(&"form", own)
	event.what = &"mega"
	_world.fake_audio.played.clear()
	await screen._play([event])
	assert_object(screen._picture(0).texture).is_same(_pictures[1])
	assert_array(_world.fake_audio.played).is_equal(["play mega_evolve", "cry megamon"])
	# A role of the engine's, an effect, silent until a game names it.
	assert_str(WgAudioConfig.ROLES.get("mega_evolve", "")).is_equal("effect")
	# Its Mega form's cry.
	assert_array(_world.fake_audio.cry_forms.slice(-1)).is_equal([30])
