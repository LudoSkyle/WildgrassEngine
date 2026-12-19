extends GdUnitTestSuite

# Studio's PC (feature 37): its 16 battle boxes of 6, its keys, its sounds and
# its words become the engine's.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


## A Studio file of `count` lines of "x", each of `given` (line: text)
## written; `indexed`, each line led by its index, as file 9007.
func _write_lines(file: int, count: int, given: Dictionary, indexed := false) -> void:
	var rows := PackedStringArray(["index,en,fr" if indexed else "en,fr"])
	for line in count:
		var text: String = given.get(line, "x,x")
		rows.append("%d,%s" % [line, text] if indexed else text)
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


func test_studio_s_pc_has_16_battle_boxes_of_6_and_the_reference_s_keys() -> void:
	_studio = StudioProject.install(_world)
	var config := _world.boxes.config()
	assert_array([config.battle_boxes, config.battle_size, config.current_value]).is_equal(
		[16, 6, "variable_4"]
	)
	(
		assert_dict(config.actions)
		. is_equal(
			{
				"switch_view": "button_r2",
				"switch_mode": "button_l2",
				"move_marked": "ui_focus_next",
				"previous_battle": "button_l",
				"next_battle": "button_r",
				"details": "ui_focus_prev",
			}
		)
	)
	# The reference's keys: L on F, R on G, L2 on R, R2 on T; taken back.
	for pair: Array in [
		["button_l", KEY_F], ["button_r", KEY_G], ["button_l2", KEY_R], ["button_r2", KEY_T]
	]:
		assert_bool(InputMap.event_is_action(_key(pair[1]), pair[0], true)).is_true()
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	assert_bool(InputMap.event_is_action(trigger, "button_r2")).is_true()
	_studio.uninstall()
	_studio = null
	# The engine's `button_l` stays (feature 44), Studio's F gone.
	assert_bool(InputMap.event_is_action(_key(KEY_F), "button_l", true)).is_false()


func test_studio_s_pc_sounds_are_the_engine_s_pc_on_and_pc_off() -> void:
	_world.sandbox.write_json(
		"Data/configs/sound_design_config.json",
		{
			"klass": "Configs::Project::SoundDesign",
			"soundEffects":
			{
				"pcStart": {"name": "audio/se/computer_on.wav", "pitch": 100, "volume": 100},
				"pcShutdown": {"name": "audio/se/computer_off.wav", "pitch": 100, "volume": 90}
			},
			"musicEffects": {},
			"backgroundMusic": {},
			"backgroundSound": {}
		}
	)
	_studio = StudioProject.install(_world)
	var sounds := _world.audio.config().sounds
	var root := _world.sandbox.root
	assert_str(sounds["pc_on"]["name"]).is_equal(root + "audio/se/computer_on.wav")
	assert_that(sounds["pc_off"]).is_equal(
		{
			"kind": "effect",
			"name": root + "audio/se/computer_off.wav",
			"volume": 90.0,
			"pitch": 100.0
		}
	)


func test_the_pc_s_words_are_studio_s_lines_its_names_and_counts_the_engine_s() -> void:
	_write_lines(
		9007,
		13,
		{
			0: "What to do with %<box>s?,Que faire avec la boîte %<box>s ?",
			1: "What to do with %<name>s?,Que faire avec %<name>s ?",
			2: "What to do with %<count>d Pokémon?,Que faire avec %<count>d Pokémon ?",
			3: "ADD BOX,AJOUTER BOÎTE",
			9: "Choose where to move %<name>s.,Où déplacer %<name>s ?",
			12: "Do you want to release %<count>d Pokemon?,Relâcher %<count>d Pokémon ?",
		},
		true
	)
	_write_lines(
		100033,
		109,
		{
			88: "You need to keep a healthy Pokémon!,Il vous faut un Pokémon en forme !",
			102: "[VAR PKNICK(0000)] was released.,[VAR PKNICK(0000)] a été relâché.",
			108: "You cannot release the fused Kyurem.,Kyurem fusiorbé ne peut pas être relâché !",
		}
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var label := func(key: String, values := {}) -> String: return _world.texts.label(key, values)
	(
		assert_array(
			[
				label.call("wg.pc.box_options", {"box": "Box 1"}),
				label.call("wg.pc.selected", {"pokemon": "Pichu"}),
				label.call("wg.pc.selected_count", {"count": 3}),
				label.call("wg.pc.add_box"),
				label.call("wg.pc.move_where", {"pokemon": "Pichu"}),
				label.call("wg.pc.release_count_ask", {"count": 2}),
				label.call("wg.pc.keep_healthy"),
				label.call("wg.pc.released", {"pokemon": "Pichu"}),
				label.call("wg.pc.release_fused", {"pokemon": "Kyurem"}),
			]
		)
		. is_equal(
			[
				"What to do with Box 1?",
				"What to do with Pichu?",
				"What to do with 3 Pokémon?",
				"ADD BOX",
				"Choose where to move Pichu.",
				"Do you want to release 2 Pokemon?",
				"You need to keep a healthy Pokémon!",
				"Pichu was released.",
				"You cannot release the fused Kyurem.",
			]
		)
	)
	_world.texts.language = "fr"
	assert_str(label.call("wg.pc.selected", {"pokemon": "Pichu"})).is_equal(
		"Que faire avec Pichu ?"
	)
	assert_str(label.call("wg.pc.released", {"pokemon": "Pichu"})).is_equal("Pichu a été relâché.")
