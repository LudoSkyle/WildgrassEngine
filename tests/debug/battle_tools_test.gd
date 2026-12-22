extends GdUnitTestSuite

# The debug tools for battles: one ended at once by a key, one fought
# against foes chosen.

const World := preload("res://tests/support/battle_screen_world.gd")
const _BattleTools := preload("res://addons/wildgrass/debug/battle_tools.gd")
const _Debug := preload("res://addons/wildgrass/debug/debug.gd")

var _world: World
var _fights: _BattleTools


func before_test() -> void:
	_world = World.new(self)
	_fights = _world.debug_tools.fights


func after_test() -> void:
	_world.hooks.remove(&"blacked_out", &"test")
	_world.root.free()
	_world.cleanup()


func _party(count := 1) -> void:
	for _each in count:
		_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])


func _wild(level := 50) -> WgBattle:
	var foe := _world.make(&"flamon", [&"tackle"], level)
	foe.form_data().catch_rate = 45
	return _world.wild(foe)


func _shown(lines: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for line in lines:
		found.append(_world.debug.label_of(line, _world.texts))
	return found


func test_a_key_wins_with_no_experience() -> void:
	_party()
	var before: int = _world.party.all()[0].experience
	_world.inputs.assign(["key:F4"])
	assert_str(await _world.play(_wild())).is_equal("won")
	assert_int(_world.party.all()[0].experience).is_equal(before)


func test_a_key_wins_a_trainer_s_battle_with_its_words_and_its_money() -> void:
	_party()
	var joey := WgTrainer.new()
	joey.id = &"joey"
	joey.name = "Joey"
	joey.money = 10
	joey.won_text = "My team!"
	joey.party = [{"species": "flamon", "level": 50}, {"species": "flamon", "level": 50}]
	_world.inputs.assign(["key:F4"])
	var result: StringName = await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(joey)
	)
	assert_str(result).is_equal("won")
	assert_array(_world.heard).contains(["My team!"])
	assert_int(_world.bag.money).is_equal(500)


func test_a_key_loses_and_blacks_the_player_out() -> void:
	var blacked := []
	_world.hooks.add(
		&"blacked_out", &"test", func(battle: WgBattle) -> void: blacked.append(battle.result)
	)
	_party()
	_world.inputs.assign(["ui_accept", "key:F5"])
	assert_str(await _world.play(_wild())).is_equal("lost")
	assert_array(blacked).is_equal([&"lost"])


func test_a_key_flees_from_the_target_where_running_away_is_refused() -> void:
	_party(2)
	var fought := _world.battle(
		_world.party.all(),
		[_world.make(&"flamon", [&"tackle"], 90), _world.make(&"flamon", [&"tackle"], 90)]
	)
	fought.setup.double = true
	fought.setup.can_flee = false
	_world.inputs.assign(["ui_accept", "ui_accept", "key:F6"])
	assert_str(await _world.play(fought)).is_equal("fled")
	assert_array(_world.heard.slice(-1)).is_equal(["You got away safely!"])


func test_a_key_catches_a_foe_of_full_hp_the_bag_untouched() -> void:
	_party()
	_world.inputs.assign(["key:F7"])
	assert_str(await _world.play(_wild(90))).is_equal("caught")
	assert_int(_world.party.size()).is_equal(2)
	assert_str(_world.party.all()[1].ball).is_equal("poke_ball")
	assert_array(_world.bag.held()).is_empty()


func test_of_two_foes_standing_the_first_is_caught_a_locked_zone_too() -> void:
	_party(2)
	var first := _world.make(&"flamon", [&"tackle"], 50)
	first.form_data().catch_rate = 45
	var fought := _world.battle(
		_world.party.all(), [first, _world.make(&"plainmon", [&"tackle"], 50)]
	)
	fought.setup.double = true
	fought.setup.catch_locked = true
	_world.inputs.assign(["key:F7"])
	assert_str(await _world.play(fought)).is_equal("caught")
	assert_int(_world.party.size()).is_equal(3)
	assert_that(_world.party.all()[2].species).is_equal(&"flamon")


func test_where_no_ball_catches_the_buzzer_then_the_battle_goes_on() -> void:
	_party()
	var barred := _wild()
	barred.setup.no_catch = true
	var trained := _wild()
	trained.setup.kind = &"trainer"
	for fought: WgBattle in [barred, trained]:
		_world.fake_audio.played.clear()
		_world.inputs.assign(["key:F7", "key:F4"])
		assert_str(await _world.play(fought)).is_equal("won")
		assert_array(_world.fake_audio.played).contains(["play buzzer"])


func test_a_species_no_ball_catches_the_buzzer_too() -> void:
	_party()
	var foe := _world.make(&"flamon", [&"tackle"], 50)
	foe.form_data().catch_rate = 0
	_world.inputs.assign(["key:F7", "key:F4"])
	assert_str(await _world.play(_world.wild(foe))).is_equal("won")
	assert_array(_world.fake_audio.played).contains(["play buzzer"])


func test_with_no_room_for_it_the_buzzer_too() -> void:
	_party(6)
	_world.services.boxes.config().count = 1
	_world.services.boxes.config().size = 1
	_world.services.boxes.config().grows = false
	_world.services.boxes.reset()
	_world.party.receive(_world.make(&"plainmon"))
	_world.inputs.assign(["key:F7", "key:F4"])
	assert_str(await _world.play(_wild())).is_equal("won")
	assert_array(_world.fake_audio.played).contains(["play buzzer"])


