extends GdUnitTestSuite

# Studio's maps made Godot maps (feature 10 ter), on a tiny Studio project the
# tests write: what the importer writes beside the scenes. A map's sounds, its
# events and the media they use, its wild groups and words. The configs it
# fills in are in maps_configs_test.gd.

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Events := preload("res://tests/studio/events_test.gd")
const Maps := preload("res://tests/studio/maps_test.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")
const Bytes := preload("res://tests/support/sound_bytes.gd")

var _world: World
var _data := ""
var _importer: StudioMaps


func before_test() -> void:
	_world = World.new(self)
	_data = _world.data
	_importer = _world.importer


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A map record's sounds; `bgm` and `bgs`: [name, volume, pitch].
func _write_sounds(id: int, bgm: Array, bgs: Array) -> void:
	_world.sandbox.write_json(
		"Data/Studio/maps/map%03d.json" % id,
		{
			"klass": "Map",
			"id": id,
			"dbSymbol": "map%03d" % id,
			"tiledFilename": "00%d %s" % [id, "Test" if id == 1 else "Twin"],
			"bgm": {"name": bgm[0], "volume": bgm[1], "pitch": bgm[2]},
			"bgs": {"name": bgs[0], "volume": bgs[1], "pitch": bgs[2]}
		}
	)


func _write_studio_sound(path: String) -> void:
	_world.sandbox.write(path, "not a real sound")


func test_a_map_s_music_and_ambience_are_the_files_studio_finds_copied_into_the_game() -> void:
	_write_studio_sound("audio/bgm/Town Theme.ogg")
	_write_studio_sound("audio/bgs/wind.ogg")
	# Studio finds "Wind" in lower case, with its extension.
	_write_sounds(1, ["Town Theme.ogg", 70, 120], ["Wind", 100, 100])
	_importer.audio_folder = _world.sandbox.root + "audio"
	var written := _importer.write_sounds(["map001"])
	assert_array(written).contains_exactly_in_any_order(
		[
			_world.sandbox.root + "audio/music/Town Theme.ogg",
			_world.sandbox.root + "audio/ambience/wind.ogg"
		]
	)
	assert_array(_importer.write_sounds(["map001"])).is_empty()
	var map := _world.import_map()
	assert_array([map.music, map.keep_music, map.ambience, map.keep_ambience]).is_equal(
		[&"Town Theme.ogg", false, &"wind.ogg", false]
	)
	# Each at its volume and pitch.
	(
		assert_array([map.music_volume, map.music_pitch, map.ambience_volume, map.ambience_pitch])
		. is_equal([0.7, 1.2, 1.0, 1.0])
	)
	# The engine finds them there by those names.
	assert_str(_world.audio.path_of(&"music", map.music)).is_equal(
		_world.sandbox.root + "audio/music/Town Theme.ogg"
	)
	assert_str(_world.audio.path_of(&"ambience", map.ambience)).is_equal(
		_world.sandbox.root + "audio/ambience/wind.ogg"
	)
	assert_array(_importer.problems).is_empty()


func test_a_map_s_music_holding_an_mp3_named_ogg_is_named_mp3() -> void:
	Bytes.write(_world.sandbox.root + "audio/bgm/mining.ogg", Bytes.tagged_mp3())
	_write_sounds(1, ["mining", 100, 100], ["", 100, 100])
	_importer.audio_folder = _world.sandbox.root + "audio"
	assert_array(_importer.write_sounds(["map001"])).is_equal(
		[_world.sandbox.root + "audio/music/mining.mp3"]
	)
	var map := _world.import_map()
	assert_that(map.music).is_equal(&"mining.mp3")
	assert_str(_world.audio.path_of(&"music", map.music)).is_equal(
		_world.sandbox.root + "audio/music/mining.mp3"
	)


