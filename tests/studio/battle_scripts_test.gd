extends GdUnitTestSuite

# Studio's battle scripts and the words around them (feature 33, step 11):
# a battle's `battle_id` playing the game's battle script, Studio's
# trainer described by `add_trainer`, a list's `ivars`, a Pokémon received
# as the reference's sequence gives it, the player's gender, and the files
# the import writes to translate them.

const World := preload("res://tests/support/battle_screen_world.gd")
const EventRun := preload("res://addons/wildgrass/events/event_run.gd")
const Events := preload("res://tests/events/events_test.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioBattleScript := preload("res://addons/wildgrass/studio/studio_battle_script.gd")
const _StudioBattleWords := preload("res://addons/wildgrass/studio/studio_battle_words.gd")

const FRAME := 1.0 / 60.0
## A battle script of the game's: its trainer speaks as the battle begins,
## and what it made is kept on the battle.
const SPEAKING := """extends "res://addons/wildgrass/studio/studio_battle_script.gd"


func on_begin(battle: WgBattle) -> void:
	var before := battle.events.size()
	show_event_message(battle, "17, 212 :[name=Palbolsky]:My first Pokémon.")
	battle.set_meta(&"made", battle.events.slice(before))
"""

var _world: World
var _player: WgWalker
## The battles played, as their screens showed them.
var _battles: Array[WgBattle] = []
var _said: Array[String] = []
var _words := Translation.new()


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting(WgScriptContext.SETTING, _Studio.SCRIPT_CONTEXT)
	_world.sandbox.set_setting(
		_StudioBattleWords.BATTLE_SCRIPTS_SETTING, _world.sandbox.root + "battle_scripts"
	)
	_world.events.battles = _world.battles
	_world.events.audio = _world.fake_audio
	_battles.clear()
	_said.clear()
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 7), WgPlayerInput.new())
	_world.maps.traveller = _player
	_words.locale = TranslationServer.get_locale()
	_words.add_message("dialogs.8999.15", "{player} received {pkname_0}!")
	_words.add_message("dialogs.8999.16", "A nickname?")
	_words.add_message("dialogs.8999.17", "So, {pknick_0}?")
	_words.add_message("dialogs.8999.18", "{pknick_0} was sent to {boxname}.")
	TranslationServer.add_translation(_words)


func after_test() -> void:
	TranslationServer.remove_translation(_words)
	_world.root.free()
	_world.cleanup()


## Studio's trainer 9 (`trainer_9`), Palbolsky: `species` (a Plainmon,
## then a Flamon), each of `level`.
func _palbolsky(level: int, species: Array[StringName] = [&"plainmon", &"flamon"]) -> void:
	var trainer := WgTrainer.new()
	trainer.id = &"trainer_9"
	trainer.name = "Palbolsky"
	trainer.title = "Champion"
	trainer.picture = _world.picture
	for each in species:
		trainer.party.append({"species": each, "level": level, "moves": [&"tackle"]})
	_world.battles.trainers.register(trainer)


## Writes the game's battle script `number` with `source`.
func _battle_script(number: int, source: String) -> void:
	var folder := _world.sandbox.root + "battle_scripts/"
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder + "%05d.gd" % number, FileAccess.WRITE)
	file.store_string(source)
	file.close()


## Event 1, facing down.
func _event() -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(5, 2))
	event.pages = [Events.page()]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


static func _script(source: String) -> WgEventScript:
	var made := WgEventScript.new()
	made.source = source
	return made


static func _list(sources: Array[String]) -> Array[WgEventCommand]:
	var commands: Array[WgEventCommand] = []
	for source in sources:
		commands.append(_script(source))
	return commands


## Runs `commands` as event 1's list until it ends: its battles fought by
## Confirm, its questions answered yes, a nickname asked given `nickname`.
func _play(commands: Array[WgEventCommand], nickname := "") -> EventRun:
	var event := _event()
	var running := EventRun.new(_world.events)
	running.setup(commands, event)
	for _step in 6000:
		running.advance(FRAME)
		var top := _world.screens.top()
		if top is WgBattleScreen:
			var battle := (top as WgBattleScreen).battle
			if not battle in _battles:
				_battles.append(battle)
			if (top as WgBattleScreen).phase in [&"menu", &"moves", &"targets"]:
				_world.press("ui_accept")
			else:
				top.call(&"advance", FRAME * 6)
		elif top is WgNamingScreen:
			var naming := top as WgNamingScreen
			for _letter in naming.chars.size():
				naming.remove_char()
			for letter in nickname:
				naming.add_char(letter)
			naming.confirm()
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


