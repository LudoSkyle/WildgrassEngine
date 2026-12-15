extends GdUnitTestSuite

# The game saving itself (feature 9): at each change of map, the game's
# setting and the player's option on, quietly into the game's slot once the
# player is free; never in a battle, where saving is off, or before the
# player saved once.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _world: World
var _quiet: Array[int] = []
var _loud: Array[int] = []


func before_test() -> void:
	_world = World.new(self)
	_quiet = []
	_loud = []
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["town", "cave"]:
		var map := build.map(&"", Vector2i(4, 4))
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		build.save(id, map)
	var west := build.map(&"", Vector2i(4, 4))
	MapBuilder.spawn(west, "Spawn", Vector2(8, 8))
	MapBuilder.link(west, WgMapLink.Side.EAST, &"east")
	build.save("west", west)
	var east := build.map(&"", Vector2i(4, 4))
	MapBuilder.link(east, WgMapLink.Side.WEST, &"west")
	build.save("east", east)
	_world.maps.traveller = Node2D.new()
	_world.save.written_quietly.connect(func(slot: int) -> void: _quiet.append(slot))
	_world.save.written.connect(func(slot: int) -> void: _loud.append(slot))


func after_test() -> void:
	if _world.maps.traveller.get_parent() == null:
		_world.maps.traveller.free()
	_world.root.free()
	_world.cleanup()


func _autosave() -> WgAutosave:
	return _world.services.autosave


## The game autosaves, the player's option `on`, saved once in slot 1 on the
## town.
func _set_up(on := true) -> void:
	(_world.config.get_config(&"save") as WgSaveConfig).autosave = true
	_world.options.add_autosave_option(true)
	_world.options.set_value(&"autosave", on)
	await _world.maps.go_to(&"town", &"Spawn")
	_world.save.write(1)
	_loud.clear()


## A step of the autosave, its quiet write waited for.
func _advance() -> void:
	_autosave().advance()
	_world.save.finish_writing()


func _mudkip() -> WgPokemon:
	if not _world.species.has(&"mudkip"):
		var species := WgSpecies.new()
		species.id = &"mudkip"
		var form := WgSpeciesForm.new()
		form.abilities.assign([&"torrent"])
		species.forms.append(form)
		_world.species.register(species)
	return _world.pokemon.make(&"mudkip", 5)


## A part of the game's own whose state is its live data, heavy enough for
## the thread to be still at work when the test goes on.
func _add_heavy_part() -> Dictionary:
	var live := {"mark": "before", "rows": range(200_000)}
	_world.save.add_part(
		&"heavy",
		func() -> Dictionary: return live,
		func(_s: Dictionary) -> void: pass,
		func() -> void: pass
	)
	return live


func _saved_mark() -> String:
	var game: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	return str(game["parts"]["heavy"]["mark"])


func _saved_party() -> int:
	var game: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	return (game["parts"]["party"]["pokemon"] as Array).size()


func _saved_map() -> String:
	var game: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	return str(game["parts"]["map"]["map"])


func test_a_warp_writes_the_game_s_slot_quietly() -> void:
	await _set_up()
	await _world.maps.go_to(&"cave", &"Spawn")
	assert_bool(_autosave().waiting).is_true()
	_advance()
	assert_array([_quiet, _loud]).is_equal([[1], []])
	assert_str(_saved_map()).is_equal("cave")
	assert_bool(_autosave().waiting).is_false()
	# Once only.
	_advance()
	assert_array(_quiet).is_equal([1])


func test_a_crossing_writes_it_too() -> void:
	await _set_up()
	await _world.maps.go_to(&"west", &"Spawn")
	_advance()
	_quiet.clear()
	_world.maps.traveller.global_position = Vector2(72, 8)
	assert_bool(_world.maps.cross()).is_true()
	while _world.maps.is_loading_neighbours:
		await _world.maps.neighbours_loaded
	_advance()
	assert_array(_quiet).is_equal([1])
	assert_str(_saved_map()).is_equal("east")