func test_a_map_naming_no_sound_keeps_the_one_playing_one_missing_or_unplayed_is_silent() -> void:
	_write_studio_sound("audio/bgm/Old.mid")
	_write_studio_sound("audio/bgs/rain.ogg")
	_write_sounds(1, ["", 100, 100], ["Storm", 100, 100])
	_write_sounds(2, ["Old", 100, 100], ["rain.ogg", 80, 150])
	_importer.audio_folder = _world.sandbox.root + "audio"
	assert_array(_importer.write_sounds(["map001", "map002"])).is_equal(
		[_world.sandbox.root + "audio/ambience/rain.ogg"]
	)
	var first := _world.import_map()
	assert_array([first.music, first.keep_music, first.ambience, first.keep_ambience]).is_equal(
		[&"", true, &"", false]
	)
	var second := _world.import_map("map002")
	(
		assert_array(
			[
				second.music,
				second.keep_music,
				second.ambience,
				second.keep_ambience,
				second.ambience_volume,
				second.ambience_pitch
			]
		)
		. is_equal([&"", false, &"rain.ogg", false, 0.8, 1.5])
	)
	(
		assert_array(_importer.problems)
		. is_equal(
			[
				"map001: its ambience 'Storm' is in no file of audio/bgs: silent",
				"map002: its music 'Old.mid' is MID, which Godot does not play: silent",
			]
		)
	)


func test_a_berry_tree_s_place_is_solid_and_faced_planted_or_not() -> void:
	var tends := {
		"class": "RPG::CommonEvent",
		"id": 18,
		"name": "Berry tree",
		"trigger": 0,
		"switch_id": 1,
		"list":
		[
			Events.command(111, [12, "<module>::Berries.here?(@event_id)"]),
			Events.command(355, ["gv[26] = <module>::Berries.get_stage(@event_id)"]),
			Events.command(0)
		]
	}
	var plants := {
		"class": "RPG::CommonEvent",
		"id": 19,
		"name": "Plant",
		"trigger": 0,
		"switch_id": 1,
		"list":
		[
			Events.command(355, ["x = 1"]),
			Events.command(655, ["<module>::Berries.plant(@event_id, 155)"]),
			Events.command(0)
		]
	}
	var checks := {
		"class": "RPG::CommonEvent",
		"id": 20,
		"name": "Check",
		"trigger": 0,
		"switch_id": 1,
		"list": [Events.command(111, [12, "<module>::Berries.here?(@event_id)"]), Events.command(0)]
	}
	var heals := {
		"class": "RPG::CommonEvent",
		"id": 3,
		"name": "Heal",
		"trigger": 0,
		"switch_id": 1,
		"list": [Events.command(355, ["heal"]), Events.command(0)]
	}
	var file := FileAccess.open(_data + "CommonEvents.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of([null, heals, tends, plants, checks]))
	file.close()
	var reader := StudioEvents.new(_data)
	assert_array(reader.berry_commons()).is_equal([18, 19, 20])
	var tree := Events.event([Events.page([Events.command(117, [18])])], "Tree")
	var other := Events.event(
		[Events.page([Events.command(117, [3])]), Events.page([Events.command(101, ["Hi"])])],
		"Healer"
	)
	var built: Array[WgEvent] = [reader.build_event(tree, 16), reader.build_event(other, 16)]
	(
		assert_array(built.map(func(event: WgEvent) -> bool: return event.invisible_blocker))
		. is_equal([true, false])
	)
	for event in built:
		event.free()


func test_the_mystery_gifts_character_is_copied_if_the_project_has_it() -> void:
	_importer._events_reader().sheets_folder = _world.sandbox.root + "graphics/game_characters"
	_world.sandbox.write("graphics/characters/gift_char.png", "sheet")
	var none: Array[String] = []
	assert_array(_importer.media.write_sheets(_importer._events_reader(), [], none)).is_equal(
		[_world.sandbox.root + "graphics/game_characters/gift_char.png"]
	)
	assert_array(_importer.media.problems).is_empty()


func test_studio_s_characters_shadow_is_copied_if_the_project_has_it() -> void:
	_importer._events_reader().sheets_folder = _world.sandbox.root + "graphics/game_characters"
	var none: Array[String] = []
	assert_array(_importer.media.write_sheets(_importer._events_reader(), [], none)).is_empty()
	_world.sandbox.write("graphics/characters/0 ombre translucide.png", "shadow")
	assert_array(_importer.media.write_sheets(_importer._events_reader(), [], none)).is_equal(
		[_world.sandbox.root + "graphics/game_characters/0 ombre translucide.png"]
	)
	assert_array(_importer.media.problems).is_empty()
	# The movement config names it, shown while switch 2 is on.
	_importer.config_folder = _world.sandbox.root + "config"
	_importer.write_movement()
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/movement.json")
	)
	(
		assert_array(
			[
				written["shadow"],
				written["shadow_flag"],
				written["shadow_grid"],
				written["shadow_drop"]
			]
		)
		. is_equal(
			[
				"res://graphics/characters/0 ombre translucide.png",
				"switch_2",
				{"x": 4.0, "y": 4.0},
				1.0
			]
		)
	)