func test_a_battle_id_plays_the_game_s_battle_script() -> void:
	_palbolsky(5)
	_battle_script(3, SPEAKING)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		_list(
			[
				(
					"var bi = battle_info_of(0)\n"
					+ "add_trainer(bi, 1, 9)\n"
					+ "bi.battle_id = 3\n"
					+ "setup_start_battle(bi)"
				)
			]
		)
	)
	assert_int(_battles.size()).is_equal(1)
	var script := _battles[0].setup.battle_script
	assert_object(script).is_instanceof(_StudioBattleScript)
	var made: Array = _battles[0].get_meta(&"made", [])
	(
		assert_array(made.map(func(each: WgBattleEvent) -> String: return each.what))
		. is_equal(["speak", "held", "spoken"])
	)
	assert_str(made[1].key).is_equal("dialogs.17.212")


func test_a_battle_id_with_no_script_plays_without_logged() -> void:
	_palbolsky(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		_list(
			[
				(
					"var bi = battle_info_of(0)\n"
					+ "add_trainer(bi, 1, 9)\n"
					+ "bi.battle_id = 4\n"
					+ "setup_start_battle(bi)"
				)
			]
		)
	)
	assert_int(_battles.size()).is_equal(1)
	assert_object(_battles[0].setup.battle_script).is_null()
	assert_str(_battles[0].result).is_equal("won")
	var missing := "a battle script the game has not written"
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return missing in line))
		. has_size(1)
	)


func test_studio_s_words_are_the_engine_s_events() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.wild(_world.make(&"plainmon", [&"splash"], 5))
	var words := _StudioBattleScript.new()
	words.show_message(battle, "17, 206 :[name=Palbolsky]:Excited!", "plain words")
	words.bgs_play(battle, "BGS_Crowd_BW2", 80, 110)
	words.bgs_fade(battle, 1000)
	words.bgm_pitch(battle, 110)
	var made := battle.events.slice(-5).map(_shown)
	(
		assert_array(made)
		. is_equal(
			[
				[&"message", &"held", "dialogs.17.206", {}],
				[&"message", &"held", "plain words", {}],
				[&"ambience", &"bgs_crowd_bw2", "", {"volume": 0.8, "pitch": 1.1}],
				[&"ambience", &"", "", {"seconds": 1.0}],
				[&"music", &"", "", {"pitch": 1.1}],
			]
		)
	)


static func _shown(each: WgBattleEvent) -> Array:
	return [each.kind, each.what, each.key, each.values]


func test_add_trainer_describes_studio_s_trainer_its_party_a_list_to_edit() -> void:
	_palbolsky(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	await _play(
		_list(
			[
				(
					"var bi = battle_info_of(0)\n"
					+ "add_trainer(bi, 1, 9)\n"
					+ "bi.parties[1][0].pop_front()\n"
					+ "setup_start_battle(bi)"
				)
			]
		)
	)
	assert_int(_battles.size()).is_equal(1)
	var fought: WgTrainer = _battles[0].setup.trainers[0]
	assert_array([fought.name, fought.title, fought.picture]).is_equal(
		["Palbolsky", "Champion", _world.picture]
	)
	(
		assert_array(
			fought.party.map(func(row: Dictionary) -> StringName: return row["pokemon"].species)
		)
		. is_equal([&"flamon"])
	)
	(
		assert_array(
			_battles[0].sides[1].map(
				func(each: WgBattler) -> StringName: return each.pokemon.species
			)
		)
		. is_equal([&"flamon"])
	)
	# No battle_id: no battle script looked for.
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return "battle script" in line)
		)
		. is_empty()
	)
	# Studio's trainer itself keeps its party.
	assert_int(_world.battles.trainers.find(&"trainer_9").party.size()).is_equal(2)


func test_a_list_s_scripts_share_their_ivars() -> void:
	await _play(_list(["ivars.reward = 7", "set_gv(5, ivars.reward)"]))
	await _play(_list(['set_gv(6, ivars.get("reward", 0))']))
	assert_array([_world.story.value(&"variable_5"), _world.story.value(&"variable_6")]).is_equal(
		[7, 0]
	)