func test_a_reload_a_load_and_a_new_game_s_first_map_are_no_change() -> void:
	await _set_up()
	await _world.maps.reload(&"")
	assert_bool(_autosave().waiting).is_false()
	# Slot 2 holds the cave, written by the player, the option off meanwhile.
	_world.options.set_value(&"autosave", false)
	await _world.maps.go_to(&"cave", &"Spawn")
	_world.save.write(2)
	await _world.maps.go_to(&"town", &"Spawn")
	_world.options.set_value(&"autosave", true)
	# Loaded on the cave, from the town: its own warp.
	assert_bool(await _world.save.load_game(2)).is_true()
	assert_str(_world.maps.current_id).is_equal("cave")
	assert_bool(_autosave().waiting).is_false()
	# A new game in slot 1, its file another game's: its first map is no
	# change, and its next ones write nothing until the player saves it.
	_world.save.new_game(1)
	await _world.maps.go_to(&"town", &"Spawn")
	assert_bool(_autosave().waiting).is_false()
	await _world.maps.go_to(&"cave", &"Spawn")
	_advance()
	assert_array(_quiet).is_empty()
	assert_str(_saved_map()).is_equal("town")
	_world.save.write(1)
	await _world.maps.go_to(&"town", &"Spawn")
	_advance()
	assert_array(_quiet).is_equal([1])
	# Back at the title (the maps dropped), a game's first map.
	_quiet.clear()
	_world.maps.clear()
	await _world.maps.go_to(&"cave", &"Spawn")
	assert_bool(_autosave().waiting).is_false()
	assert_array(_quiet).is_empty()
	# A new game never saved, then slot 2 loaded: in its file, it autosaves.
	_world.save.new_game(1)
	assert_bool(await _world.save.load_game(2)).is_true()
	await _world.maps.go_to(&"town", &"Spawn")
	_advance()
	assert_array(_quiet).is_equal([2])


func test_the_save_waits_for_the_player_to_be_free_and_writes_once() -> void:
	await _set_up()
	_world.screens.set_scene(&"battle", _world.sandbox.scene("plain.tscn", WgScreen))
	var battle := _world.screens.open(&"battle", {})
	await _world.maps.go_to(&"cave", &"Spawn")
	await _world.maps.go_to(&"town", &"Spawn")
	_advance()
	assert_array(_quiet).is_empty()
	battle.close()
	# A main list running: still waiting.
	_world.events.main.setup([] as Array[WgEventCommand], null)
	_advance()
	assert_array(_quiet).is_empty()
	_world.events.main.advance(0.0)
	_advance()
	assert_array(_quiet).is_equal([1])
	assert_str(_saved_map()).is_equal("town")


func test_nothing_is_written_where_saving_is_off_in_a_battle_or_before_a_first_save() -> void:
	await _set_up()
	_world.story.set_flag(&"save_disabled")
	await _world.maps.go_to(&"cave", &"Spawn")
	_advance()
	_world.story.clear_flag(&"save_disabled")
	# A game's own refusal (a battle with no screen).
	_world.save.refused_now = func() -> bool: return true
	await _world.maps.go_to(&"town", &"Spawn")
	_advance()
	_world.save.refused_now = func() -> bool: return false
	assert_array(_quiet).is_empty()
	assert_array(_world.logged.filter(func(line: String) -> bool: return "save" in line)).is_empty()
	# A slot never written: no file made.
	_world.save.erase(1)
	await _world.maps.go_to(&"cave", &"Spawn")
	_advance()
	assert_bool(_world.save.has(1)).is_false()
	_world.save.slot = 0
	await _world.maps.go_to(&"town", &"Spawn")
	_advance()
	assert_array(_quiet).is_empty()
	assert_bool(_world.save.has(0) or _world.save.has(1)).is_false()


func test_off_by_the_player_or_by_the_game_nothing_is_written() -> void:
	await _set_up(false)
	await _world.maps.go_to(&"cave", &"Spawn")
	_advance()
	assert_array(_quiet).is_empty()
	_world.options.set_value(&"autosave", true)
	(_world.config.get_config(&"save") as WgSaveConfig).autosave = false
	await _world.maps.go_to(&"town", &"Spawn")
	_advance()
	assert_array(_quiet).is_empty()