func test_a_map_s_events_are_written_in_its_scene_their_sheets_and_common_events_too() -> void:
	_world.draw_picture(
		_world.sandbox.root + "graphics/characters/npc.png",
		4,
		4,
		func(_x: int, _y: int) -> Color: return Color.GREEN
	)
	_world.sandbox.write_json(
		"Data/Studio/items/potion.json", {"klass": "Item", "id": 17, "dbSymbol": "potion"}
	)
	var has_potion := Events.command(111, [8, 17])
	var talker := Events.event(
		[
			Events.page(
				[Events.command(101, ["Hi"]), Events.command(401, ["there"]), has_potion],
				{"graphic": "npc"}
			)
		],
		"Talker"
	)
	talker["x"] = 2
	talker["y"] = 1
	var door := Events.event(
		[
			Events.page(
				[Events.transfer(2, Vector2i(3, 1), 2), Events.command(129, [1, 0, 0])],
				{"trigger": 1}
			)
		],
		"Door"
	)
	door["id"] = 2
	var file := FileAccess.open(_data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: talker, 2: door}}))
	file.close()
	var common := {
		"class": "RPG::CommonEvent",
		"id": 3,
		"name": "Heal",
		"trigger": 2,
		"switch_id": 9,
		"list": [Events.command(121, [1, 1, 0]), Events.command(0)]
	}
	file = FileAccess.open(_data + "CommonEvents.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of([null, common]))
	file.close()
	_importer.common_events_folder = _world.sandbox.root + "common_events"
	_importer._events_reader().sheets_folder = _world.sandbox.root + "graphics/game_characters"
	assert_array(_importer.write_sheets(["map001"])).is_equal(
		[_world.sandbox.root + "graphics/game_characters/npc.png"]
	)
	var map := _world.import_map()
	var events := map.get_node("Entities").get_children().filter(
		func(child: Node) -> bool: return child is WgEvent
	)
	(
		assert_array(events.map(func(event: WgEvent) -> String: return String(event.name)))
		. is_equal(["Event1", "Event2"])
	)
	var first: WgEvent = events[0]
	assert_that(first.position).is_equal(Vector2(40, 24))
	assert_object(first.pages[0].sheet).is_not_null()
	var script_name := func(made: WgEventCommand) -> String:
		return (made.get_script() as Script).get_global_name()
	assert_array(first.pages[0].commands.map(script_name)).is_equal(
		["WgEventSay", "WgEventIf", "WgEventBlockEnd"]
	)
	assert_str((first.pages[0].commands[0] as WgEventSay).text).is_equal("Hi\nthere")
	assert_str((first.pages[0].commands[1] as WgEventIf).item).is_equal("potion")
	assert_str(String((events[1] as WgEvent).pages[0].commands[0].get(&"map"))).is_equal("map002")
	assert_int(_importer.write_common_events()).is_equal(1)
	var written := load(_world.sandbox.root + "common_events/3.tres") as WgCommonEvent
	assert_array([written.trigger, written.switch, written.commands.size()]).is_equal(
		[WgCommonEvent.Trigger.PARALLEL, &"switch_9", 2]
	)
	var counts := _importer.write_event_report(["map001", "map002"])
	assert_array([counts["events"], counts["commands"], counts["raw"]]).is_equal([2, 6, 1])
	(
		assert_array(
			FileAccess.get_file_as_string(_world.sandbox.root + "maps/events.txt").split("\n")
		)
		. is_equal(
			[
				"Studio events, as the importer writes them.",
				"2 events on 2 maps, 6 commands.",
				"What the engine does not run yet, by count:",
				"  1 Change Party Member",
				"",
			]
		)
	)


func test_what_the_events_reader_meets_is_the_importer_s_problem() -> void:
	_importer._events_reader().problems.append("a script not taken")
	assert_array(_importer.problems).contains(["a script not taken"])


func test_a_map_and_its_common_events_imported_twice_are_the_same_files() -> void:
	var talker := Events.event(
		[Events.page([Events.command(101, ["Hi"]), Events.command(111, [8, 17])])], "Talker"
	)
	var file := FileAccess.open(_data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: talker}}))
	file.close()
	var common := {
		"class": "RPG::CommonEvent",
		"id": 3,
		"trigger": 0,
		"list": [Events.command(121, [1, 1, 0]), Events.command(101, ["Healed"])]
	}
	file = FileAccess.open(_data + "CommonEvents.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of([null, common]))
	file.close()
	_importer.common_events_folder = _world.sandbox.root + "common_events"
	var paths: Array[String] = [
		_world.sandbox.root + "maps/map001.tscn", _world.sandbox.root + "common_events/3.tres"
	]
	var texts: Array[String] = []
	for _time in 2:
		_world.import_map()
		_importer.write_common_events()
		for path in paths:
			texts.append(FileAccess.get_file_as_string(path))
	assert_str(texts[2]).is_equal(texts[0])
	assert_str(texts[3]).is_equal(texts[1])
	# Each built-in resource named after where it sits, in hex digits only.
	var named := RegEx.create_from_string('sub_resource type="[^"]+" id="([^"]+)"')
	var hex := RegEx.create_from_string("^Resource_[0-9a-f]{8}$")
	var names := named.search_all(texts[0]).map(
		func(found: RegExMatch) -> String: return found.get_string(1)
	)
	assert_bool(names.is_empty()).is_false()
	(
		assert_array(names.filter(func(name: String) -> bool: return hex.search(name) == null))
		. is_empty()
	)


func test_the_pictures_messages_show_are_copied_once_where_the_box_finds_them() -> void:
	_world.sandbox.write("graphics/battlers/Steven_SMA.png", "x")
	# A message's picture is its PNG, even beside a GIF a picture shown takes.
	_world.sandbox.write("graphics/pictures/face.gif", "gif")
	_world.sandbox.write("graphics/pictures/face.png", "png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/")
	var shown := ["battlers/steven_sma", "pictures/face", "battlers/lost"]
	(
		assert_array(_importer.media.write_message_pictures(shown))
		. is_equal(
			[
				_world.sandbox.root + "game/battlers/steven_sma.png",
				_world.sandbox.root + "game/pictures/face.png",
			]
		)
	)
	(
		assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "game/pictures/face.png"))
		. is_equal("png")
	)
	assert_bool(_importer.problems.has("no picture graphics/battlers/lost.png")).is_true()
	assert_array(_importer.media.write_message_pictures(shown)).is_empty()
	# The messages they come from: the events' own.
	assert_object(_importer.messages).is_same(_importer._events_reader().messages)