func test_receive_pokemon_sequence_gives_names_and_its_pp_are_full() -> void:
	# Palbolsky's Flamon is faster than the lead: it uses its move. The party
	# full, the Flamon received goes to a box.
	_palbolsky(60, [&"flamon"])
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	_world.party.config().size = 1
	await _play(
		_list(
			[
				(
					"var bi = battle_info_of(0)\n"
					+ "add_trainer(bi, 1, 9)\n"
					+ "ivars.reward = bi.parties[1][0].back()\n"
					+ "game_temp.battle_can_lose = true\n"
					+ "setup_start_battle(bi)"
				),
				"await receive_pokemon_sequence(ivars.reward)",
			]
		),
		"Lati"
	)
	assert_int(_battles.size()).is_equal(1)
	var fought: WgBattler = _battles[0].sides[1][0]
	assert_int(fought.moves[0].pp).is_less(fought.moves[0].max_pp)
	var boxes := _world.party.boxes
	var received: WgPokemon = boxes.at(0, 0)
	assert_array([received.species, received.nickname]).is_equal([&"flamon", "Lati"])
	assert_int(received.moves[0].pp).is_equal(received.moves[0].max_pp)
	(
		assert_array(_said.slice(-4))
		. is_equal(
			[
				"Red received Flamon!",
				"A nickname?",
				"So, Lati?",
				"Lati was sent to %s." % boxes.name(0),
			]
		)
	)
	assert_array(_world.fake_audio.played).contains(["play received_creature"])


func test_playing_girl_is_the_player_s_gender() -> void:
	_world.trainer.girl = true
	await _play(_list(["set_gs(3, game_trainer.playing_girl)"]))
	assert_bool(_world.story.has(&"switch_3")).is_true()
	_world.trainer.girl = false
	await _play(_list(["set_gs(4, not game_trainer.playing_girl)"]))
	assert_bool(_world.story.has(&"switch_4")).is_true()


func test_each_battle_script_gets_a_file_to_write_a_written_one_s_lines_kept() -> void:
	var data := _world.sandbox.root + "Data/"
	DirAccess.make_dir_recursive_absolute(data + "Events/Battle")
	var demo := FileAccess.open(data + "Events/Battle/00002 Demo.rb", FileAccess.WRITE)
	demo.store_string(
		(
			"# Studio's comment\n"
			+ "Battle::Scene.register_event(:logic_init) do |scene|\n"
			+ "  scene.show_message('17, 206 Hi')\n"
			+ "end\n"
		)
	)
	demo.close()
	var palbolsky := FileAccess.open(data + "Events/Battle/00003 Palbolsky.rb", FileAccess.WRITE)
	palbolsky.store_string("PFM::Text.set_variable('[PLAYER]', $trainer.name)\n")
	palbolsky.close()
	var folder := _world.sandbox.root + "battle_scripts"
	_battle_script(3, SPEAKING)
	var events := _StudioEvents.new(data)
	assert_int(events.write_battle_scripts(folder)).is_equal(1)
	var written := FileAccess.get_file_as_string(folder + "/to_translate/00002.gd")
	assert_str(written).starts_with('extends "%s"' % _Studio.BATTLE_SCRIPT)
	assert_str(written).contains("#   <module>::Scene.register_event(:logic_init) do |scene|")
	assert_str(written).not_contains("Studio's comment")
	assert_bool(FileAccess.file_exists(folder + "/to_translate/00003.gd")).is_false()
	assert_bool(events.messages.translations.has("dialogs.17.212")).is_true()
	assert_array(events.messages.text_variables).contains(["[PLAYER]"])
	# A script written that receives a Pokémon keeps Studio's lines saying so.
	var ruby := "receive_pokemon_sequence(@reward)"
	events.scripts_folder = _world.sandbox.root + "scripts"
	DirAccess.make_dir_recursive_absolute(events.scripts_folder)
	var own := FileAccess.open(
		events.scripts_folder.path_join(_StudioEvents.hash_of(ruby) + ".gd"), FileAccess.WRITE
	)
	own.store_string("func run() -> void:\n\tawait receive_pokemon_sequence(ivars.reward)\n")
	own.close()
	assert_str(events.translated(ruby, false)).is_not_empty()
	for at: int in [15, 16, 17, 18]:
		assert_bool(events.messages.translations.has("dialogs.8999.%d" % at)).is_true()
	# A file written by hand in its folder stays.
	var touched := FileAccess.open(folder + "/to_translate/00002.gd", FileAccess.WRITE)
	touched.store_string(written + "\n\nfunc on_begin(battle: WgBattle) -> void:\n\tpass\n")
	touched.close()
	events.write_battle_scripts(folder)
	assert_str(FileAccess.get_file_as_string(folder + "/to_translate/00002.gd")).contains(
		"func on_begin"
	)
