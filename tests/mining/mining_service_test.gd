extends GdUnitTestSuite

# The mining game's service: its walls as a script asks them, a game played
# to its music and back, the record and the modes kept with the game.

const World := preload("res://tests/support/walking_world.gd")
const ScreenTest := preload("res://tests/mining/mining_screen_test.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_a_wall_is_made_as_asked_a_number_its_items_or_drawn() -> void:
	var mining := _world.services.mining
	for seed_value in 4:
		mining.random.seed = seed_value
		assert_int(mining.make_grid().items.size()).is_between(2, 5)
	assert_int(mining.make_grid(4).items.size()).is_equal(4)
	var asked := mining.make_grid([&"red_shard", "fire_stone", &"flame_plate"])
	var ids: Array = asked.items.map(func(piece: WgMiningPiece) -> String: return str(piece.id))
	ids.sort()
	assert_array(ids).is_equal(["fire_stone", "flame_plate", "red_shard"])
	# The hard mode's layers: 4, 3 and 6 only.
	mining.hard_mode = true
	var hard := mining.make_grid()
	for layer in hard.layers:
		assert_array([4, 3, 6]).contains([layer])


func test_a_game_played_fades_the_music_opens_the_screen_and_brings_it_back() -> void:
	var sounds := ScreenTest.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var mining := _world.services.mining
	mining.audio = sounds
	mining.first_time = false
	var done := [false]
	var playing := func() -> void:
		await mining.play([&"fire_stone", &"star_piece"], &"cave")
		done[0] = true
	playing.call()
	var screen := _world.screens.top() as WgMiningScreen
	assert_object(screen).is_not_null()
	assert_array(sounds.played.slice(0, 3)).is_equal([&"memorize", &"fade", &"music cave"])
	assert_int(screen.grid.items.size()).is_equal(2)
	assert_bool(done[0]).is_false()
	screen.close()
	assert_bool(done[0]).is_true()
	assert_array(sounds.played.slice(-1)).is_equal([&"restore"])


func test_the_record_and_the_modes_are_kept_with_the_game_a_new_game_none() -> void:
	var mining := _world.services.mining
	mining.first_time = false
	mining.dynamite_unlocked = true
	mining.hard_mode = true
	mining.launched = 5
	mining.won = 3
	mining.lost = 1
	mining.items_dug = 9
	mining.hits[&"pickaxe"] = 40
	mining.hits[&"mace"] = 12
	var saved := JSON.parse_string(JSON.stringify(mining.state())) as Dictionary
	mining.reset()
	assert_bool(mining.first_time).is_true()
	assert_bool(mining.dynamite_unlocked).is_false()
	assert_int(mining.launched).is_equal(0)
	assert_dict(mining.hits).is_empty()
	mining.restore(saved)
	assert_bool(mining.first_time).is_false()
	assert_bool(mining.dynamite_unlocked).is_true()
	assert_bool(mining.hard_mode).is_true()
	assert_array([mining.launched, mining.won, mining.lost, mining.items_dug]).is_equal(
		[5, 3, 1, 9]
	)
	assert_int(mining.hits[&"pickaxe"]).is_equal(40)
	assert_int(mining.hits[&"mace"]).is_equal(12)
	assert_array(_world.save.part_names()).contains([&"mining"])