func test_the_pictures_and_sounds_events_use_are_copied_once() -> void:
	for file: String in [
		"graphics/pictures/Intro.png",
		"graphics/pictures/Spin.GIF",
		"graphics/pictures/spin.png",
		"graphics/transitions/swirl.png",
		"graphics/transitions/swirl.gif",
		"graphics/battlebacks/back_forest.png",
		"audio/se/door.ogg",
		"audio/bgm/Town.ogg",
		"audio/me/Old.mid"
	]:
		_world.sandbox.write(file, "x")
	var shows := (
		Events
		. event(
			[
				(
					Events
					. page(
						[
							Events.command(231, [1, "intro", 0, 0, 0, 0, 100, 100, 255, 0]),
							Events.command(222, ["swirl"]),
							Events.command(204, [2, "back_forest"]),
							Events.command(231, [2, "lost", 0, 0, 0, 0, 100, 100, 255, 0]),
							Events.command(231, [3, "spin", 0, 0, 0, 0, 100, 100, 255, 0]),
							Events.command(250, [{"name": "door"}]),
							Events.command(241, [{"name": "Town"}]),
							Events.command(249, [{"name": "Old"}]),
						]
					)
				)
			]
		)
	)
	var file := FileAccess.open(_data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: shows}}))
	file.close()
	_importer.audio_folder = _world.sandbox.root + "game_audio"
	_importer._events_reader().pictures_folder = _world.sandbox.root + "game_pictures"
	_importer._events_reader().transitions_folder = _world.sandbox.root + "game_transitions"
	_importer._events_reader().battlebacks_folder = _world.sandbox.root + "game_battlebacks"
	var written := _importer.write_media(["map001"])
	written.sort()
	(
		assert_array(written)
		. is_equal(
			[
				_world.sandbox.root + "game_audio/effects/door.ogg",
				_world.sandbox.root + "game_audio/music/Town.ogg",
				_world.sandbox.root + "game_battlebacks/back_forest.png",
				_world.sandbox.root + "game_pictures/intro.png",
				_world.sandbox.root + "game_pictures/spin.gif",
				_world.sandbox.root + "game_transitions/swirl.png",
			]
		)
	)
	assert_bool(_importer.problems.has("no picture graphics/pictures/lost.png")).is_true()
	assert_array(_importer.write_media(["map001"])).is_empty()


