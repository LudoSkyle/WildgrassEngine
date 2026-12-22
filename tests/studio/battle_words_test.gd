extends GdUnitTestSuite

# Studio's battle words in events' scripts (feature 33, step 10): the
# battle a word prepares, played once the script ends, as the script left
# `game_temp`; a trainer walking up; the battles' background.

const World := preload("res://tests/support/battle_screen_world.gd")
const EventRun := preload("res://addons/wildgrass/events/event_run.gd")
const Events := preload("res://tests/events/events_test.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")

const FRAME := 1.0 / 60.0

var _world: World
var _player: WgWalker
## The battles played, as their screens showed them.
var _battles: Array[WgBattle] = []
var _said: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting(WgScriptContext.SETTING, _Studio.SCRIPT_CONTEXT)
	_world.events.battles = _world.battles
	_world.events.audio = _world.fake_audio
	_world.encounters.start = _world.battles.start_wild
	_world.particles._loaded[&"exclamation"] = WgParticle.new()
	_battles.clear()
	_said.clear()
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 7), WgPlayerInput.new())
	_player.turn(Vector2i.UP)
	_world.maps.traveller = _player


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Studio's trainer `number` (`trainer_<number>`), one Flamon of `level`.
func _trainer(number: int, level: int) -> void:
	var trainer := WgTrainer.new()
	trainer.id = StringName("trainer_%d" % number)
	trainer.name = "Trainer %d" % number
	trainer.eye_music = StringName("eye_%d" % number)
	trainer.party.assign([{"species": &"flamon", "level": level, "moves": [&"tackle"]}])
	_world.battles.trainers.register(trainer)


## Event 1 on `cell`, facing down.
func _event(cell := Vector2i(5, 2)) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	var page := Events.page()
	page.sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


## `count` presses of `ui_accept`.
static func _accepts(count: int) -> Array:
	var pressed := []
	pressed.resize(count)
	pressed.fill("ui_accept")
	return pressed


static func _script(source: String) -> WgEventScript:
	var made := WgEventScript.new()
	made.source = source
	return made


## Runs `commands` as event `event`'s list until it ends, playing its
## battles with `inputs` and reading what is said; the list.
func _play(commands: Array[WgEventCommand], event: WgEvent, inputs: Array) -> EventRun:
	var running := EventRun.new(_world.events)
	running.setup(commands, event)
	_world.inputs.assign(inputs)
	for _step in 4000:
		running.advance(FRAME)
		if event != null and is_instance_valid(event):
			event.advance(FRAME)
		_player.advance(FRAME)
		var top := _world.screens.top()
		if top is WgBattleScreen:
			var battle := (top as WgBattleScreen).battle
			if not battle in _battles:
				_battles.append(battle)
			if (
				(top as WgBattleScreen).phase in [&"menu", &"moves", &"targets"]
				and not _world.inputs.is_empty()
			):
				_world.press(_world.inputs.pop_front())
			elif (top as WgBattleScreen).waits_confirm:
				# A third line to come: the key.
				_world.press("ui_accept")
				top.call(&"advance", FRAME * 6)
			else:
				top.call(&"advance", FRAME * 6)
		elif top != null and top == _world.dialogue.box and top.visible:
			var box := _world.dialogue.box
			box.set_process(false)
			box.advance(10.0)
			_said.append(box.shown_text())
			_world.press("ui_accept")
		elif top != null and top.has_method(&"advance"):
			top.call(&"advance", FRAME * 6)
		elif not running.is_running():
			break
		await get_tree().process_frame
	return running


