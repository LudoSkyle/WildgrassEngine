extends GdUnitTestSuite

# A battle's script on the battle screen (feature 33, step 11): its lines
# waiting for Confirm, their speaker named, its trainer coming in to say
# them and going, its ambience, its waits, its music's pitch.

const World := preload("res://tests/support/battle_screen_world.gd")
const ScreenScript := preload("res://addons/wildgrass/battle/battle_screen_script.gd")
const ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")


## The audio, the pitch and the ambiences recorded too.
class Recorder:
	extends "res://tests/support/battle_screen_world.gd".FakeAudio

	func play_music(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
		played.append("music %s %s %s" % [sound_name, volume, pitch])

	func music_name() -> StringName:
		setup()
		return &"palbolsky_theme"

	func play_ambience(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
		played.append("ambience %s %s %s" % [sound_name, volume, pitch])

	func fade_ambience(seconds: float) -> void:
		played.append("fade ambience %s" % seconds)


## Knows it was begun.
class Said:
	extends WgBattleScript

	var begun := false

	func on_begin(_battle: WgBattle) -> void:
		begun = true


var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The battle screen on the menu: a trainer's battle, its picture 40 wide,
## or a wild one.
func _on_the_menu(trainer := false) -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	var battle := _world.wild(_world.make(&"plainmon", [&"splash"], 5))
	if trainer:
		var palbolsky := WgTrainer.new()
		palbolsky.name = "Palbolsky"
		palbolsky.picture = ImageTexture.create_from_image(
			Image.create(40, 60, false, Image.FORMAT_RGBA8)
		)
		battle.setup.kind = &"trainer"
		battle.setup.trainers.assign([palbolsky])
		battle.setup.trainer_bags.assign([{}])
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle})
	screen.run()
	for _step in 400:
		if screen.phase == &"menu":
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")
	return screen


## Plays `events` on `screen` for `seconds`, 0.1 s a step: true once done.
func _play_for(screen: WgBattleScreen, events: Array[WgBattleEvent], seconds: float) -> Array:
	var done := [false]
	var playing := func() -> void:
		await screen._play(events)
		done[0] = true
	playing.call()
	for _step in roundi(seconds * 10.0):
		if done[0]:
			break
		screen.advance(0.1)
	return done


func test_a_held_line_waits_for_confirm() -> void:
	var screen := _on_the_menu()
	var line := WgBattleEvent.message("Listen to the crowd!")
	line.what = &"held"
	var done := _play_for(screen, [line], screen.battle.config.message_seconds + 2.0)
	assert_bool(done[0]).is_false()
	assert_str(screen.phase).is_equal(&"message")
	assert_str((screen.get_node(screen.message) as Label).text).is_equal("Listen to the crowd!")
	assert_bool(screen._node(screen.prompt).visible).is_true()
	_world.press("ui_accept")
	screen.advance(0.1)
	assert_bool(done[0]).is_true()
	assert_bool(screen._node(screen.prompt).visible).is_false()


func test_a_line_s_speaker_is_named_over_the_box_while_it_shows() -> void:
	var screen := _on_the_menu()
	var heard: Array[String] = []
	screen.said.connect(func(text: String) -> void: heard.append(text))
	var line := WgBattleEvent.message("[speaker=Palbolsky][speaker_color=#ff8000]Listen!")
	line.what = &"held"
	var done := _play_for(screen, [line], 1.0)
	var window := screen.get_node(screen.speaker) as Control
	var written := screen.get_node(screen.speaker_name) as Label
	var shown_box := screen.get_node(screen.box) as Control
	assert_bool(done[0]).is_false()
	assert_bool(window.visible).is_true()
	assert_str(written.text).is_equal("Palbolsky")
	assert_object(written.get_theme_color(&"font_color")).is_equal(Color("ff8000"))
	assert_float(window.position.x).is_equal(shown_box.position.x)
	assert_float(window.position.y + window.size.y).is_equal(shown_box.position.y)
	assert_str((screen.get_node(screen.message) as Label).text).is_equal("Listen!")
	assert_array(heard).is_equal(["Listen!"])
	_world.press("ui_accept")
	screen.advance(0.1)
	assert_bool(done[0]).is_true()
	assert_bool(window.visible).is_false()
	# The next line, its speaker none: no name.
	var plain := WgBattleEvent.message("The crowd roars!")
	plain.what = &"held"
	_play_for(screen, [plain], 0.5)
	assert_bool(window.visible).is_false()
	assert_str((screen.get_node(screen.message) as Label).text).is_equal("The crowd roars!")
	_world.press("ui_accept")
	screen.advance(0.1)
	# A shorter name: a window as narrow as it.
	var wide := window.size.x
	var short := WgBattleEvent.message("[speaker=Al]Go!")
	short.what = &"held"
	_play_for(screen, [short], 0.5)
	assert_float(window.size.x).is_less(wide)
	assert_float(window.size.x).is_equal(window.get_combined_minimum_size().x)


