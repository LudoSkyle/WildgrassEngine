extends GdUnitTestSuite

# The Hall of Fame's record (feature 48): each victory registered with a
# copy of the team, the play time, the day and the trainer; saved.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
var _fame: WgHallOfFameService
var _logged: Array[String] = []
var _warned: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_fame = _world.services.hall_of_fame
	_fame.now = func() -> int: return 1_766_400_000
	_world.trainer.boy_id = 123_456_789
	_logged.clear()
	_warned.clear()
	_world.logger.logged.connect(_on_logged)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _on_logged(level: int, _channel: StringName, message: String) -> void:
	_logged.append(message)
	if level == WgLogService.Level.WARN:
		_warned.append(message)


## A party of a Flamon called Blaze at level 50, an egg and an Aquamon.
func _party() -> Array[WgPokemon]:
	var blaze := _world.make(&"flamon", [&"tackle"], 50)
	blaze.nickname = "Blaze"
	var egg := _world.make(&"plainmon", [&"tackle"], 1)
	egg.steps_left = 100
	var aquamon := _world.make(&"aquamon", [&"tackle"], 30)
	var members: Array[WgPokemon] = [blaze, egg, aquamon]
	_world.add_party(members)
	return members


func test_a_victory_keeps_a_copy_of_the_team_eggs_too_the_play_time_the_day_and_the_trainer(
) -> void:
	var members := _party()
	_world.clock.advance(3_930.7)
	var told: Array[WgHallOfFameEntry] = []
	_fame.registered.connect(func(entry: WgHallOfFameEntry) -> void: told.append(entry))
	var entry := _fame.register()
	assert_str(str(entry.mode)).is_equal("league")
	(
		assert_array(entry.team.map(func(p: WgPokemon) -> String: return p.display_name()))
		. is_equal(["Blaze", members[1].display_name(), "Aquamon"])
	)
	assert_bool(entry.team[1].is_egg()).is_true()
	assert_int(entry.seconds).is_equal(3930)
	assert_int(entry.date).is_equal(1_766_400_000)
	assert_str(entry.trainer_name).is_equal("Red")
	assert_int(entry.trainer_id).is_equal(_world.trainer.shown_id())
	assert_bool(entry.girl).is_false()
	assert_array(told).is_equal([entry])
	assert_object(_fame.last()).is_same(entry)
	# A copy: the party changing later leaves it as it was.
	members[0].level = 60
	members[0].nickname = "Ember"
	assert_bool(entry.team[0] == members[0]).is_false()
	assert_int(entry.team[0].level).is_equal(50)
	assert_str(entry.team[0].display_name()).is_equal("Blaze")
	assert_object(entry.team[0].form_data()).is_not_null()


func test_each_victory_is_kept_after_the_others_and_counted_by_how_it_was_won() -> void:
	_party()
	assert_object(_fame.last()).is_null()
	assert_int(_fame.count()).is_equal(0)
	var first := _fame.register()
	_world.trainer.girl = true
	var second := _fame.register(&"title_defense")
	var third := _fame.register(&"title_defense")
	assert_array(_fame.entries).is_equal([first, second, third])
	assert_bool(second.girl).is_true()
	assert_int(_fame.count()).is_equal(3)
	assert_int(_fame.count(&"league")).is_equal(1)
	assert_int(_fame.count(&"title_defense")).is_equal(2)
	assert_object(_fame.last()).is_same(third)


func test_an_empty_party_registers_an_empty_team() -> void:
	var entry := _fame.register()
	assert_array(entry.team).is_empty()
	assert_int(_fame.count()).is_equal(1)


func test_its_victories_are_saved_a_new_game_has_none() -> void:
	_party()
	_world.clock.advance(65.0)
	_world.trainer.girl = true
	_world.trainer.name = "Leaf"
	_fame.register()
	_fame.register(&"title_defense")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_fame.state()))
	_fame.reset()
	assert_array(_fame.entries).is_empty()
	# Another game's victory before it is loaded goes.
	_fame.register()
	_fame.restore(saved)
	assert_int(_fame.entries.size()).is_equal(2)
	var entry := _fame.entries[0]
	assert_str(str(entry.mode)).is_equal("league")
	assert_str(str(_fame.entries[1].mode)).is_equal("title_defense")
	assert_int(entry.seconds).is_equal(65)
	assert_int(entry.date).is_equal(1_766_400_000)
	assert_str(entry.trainer_name).is_equal("Leaf")
	assert_int(entry.trainer_id).is_equal(_world.trainer.shown_id())
	assert_bool(entry.girl).is_true()
	assert_int(entry.team.size()).is_equal(3)
	assert_str(entry.team[0].display_name()).is_equal("Blaze")
	assert_int(entry.team[0].level).is_equal(50)
	assert_bool(entry.team[1].is_egg()).is_true()
	assert_object(entry.team[2].form_data()).is_not_null()


func test_a_saved_pokemon_whose_species_left_the_game_is_kept_and_logged() -> void:
	var saved := {
		"entries":
		[
			{"mode": "league", "team": [{"species": "gonemon", "level": 9}, 7]},
			"not an entry",
		]
	}
	_fame.restore(saved)
	assert_int(_fame.entries.size()).is_equal(1)
	assert_int(_fame.entries[0].team.size()).is_equal(1)
	assert_str(str(_fame.entries[0].team[0].species)).is_equal("gonemon")
	assert_bool(_warned.any(func(line: String) -> bool: return line.contains("gonemon"))).is_true()


func test_entering_registers_then_shows_it_until_it_closes() -> void:
	_world.screens.register(
		&"hall_of_fame", "res://addons/wildgrass/hall_of_fame/hall_of_fame_screen.tscn"
	)
	_party()
	var done := [false]
	var entering := func() -> void:
		await _fame.enter(&"title_defense", &"victory_road", false)
		done[0] = true
	entering.call()
	var screen := _world.screens.top() as WgHallOfFameScreen
	assert_object(screen).is_not_null()
	assert_object(screen.entry).is_same(_fame.last())
	assert_str(str(screen.entry.mode)).is_equal("title_defense")
	assert_bool(done[0]).is_false()
	screen.close()
	await get_tree().process_frame
	assert_bool(done[0]).is_true()


func test_without_screens_entering_registers_all_the_same_logged() -> void:
	_party()
	_fame.screens = null
	await _fame.enter()
	assert_int(_fame.count()).is_equal(1)
	(
		assert_bool(_logged.any(func(line: String) -> bool: return line.contains("no screens")))
		. is_true()
	)


func test_the_engine_holds_it_saves_it_and_knows_its_screen() -> void:
	assert_object(_world.services.hall_of_fame).is_not_null()
	assert_bool(_world.screens.scene_path(&"hall_of_fame").is_empty()).is_false()
	assert_bool(_world.save.has_part(&"hall_of_fame")).is_true()