func test_the_option_is_added_only_when_the_game_autosaves_last_off_at_first() -> void:
	_world.options.add_autosave_option(false)
	assert_bool(_world.options.has_option(&"autosave")).is_false()
	_world.options.add_autosave_option(true)
	assert_that(_world.options.value(&"autosave")).is_equal(false)
	assert_str(str(_world.options.shown().back())).is_equal("autosave")
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return "order" in line))
		. is_empty()
	)


func test_an_order_that_hides_the_option_is_warned() -> void:
	_world.options.config().order.erase("autosave")
	_world.options.add_autosave_option(true)
	assert_array(_world.logged).is_equal(
		["WARN the game autosaves, but the options' order hides the option"]
	)


func test_the_file_is_written_on_a_thread_from_a_copy_the_party_changed_meanwhile_not_in_it(
) -> void:
	_world.party.add(_mudkip())
	await _set_up()
	await _world.maps.go_to(&"cave", &"Spawn")
	_autosave().advance()
	assert_bool(_world.save.is_writing()).is_true()
	_world.party.add(_mudkip())
	assert_array(_quiet).is_empty()
	while _world.save.is_writing():
		await get_tree().process_frame
		_world.save.advance()
	assert_array(_quiet).is_equal([1])
	assert_int(_saved_party()).is_equal(1)
	assert_str(_saved_map()).is_equal("cave")
	# A part whose state is its own data: the thread reads a copy.
	var live := _add_heavy_part()
	assert_bool(_world.save.write_quietly(1)).is_true()
	live["mark"] = "after"
	_world.save.finish_writing()
	assert_str(_saved_mark()).is_equal("before")


func test_one_write_at_a_time_a_save_a_load_or_a_new_game_waits_for_the_quiet_one() -> void:
	await _set_up()
	var said: Array[String] = []
	_world.save.written_quietly.connect(func(_slot: int) -> void: said.append("quiet"))
	_world.save.written.connect(func(_slot: int) -> void: said.append("saved"))
	_world.save.new_game_started.connect(func(_slot: int) -> void: said.append("new"))
	assert_bool(_world.save.write_quietly(1)).is_true()
	assert_bool(_world.save.write(1)).is_true()
	assert_bool(_world.save.write_quietly(1)).is_true()
	assert_bool(_world.save.write_quietly(1)).is_true()
	_world.save.new_game(1)
	assert_array(said).is_equal(["quiet", "saved", "quiet", "quiet", "new"])
	assert_bool(_world.save.is_writing()).is_false()
	_world.save.write_quietly(1)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_bool(_world.save.is_writing()).is_false()
	_world.save.write_quietly(1)
	_world.save.reset()
	assert_bool(_world.save.is_writing()).is_false()
	# Erased while a heavy write runs: no file comes back after.
	_add_heavy_part()
	_world.save.write_quietly(1)
	assert_bool(_world.save.erase(1)).is_true()
	_world.save.finish_writing()
	assert_bool(_world.save.has(1)).is_false()


func test_a_write_cut_short_leaves_the_old_file_whole() -> void:
	await _set_up()
	var path := _world.save.path_of(1)
	# A crash in the middle of a write: half a file beside the old one.
	var half := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	half.store_string('{"format": 1, "parts": {"map"')
	half.close()
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_str(_world.maps.current_id).is_equal("town")
	# A file that cannot be made: the old one stays, the problem said.
	DirAccess.remove_absolute(path + ".tmp")
	DirAccess.make_dir_absolute(path + ".tmp")
	await _world.maps.go_to(&"cave", &"Spawn")
	_advance()
	DirAccess.remove_absolute(path + ".tmp")
	assert_array(_quiet).is_empty()
	assert_str(_saved_map()).is_equal("town")
	(
		assert_bool(_world.logged.any(func(line: String) -> bool: return "cannot write" in line))
		. is_true()
	)


func test_where_threads_cannot_run_the_quiet_write_is_made_at_once() -> void:
	await _set_up()
	_world.save.threaded = false
	await _world.maps.go_to(&"cave", &"Spawn")
	_autosave().advance()
	assert_bool(_world.save.is_writing()).is_false()
	assert_array(_quiet).is_equal([1])
	assert_str(_saved_map()).is_equal("cave")