func test_a_speaker_s_name_is_said_in_the_player_s_language() -> void:
	var french := Translation.new()
	french.locale = "fr"
	french.add_message("Crowd", "Foule")
	TranslationServer.add_translation(french)
	TranslationServer.set_locale("fr")
	var screen := _on_the_menu()
	var line := WgBattleEvent.message("[speaker=Crowd]Go!")
	line.what = &"held"
	_play_for(screen, [line], 0.5)
	var written := (screen.get_node(screen.speaker_name) as Label).text
	TranslationServer.remove_translation(french)
	TranslationServer.set_locale("en")
	assert_str(written).is_equal("Foule")


func test_the_trainer_comes_in_to_speak_and_goes() -> void:
	var screen := _on_the_menu(true)
	var sprite := screen.get_node(screen.trainer_pictures[0]) as Sprite2D
	var was := [sprite.position.x, sprite.modulate.a, sprite.visible]
	ScreenBars.choosing(screen)
	var speak := WgBattleEvent.of(&"trainer", null)
	speak.what = &"speak"
	assert_bool(_play_for(screen, [speak], 1.0)[0]).is_true()
	assert_float(sprite.position.x).is_equal(ScreenScript.SPEAK_AT)
	assert_bool(sprite.visible).is_true()
	assert_float(sprite.modulate.a).is_equal(1.0)
	assert_bool(screen._bar(1).shown).is_false()
	var spoken := WgBattleEvent.of(&"trainer", null)
	spoken.what = &"spoken"
	var going := _play_for(screen, [spoken], 0.2)
	assert_float(sprite.position.x).is_greater(ScreenScript.SPEAK_AT)
	for _step in 5:
		screen.advance(0.1)
	assert_bool(going[0]).is_true()
	assert_array([sprite.position.x, sprite.modulate.a, sprite.visible]).is_equal(was)


func test_its_ambience_its_wait_and_its_music_s_pitch_play() -> void:
	var screen := _on_the_menu()
	var recorder := Recorder.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	screen.audio = recorder
	var crowd := WgBattleEvent.of(&"ambience", null)
	crowd.what = &"crowd"
	crowd.values = {"volume": 1.0, "pitch": 1.0}
	var wait := WgBattleEvent.of(&"wait", null)
	wait.values = {"seconds": 0.5}
	var fade := WgBattleEvent.of(&"ambience", null)
	fade.values = {"seconds": 1.0}
	var pitch := WgBattleEvent.of(&"music", null)
	pitch.values = {"pitch": 1.1}
	var done := _play_for(screen, [crowd, wait, fade, pitch], 0.3)
	assert_bool(done[0]).is_false()
	assert_array(recorder.played).is_equal(["ambience crowd 1.0 1.0"])
	for _step in 3:
		screen.advance(0.1)
	assert_bool(done[0]).is_true()
	assert_array(recorder.played).is_equal(
		["ambience crowd 1.0 1.0", "fade ambience 1.0", "music palbolsky_theme 1.0 1.1"]
	)


func test_start_trainer_gives_the_battle_its_script() -> void:
	var joey := WgTrainer.new()
	joey.id = &"joey"
	joey.name = "Joey"
	joey.party.assign([{"species": &"flamon", "level": 2, "moves": [&"tackle"]}])
	_world.battles.trainers.register(joey)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var said := Said.new()
	var result: StringName = await _world.run(
		func() -> StringName:
			return await _world.battles.start_trainer(&"joey", {"battle_script": said})
	)
	assert_str(result).is_equal("won")
	assert_bool(said.begun).is_true()


func test_start_wild_gives_the_battle_its_script() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var scripts := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		scripts.append(screen.battle.setup.battle_script)
	var said := Said.new()
	for more: Dictionary in [{"battle_script": said}, {}]:
		var found := {"species": &"flamon", "level": 2}.merged(more)
		_world.inputs.assign(["ui_accept", "ui_accept"])
		var start := func() -> StringName: return await _world.battles.start_wild(found)
		assert_str(await _world.run(start)).is_equal("won")
	assert_array(scripts).is_equal([said, null])
	assert_bool(said.begun).is_true()


func test_a_trainer_s_own_script_is_its_battles_unless_start_trainer_gives_one() -> void:
	var joey := WgTrainer.new()
	joey.id = &"joey"
	joey.name = "Joey"
	joey.party.assign([{"species": &"flamon", "level": 2, "moves": [&"tackle"]}])
	joey.battle_script = Said
	_world.battles.trainers.register(joey)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var scripts := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		scripts.append(screen.battle.setup.battle_script)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var own := func() -> StringName: return await _world.battles.start_trainer(&"joey")
	assert_str(await _world.run(own)).is_equal("won")
	_world.party.heal()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var given := Said.new()
	var giving := func() -> StringName:
		return await _world.battles.start_trainer(&"joey", {"battle_script": given})
	assert_str(await _world.run(giving)).is_equal("won")
	assert_int(scripts.size()).is_equal(2)
	# A new one each battle, begun.
	assert_bool(scripts[0] is Said and (scripts[0] as Said).begun).is_true()
	assert_object(scripts[1]).is_same(given)