func test_a_trainer_battle_word_is_played_once_the_script_ends_its_switches_and_variables() -> void:
	_trainer(13, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var event := _event()
	var running := EventRun.new(_world.events)
	running.setup([] as Array[WgEventCommand], event)
	_world.story.set_flag(running.local_switch("A"))
	await _play(
		(
			[
				_script(
					(
						"game_temp.battle_can_lose = true\n"
						+ 'start_trainer_battle(13, {bgm = "battle_13"})\n'
						+ 'set_flag(&"switch_9", not local("A"))\n'
						+ 'set_value(&"variable_9", gv(8))\n'
						+ 'game_temp.battle_proc = func(n): set_value(&"variable_6", n + 10)'
					)
				),
			]
			as Array[WgEventCommand]
		),
		event,
		["ui_accept", "ui_accept"]
	)
	assert_int(_battles.size()).is_equal(1)
	# At once: A off, the trainer in variable 8; after: 8 back to 0, B on.
	(
		assert_array(
			[
				_world.story.has(&"switch_9"),
				_world.story.value(&"variable_9"),
				_world.story.value(&"variable_8"),
				_world.story.has(running.local_switch("A")),
				_world.story.has(running.local_switch("B")),
				_world.story.value(&"variable_6"),
			]
		)
		. is_equal([true, 13, 0, false, true, 10])
	)
	# Set before the word, a battle that may be lost is not this one.
	assert_bool(_battles[0].setup.can_lose).is_false()
	assert_array(_world.fake_audio.played).contains(["music battle_13 1.0"])


func test_a_gym_leader_s_or_a_wild_troop_changes_nothing_in_a_trainer_battle_word() -> void:
	_trainer(13, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var event := _event()
	for troop: int in [4, 1]:
		await _play(
			[_script("start_trainer_battle(13, {troop_id = %d})" % troop)] as Array[WgEventCommand],
			event,
			["ui_accept", "ui_accept"]
		)
	assert_int(_battles.size()).is_equal(2)
	for battle: WgBattle in _battles:
		assert_str(battle.setup.kind).is_equal("trainer")
		assert_str(battle.setup.trainers[0].id).is_equal("trainer_13")


func test_set_after_the_word_a_battle_may_be_lost_and_the_list_goes_on() -> void:
	_trainer(10, 100)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	var event := _event()
	var after := WgEventSetSwitches.new()
	after.first = 4
	after.last = 4
	var running := await _play(
		(
			[
				_script(
					(
						"start_trainer_battle(10)\ngame_temp.battle_can_lose = true\n"
						+ 'game_temp.battle_proc = func(n): set_value(&"variable_6", n)'
					)
				),
				after,
			]
			as Array[WgEventCommand]
		),
		event,
		["ui_accept", "ui_accept", "ui_accept", "ui_accept"]
	)
	assert_str(running.battle_result).is_equal("lost")
	assert_bool(_battles[0].setup.can_lose).is_true()
	assert_bool(_world.story.has(&"switch_4")).is_true()
	assert_int(int(_world.story.value(&"variable_6"))).is_equal(2)
	assert_bool(_world.story.has(running.local_switch("B"))).is_false()


func test_a_trainer_and_a_friend_fight_together_a_second_trainer_0_none() -> void:
	_trainer(6, 5)
	_trainer(5, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		[_script("start_double_trainer_battle_with_friend(6, 0, 5)")] as Array[WgEventCommand],
		_event(),
		_accepts(20)
	)
	assert_int(_battles.size()).is_equal(1)
	var setup := _battles[0].setup
	assert_array([setup.trainers.size(), setup.allies[0].id, setup.double]).is_equal(
		[1, &"trainer_5", true]
	)
	assert_bool(setup.ally_can_win).is_false()
	(
		assert_array(
			[35, 36].map(
				func(n: int) -> int: return int(_world.story.value(StringName("variable_%d" % n)))
			)
		)
		. is_equal([0, 0])
	)


func test_switch_48_on_the_friend_may_win_alone_in_that_battle_the_switch_left_on() -> void:
	_trainer(6, 5)
	_trainer(5, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.story.set_flag(&"switch_48")
	await _play(
		[_script("start_double_trainer_battle_with_friend(6, 0, 5)")] as Array[WgEventCommand],
		_event(),
		_accepts(20)
	)
	assert_int(_battles.size()).is_equal(1)
	assert_bool(_battles[0].setup.ally_can_win).is_true()
	# As the reference: the switch is the game's to turn off.
	assert_bool(_world.story.has(&"switch_48")).is_true()


func test_two_trainers_fight_side_by_side() -> void:
	_trainer(3, 5)
	_trainer(4, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		[_script("start_double_trainer_battle(3, 4)")] as Array[WgEventCommand],
		_event(),
		_accepts(20)
	)
	assert_int(_battles.size()).is_equal(1)
	var ids := _battles[0].setup.trainers.map(
		func(trainer: WgTrainer) -> StringName: return trainer.id
	)
	assert_array(ids).is_equal([&"trainer_3", &"trainer_4"])


func test_three_trainers_fight_together_three_at_a_time_their_variables_0_after() -> void:
	for number: int in [3, 4, 7]:
		_trainer(number, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.story.set_value(&"variable_36", 0)
	await _play(
		(
			[
				_script(
					(
						"start_triple_trainer_battle(3, 4, 7)\n"
						+ 'set_value(&"variable_9", gv(37))\n'
						+ 'set_value(&"variable_10", gv(36))'
					)
				)
			]
			as Array[WgEventCommand]
		),
		_event(),
		_accepts(40)
	)
	assert_int(_battles.size()).is_equal(1)
	var ids := []
	for trainer in _battles[0].setup.trainers:
		ids.append(trainer.id)
	assert_array(ids).is_equal([&"trainer_3", &"trainer_4", &"trainer_7"])
	assert_bool(_battles[0].setup.triple).is_true()
	# At once: the third in 37, none beside the player; after: all back to 0.
	var values := []
	for number: int in [9, 10, 8, 35, 36, 37, 38]:
		values.append(int(_world.story.value(StringName("variable_%d" % number))))
	assert_array(values).is_equal([7, 0, 0, 0, 0, 0, 0])


func test_a_wild_battle_word_of_a_species_or_two_together() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.story.set_value(&"variable_6", 0)
	await _play(
		(
			[
				_script(
					(
						"game_temp.battle_can_lose = true\n"
						+ 'call_battle_wild(&"flamon", 3)\n'
						+ "game_temp.battle_proc = func(n):\n"
						+ '\tset_value(&"variable_6", gv(6) + n + 10)'
					)
				),
				_script(
					(
						'call_battle_wild(&"flamon", 4, &"plainmon", 6)\n'
						+ "game_temp.battle_can_lose = true"
					)
				),
			]
			as Array[WgEventCommand]
		),
		_event(),
		_accepts(20)
	)
	assert_int(_battles.size()).is_equal(2)
	var foes := _battles.map(
		func(battle: WgBattle) -> Array:
			return battle.setup.sides[1].map(
				func(pokemon: WgPokemon) -> String:
					return "%s %d" % [pokemon.species, pokemon.level]
			)
	)
	assert_array(foes).is_equal([["flamon 3"], ["flamon 4", "plainmon 6"]])
	# Reset by the word, read once the script ends.
	(
		assert_array(_battles.map(func(battle: WgBattle) -> bool: return battle.setup.can_lose))
		. is_equal([false, true])
	)
	# Called once: the next battle calls none.
	assert_int(int(_world.story.value(&"variable_6"))).is_equal(10)


func test_the_wild_battle_word_by_its_french_name() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		[_script('demarrer_combat(&"flamon", 4, &"plainmon", 6)')] as Array[WgEventCommand],
		_event(),
		_accepts(20)
	)
	assert_int(_battles.size()).is_equal(1)
	assert_int(_battles[0].setup.sides[1].size()).is_equal(2)


func test_a_wild_battle_word_against_a_pokemon_made_it_keeps_what_the_battle_did() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		(
			[
				_script(
					(
						'var kept = pokemon_from_hash({id = &"flamon", level = 3})\n'
						+ "call_battle_wild(kept, null)\n"
						+ 'game_temp.battle_proc = func(n): set_value(&"variable_6", kept.hp + 10)'
					)
				),
			]
			as Array[WgEventCommand]
		),
		_event(),
		["ui_accept", "ui_accept"]
	)
	assert_int(_battles.size()).is_equal(1)
	var fought: WgPokemon = _battles[0].setup.sides[1][0]
	assert_array([fought.species, fought.hp, _world.story.value(&"variable_6")]).is_equal(
		[&"flamon", 0, 10]
	)


func test_a_battle_described_is_played_its_team_its_music_as_the_script_left_it() -> void:
	_trainer(1, 5)
	var aside := _world.make(&"plainmon", [&"tackle"], 50)
	var chosen := _world.make(&"plainmon", [&"tackle"], 50)
	_world.add_party([aside, chosen])
	_world.party._team.assign([chosen])
	await _play(
		(
			[
				_script(
					(
						"var bi = battle_info_of(1)\n"
						+ "bi.parties[0][0] = game_temp.temp_team\n"
						+ 'bi.battle_bgm = "xy_trainer_battle"\n'
						+ "game_temp.battle_can_lose = true\n"
						+ "setup_start_battle(bi)"
					)
				),
			]
			as Array[WgEventCommand]
		),
		_event(),
		_accepts(4)
	)
	assert_int(_battles.size()).is_equal(1)
	var setup := _battles[0].setup
	assert_array([setup.sides[0], setup.can_lose, setup.trainers[0].id]).is_equal(
		[[chosen], true, &"trainer_1"]
	)
	assert_array(_world.fake_audio.played).contains(["music xy_trainer_battle 1.0"])


func test_three_trainers_and_two_friends_fight_three_at_a_time_their_variables_0_after() -> void:
	for number: int in [3, 4, 7, 5, 6]:
		_trainer(number, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		(
			[
				_script(
					(
						"start_triple_trainer_battle_with_friend(3, 4, 7, 5, 6)\n"
						+ 'set_value(&"variable_9", gv(38))'
					)
				)
			]
			as Array[WgEventCommand]
		),
		_event(),
		_accepts(60)
	)
	assert_int(_battles.size()).is_equal(1)
	var ids := []
	for trainer in _battles[0].setup.trainers + _battles[0].setup.allies:
		ids.append(trainer.id)
	assert_array(ids).is_equal(
		[&"trainer_3", &"trainer_4", &"trainer_7", &"trainer_5", &"trainer_6"]
	)
	assert_bool(_battles[0].setup.triple).is_true()
	# At once: the second friend in 38; after: all back to 0.
	var values := []
	for number: int in [9, 8, 35, 36, 37, 38]:
		values.append(int(_world.story.value(StringName("variable_%d" % number))))
	assert_array(values).is_equal([6, 0, 0, 0, 0, 0])


func test_a_battle_described_with_two_friends_puts_both_beside_the_player() -> void:
	for number: int in [1, 4, 5]:
		_trainer(number, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		[_script("setup_start_battle(battle_info_of(1, 0, 4, 0, 5))")] as Array[WgEventCommand],
		_event(),
		_accepts(40)
	)
	assert_int(_battles.size()).is_equal(1)
	var ids := []
	for trainer in _battles[0].setup.allies:
		ids.append(trainer.id)
	assert_array(ids).is_equal([&"trainer_4", &"trainer_5"])
	assert_bool(_battles[0].setup.triple).is_true()


func test_a_battle_described_with_a_third_trainer_is_a_triple() -> void:
	for number: int in [1, 2, 3]:
		_trainer(number, 5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		[_script("setup_start_battle(battle_info_of(1, 2, 0, 3))")] as Array[WgEventCommand],
		_event(),
		_accepts(40)
	)
	assert_int(_battles.size()).is_equal(1)
	var ids := []
	for trainer in _battles[0].setup.trainers:
		ids.append(trainer.id)
	assert_array(ids).is_equal([&"trainer_1", &"trainer_2", &"trainer_3"])
	assert_bool(_battles[0].setup.triple).is_true()


func test_three_foes_described_by_hand_fight_together_three_at_a_time() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var lines := ["var bi = battle_info_of(0)"]
	for name: String in ["Ann", "Bob", "Cid"]:
		lines.append(
			'bi.add_party(1, [pokemon_from_hash({id = &"plainmon", level = 5})], "%s")' % name
		)
	lines.append("setup_start_battle(bi)")
	await _play([_script("\n".join(lines))] as Array[WgEventCommand], _event(), _accepts(40))
	assert_int(_battles.size()).is_equal(1)
	var names := []
	for trainer: WgTrainer in _battles[0].setup.trainers:
		names.append(trainer.name)
	assert_array(names).is_equal(["Ann", "Bob", "Cid"])
	assert_bool(_battles[0].setup.triple).is_true()


func test_a_foe_described_by_hand_is_fought_capped_its_words_hers() -> void:
	_megamon()
	var folder := _world.sandbox.root + "graphics/battlers/"
	DirAccess.make_dir_recursive_absolute(folder)
	Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png(folder + "dp_scientist_f.png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	var own := _world.make(&"plainmon", [&"tackle"], 100)
	_world.add_party([own])
	var before := own.to_data()
	await _play(
		(
			[
				_script(
					(
						"var bi = battle_info_of(0)\n"
						+ "bi.max_level = 32\n"
						+ 'var razor = pokemon_from_hash({id = &"megamon", level = 33, '
						+ 'given_name = "Razor", item = &"megastone", trainer_name = "Marie"})\n'
						+ 'bi.add_party(1, [razor], "Marie", "Scientist", "dp_scientist_F", '
						+ '{&"mega_bracelet": 1}, 255, 4, "I predicted you.", "Chaos theory...")\n'
						+ "game_temp.battle_can_lose = true\n"
						+ "setup_start_battle(bi)"
					)
				),
			]
			as Array[WgEventCommand]
		),
		_event(),
		_accepts(80)
	)
	assert_int(_battles.size()).is_equal(1)
	var marie: WgTrainer = _battles[0].setup.trainers[0]
	(
		assert_array(
			[marie.name, marie.title, marie.ai, marie.money, marie.won_text, marie.lost_text]
		)
		. is_equal(["Marie", "Scientist", 4, 255, "Chaos theory...", "I predicted you."])
	)
	assert_object(marie.picture).is_not_null()
	assert_dict(marie.bag).is_equal({&"mega_bracelet": 1})
	var razor: WgBattler = _battles[0].sides[1][0]
	assert_array([razor.level, razor.mega, razor.pokemon.nickname]).is_equal([32, true, "Razor"])
	assert_int(_battles[0].sides[0][0].level).is_equal(32)
	assert_dict(own.to_data()).is_equal(before)


## Megamon, whose Megastone Mega Evolves it into its form 30, and the Mega
## Bracelet allowing it.
func _megamon() -> void:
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
		species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"mega_bracelet", &"megastone"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		item.data = {"allows_mega": id == &"mega_bracelet"}
		_world.items.register(item)


func test_a_trainer_walks_up_its_eye_music_a_file_or_a_trainer_s_then_speaks() -> void:
	_trainer(13, 5)
	var event := _event(Vector2i(5, 2))
	await _play(
		(
			[_script('trainer_eye_sequence("Hey, you!", {eye_bgm = "spotted - lass.ogg"})')]
			as Array[WgEventCommand]
		),
		event,
		[]
	)
	assert_array(_said).is_equal(["Hey, you!"])
	assert_array([event.cell, event.facing, _player.facing]).is_equal(
		[Vector2i(5, 6), Vector2i.DOWN, Vector2i.UP]
	)
	assert_array(_world.fake_audio.played).contains(["over trainer_eye spotted - lass.ogg"])
	_world.fake_audio.played.clear()
	_said.clear()
	await _play(
		[_script('trainer_eye_sequence("Again!", {eye_bgm = 13})')] as Array[WgEventCommand],
		event,
		[]
	)
	assert_array(_said).is_equal(["Again!"])
	assert_array(_world.fake_audio.played).contains(["over trainer_eye eye_13"])


func test_a_trainer_walks_up_with_its_sounds_volume_and_pitch_in_hundredths() -> void:
	_trainer(13, 5)
	var event := _event(Vector2i(5, 2))
	await _play(
		(
			[
				_script(
					(
						'trainer_eye_sequence("Hey!", {eye_bgm = ["spotted.ogg", 80, 110], '
						+ 'exclamation_se = ["surprised", 50, 150]})'
					)
				)
			]
			as Array[WgEventCommand]
		),
		event,
		[]
	)
	assert_array(_world.fake_audio.played).contains_exactly(
		["effect surprised 0.5 1.5", "over trainer_eye spotted.ogg 0.8 1.1"]
	)
	_world.fake_audio.played.clear()
	event.place_at(Vector2i(5, 2))
	await _play(
		(
			[_script('trainer_eye_sequence("Again!", {eye_bgm = [13], exclamation_se = "pop"})')]
			as Array[WgEventCommand]
		),
		event,
		[]
	)
	assert_array(_world.fake_audio.played).contains_exactly(
		["effect pop", "over trainer_eye eye_13"]
	)


func test_the_battles_background_a_script_names_until_the_next_warp() -> void:
	var picture := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	var folder := _world.sandbox.root + "graphics/battlebacks/"
	DirAccess.make_dir_recursive_absolute(folder)
	picture.save_png(folder + "back_ice.png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	await _play(
		[_script("game_temp.battleback_name = 'back_ice'")] as Array[WgEventCommand], null, []
	)
	assert_object(_world.battles.background).is_not_null()
	await _play([_script("game_temp.battleback_name = ''")] as Array[WgEventCommand], null, [])
	assert_object(_world.battles.background).is_null()


func test_a_battle_s_end_is_given_to_battle_proc_as_the_reference_s_number() -> void:
	# A wild foe that ran away: 3, which none of If Win, If Escape, If Lose
	# reads.
	var Words := preload("res://addons/wildgrass/studio/studio_battle_words.gd")
	assert_dict(Words.ENDINGS).is_equal(
		{&"won": 0, &"fled": 1, &"blown_away": 1, &"lost": 2, &"caught": -1, &"foe_fled": 3}
	)