func test_the_musics_and_battle_backgrounds_scripts_name_are_copied_a_cut_name_whole() -> void:
	for file: String in [
		"audio/bgm/spotted - tough guy.ogg",
		"audio/bgm/xy_trainer_battle.ogg",
		"graphics/battlebacks/back_ice.png"
	]:
		_world.sandbox.write(file, "x")
	var shows := (
		Events
		. event(
			[
				(
					Events
					. page(
						[
							Events.command(
								355, ["trainer_eye_sequence('Hey!', eye_bgm: 'Spotted - Tough "]
							),
							Events.command(655, ["Guy.ogg')"]),
							Events.command(355, ["trainer_eye_sequence('Hey!', eye_bgm: 13)"]),
							Events.command(355, ["bi.battle_bgm = 'xy_trainer_battle'"]),
							Events.command(355, ["$game_temp.battleback_name = 'back_ice'"]),
						]
					)
				)
			]
		)
	)
	var file := FileAccess.open(_data + "Map001.rxdata", FileAccess.WRITE)
	file.store_buffer(Writer.bytes_of({"class": "RPG::Map", "events": {1: shows}}))
	file.close()
	_importer.audio_folder = _world.sandbox.root + "game_audio"
	_importer._events_reader().battlebacks_folder = _world.sandbox.root + "game_battlebacks"
	var written := _importer.write_media(["map001"])
	written.sort()
	(
		assert_array(written)
		. is_equal(
			[
				_world.sandbox.root + "game_audio/music/spotted - tough guy.ogg",
				_world.sandbox.root + "game_audio/music/xy_trainer_battle.ogg",
				_world.sandbox.root + "game_battlebacks/back_ice.png",
			]
		)
	)