func test_a_key_pressed_while_the_turn_plays_waits_for_the_next_choice() -> void:
	_party()
	_world.opened = func(_screen: WgBattleScreen) -> void:
		_world.press("key:F6")
		_world.press("key:F5")
	_world.inputs.assign(["tick", "tick"])
	assert_str(await _world.play(_wild())).is_equal("fled")
	assert_array(_world.heard).has_size(3)


func test_a_key_released_or_held_ends_nothing() -> void:
	_party()
	_world.opened = func(_screen: WgBattleScreen) -> void:
		for held: bool in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = KEY_F4
			event.pressed = held
			event.echo = held
			_world.screens.handle_input(event)
	_world.inputs.assign(["tick", "tick", "key:F6"])
	assert_str(await _world.play(_wild())).is_equal("fled")


func test_with_the_tools_off_or_another_key_the_battle_goes_on() -> void:
	_party()
	_world.inputs.assign(["key:F8", "ui_cancel", "key:F4"])
	assert_str(await _world.play(_wild())).is_equal("won")
	_world.debug.config().enabled = "false"
	_world.inputs.assign(["key:F4", "ui_down", "ui_right", "ui_accept"])
	assert_str(await _world.play(_wild(5))).is_equal("fled")


func test_the_keys_are_the_config_s() -> void:
	_world.debug.config().win_key = "P"
	_party()
	_world.inputs.assign(["key:F4", "key:P"])
	assert_str(await _world.play(_wild())).is_equal("won")
	assert_array(_world.inputs).is_empty()


func test_the_foes_chosen_are_listed_with_their_level() -> void:
	_world.species.find(&"flamon").number = -1
	var named := _world.texts.label(_world.species.find(&"flamon").name)
	assert_array(_shown(_world.debug.lines(&"test_battle"))).contains(["Choose the foes"])
	assert_array(_shown(_fights.foe_lines())).is_equal(
		["Foe 1: " + named, "Level of foe 1: 50", "Foe 2: none", "Start the battle"]
	)
	assert_str(_fights.species_lines(0)[0]["label"]).is_not_equal("wg.debug.edit.none")
	var second := _fights.species_lines(1)
	assert_str(second[0]["label"]).is_equal("wg.debug.edit.none")
	var chosen: Variant = (second[2]["action"] as Callable).call()
	assert_that(chosen).is_equal(_Debug.BACK)
	assert_that(_fights.foes[1]["species"]).is_equal(_world.species.all()[1].id)
	_world.pokemon.level_limit = 30
	assert_array(_shown(_fights.foe_lines()).slice(3, 4)).is_equal(["Level of foe 2: 30"])
	(second[0]["action"] as Callable).call()
	assert_array(_fights.foe_lines()).has_size(4)


func test_a_foe_s_level_is_asked_up_to_the_limit() -> void:
	_world.pokemon.level_limit = 60
	for keys: Array in [["ui_right", "ui_right", "ui_accept"], ["ui_down", "ui_cancel"]]:
		(_fights.foe_lines()[1]["action"] as Callable).call()
		var box := _world.dialogue.box
		box.set_process(false)
		box.advance(10.0)
		for key: String in keys:
			_world.press(key)
		await get_tree().process_frame
	assert_int(_fights.foes[0]["level"]).is_equal(10)
	assert_int(_fights.foes[1]["level"]).is_equal(0)


func test_the_battle_chosen_starts_once_the_tools_close_a_double_with_two_foes() -> void:
	_party(2)
	var fought: Array[WgBattle] = []
	_world.opened = func(screen: WgBattleScreen) -> void: fought.append(screen.battle)
	_fights.set_foe(0, &"flamon")
	_fights.foes[0]["level"] = 12
	for second: StringName in [&"", &"plainmon"]:
		_fights.set_foe(1, second)
		assert_bool(_fights.start()).is_false()
		_world.inputs.assign(["key:F5"])
		await _world.run(
			func() -> StringName:
				await _world.debug._run_pending()
				return &""
		)
	assert_bool(fought[0].setup.double).is_false()
	assert_bool(fought[0].setup.can_lose).is_true()
	assert_that(fought[0].sides[1][0].pokemon.species).is_equal(&"flamon")
	assert_int(fought[0].sides[1][0].level).is_equal(12)
	assert_bool(fought[1].setup.double).is_true()
	assert_that(fought[1].sides[1][1].pokemon.species).is_equal(&"plainmon")
	assert_int(fought[1].sides[1][1].level).is_equal(50)


func test_with_none_able_to_fight_it_is_said() -> void:
	for case in 3:
		if case == 1:
			_party()
			_world.party.all()[0].hp = 0
		elif case == 2:
			_world.party.all()[0].hp = 1
			_world.party.all()[0].steps_left = 100
		_fights.start()
		_world.debug._run_pending()
		var box := _world.dialogue.box
		box.set_process(false)
		box.advance(10.0)
		assert_str(box.shown_text()).is_equal("No Pokémon of the party can fight.")
		_world.press("ui_accept")
		await get_tree().process_frame
	assert_object(_world.battle_screen()).is_null()