func test_a_map_s_wild_groups_are_its_zone_s_but_those_of_another_map() -> void:
	_world.sandbox.write_json(
		"Data/Studio/zones/zone_0.json",
		{
			"klass": "Zone",
			"id": 0,
			"dbSymbol": "snowfield",
			"maps": [1, 2],
			"wildGroups": ["group_9", "group_4", "group_2", "group_5", "group_6"]
		}
	)
	for group: Array in [
		["group_9", []],
		["group_4", [{"type": "mapId", "value": 2, "relationWithPreviousCondition": "AND"}]],
		[
			"group_2",
			[
				{"type": "enabledSwitch", "value": 11, "relationWithPreviousCondition": "AND"},
				{"type": "mapId", "value": 1, "relationWithPreviousCondition": "AND"}
			]
		],
		# Map 2 and switch 11, or map 1: on both, not on map 7.
		[
			"group_5",
			[
				{"type": "mapId", "value": 2, "relationWithPreviousCondition": "AND"},
				{"type": "enabledSwitch", "value": 11, "relationWithPreviousCondition": "AND"},
				{"type": "mapId", "value": 1, "relationWithPreviousCondition": "OR"}
			]
		],
		# Map 2 or 7, and switch 3: on map 2 only.
		[
			"group_6",
			[
				{"type": "mapId", "value": 2, "relationWithPreviousCondition": "AND"},
				{"type": "mapId", "value": 7, "relationWithPreviousCondition": "OR"},
				{"type": "enabledSwitch", "value": 3, "relationWithPreviousCondition": "AND"}
			]
		]
	]:
		_world.sandbox.write_json(
			"Data/Studio/groups/%s.json" % group[0],
			{
				"klass": "Group",
				"dbSymbol": group[0],
				"systemTag": "Grass",
				"customConditions": group[1],
				"encounters": []
			}
		)
	_world.sandbox.write_json(
		"Data/Studio/maps/map001.json",
		{
			"klass": "Map",
			"id": 1,
			"dbSymbol": "map001",
			"tiledFilename": "001 Test",
			"stepsAverage": 25
		}
	)
	var map := _world.import_map()
	var wild := map.get_node("Encounters") as WgEncounters
	assert_array([wild.steps, wild.table_ids]).is_equal([25, [&"group_9", &"group_2", &"group_5"]])
	var other := _importer.records.encounters_of(2, 30)
	assert_array([other.table_ids, _importer.records.encounters_of(7, 30)]).is_equal(
		[[&"group_9", &"group_4", &"group_5", &"group_6"], null]
	)
	other.free()


func test_the_tags_name_the_battle_s_place_as_the_reference_s_locations() -> void:
	_world.import_map()
	var tags := Maps._tags(_importer.tile_set())
	var places: Array = [389, 390, 388, 407, 399, 386, 421, 398, 391, 397, 385, 405, 387, 445].map(
		func(tag: int) -> String: return Maps._tag_data(tags, tag).get_custom_data("battle_place")
	)
	(
		assert_array(places)
		. is_equal(
			[
				"grass",
				"grass",
				"grass",
				"snow",
				"shallow_water",
				"shallow_water",
				"shallow_water",
				"desert",
				"cave",
				"cave",
				"icy_cave",
				"water",
				"water",
				"water",
			]
		)
	)
	# A tag naming none leaves it to the tile below.
	assert_str(Maps._tag_data(tags, 431).get_custom_data("battle_place")).is_empty()


func test_the_maps_words_written_after_some_maps_keep_the_others() -> void:
	var path := _world.sandbox.root + "maps/dialogs.csv"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var old := FileAccess.open(path, FileAccess.WRITE)
	old.store_csv_line(PackedStringArray(["keys", "en", "fr"]))
	old.store_csv_line(PackedStringArray(["dialogs.9.1", "Elsewhere", "Ailleurs"]))
	old.close()
	assert_str(_importer.write_translations(true)).is_equal(path)
	assert_str(FileAccess.get_file_as_string(path)).contains("dialogs.9.1")
	_importer.write_translations()
	assert_str(FileAccess.get_file_as_string(path)).not_contains("dialogs.9.1")


func test_the_sheets_of_the_project_s_actors_are_copied_for_the_line() -> void:
	_importer._events_reader().sheets_folder = _world.sandbox.root + "graphics/game_characters"
	var file := FileAccess.open(_importer.data_folder.path_join("Actors.rxdata"), FileAccess.WRITE)
	(
		file
		. store_buffer(
			(
				Writer
				. bytes_of(
					[
						null,
						{"class": "RPG::Actor", "id": 1, "character_name": ""},
						{"class": "RPG::Actor", "id": 2, "character_name": "rival"},
						{"class": "RPG::Actor", "id": 3, "character_name": "missing"},
					]
				)
			)
		)
	)
	file.close()
	_world.sandbox.write("graphics/characters/rival.png", "rival")
	var none: Array[String] = []
	assert_array(_importer.media.write_sheets(_importer._events_reader(), [], none)).is_equal(
		[_world.sandbox.root + "graphics/game_characters/rival.png"]
	)
	assert_array(_importer.media.problems).is_empty()
