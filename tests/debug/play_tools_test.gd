extends GdUnitTestSuite

# The engine's tools to play a moment over (design 20): the story's flags
# and values, a battle to test, the party healed, a Pokémon given, and the
# key held to walk through walls.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")
const _PlayTools := preload("res://addons/wildgrass/debug/play_tools.gd")

var _world: World
var _play: _PlayTools
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_play = _world.debug_tools.play
	var build := MapBuilder.new(_world.sandbox)
	var town := build.map(&"", Vector2i(12, 12))
	MapBuilder.spawn(town, "Spawn", Vector2(40, 40))
	T.layer(town, T.tile_set(), {Vector2i(3, 2): T.WALL}, -1)
	build.save("town", town)
	_player = WgWalker.new()
	_player.walkers = _world.walkers
	_world.maps.traveller = _player


func after_test() -> void:
	_hold(false)
	if _player.get_parent() == null:
		_player.free()
	_world.encounters.forced = -1
	_world.root.free()
	_world.cleanup()


## Presses or releases the physical key `key` (Ctrl by default).
func _hold(pressed: bool, key := KEY_CTRL) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Runs what the tools asked once closed; the message said, written out.
func _said() -> String:
	_world.debug._run_pending()
	if _world.dialogue.box == null:
		return ""
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	var text := box.shown_text()
	_press("ui_accept")
	return text


func _labels(lines: Array) -> Array[String]:
	var found: Array[String] = []
	for line: Dictionary in lines:
		found.append(str(line["label"]))
	return found


func _species(id: StringName) -> void:
	var species := WgSpecies.new()
	species.id = id
	species.name = "Pichu"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"static"])
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)


func test_the_key_held_lets_the_traveller_alone_walk_anywhere() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	_player.set_process(false)
	_player.place_at(Vector2i(2, 2))
	var other := WgWalker.new()
	other.walkers = _world.walkers
	_world.maps.current.entities_node().add_child(other)
	other.set_process(false)
	other.place_at(Vector2i(4, 2))
	assert_bool(_player.can_step(Vector2i.RIGHT)).is_false()
	_hold(true)
	assert_bool(_play.is_held()).is_true()
	assert_bool(_player.can_step(Vector2i.RIGHT)).is_true()
	assert_bool(other.can_step(Vector2i.LEFT)).is_false()
	_hold(false)
	assert_bool(_player.can_step(Vector2i.RIGHT)).is_false()


func test_another_key_or_the_tools_off_walk_through_nothing() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	_player.set_process(false)
	_player.place_at(Vector2i(2, 2))
	_hold(true, KEY_SHIFT)
	assert_bool(_play.is_held()).is_false()
	assert_bool(_player.can_step(Vector2i.RIGHT)).is_false()
	_hold(false, KEY_SHIFT)
	_world.debug.config().walk_through_key = "Shift"
	_hold(true, KEY_SHIFT)
	assert_bool(_player.can_step(Vector2i.RIGHT)).is_true()
	_world.debug.config().enabled = "false"
	assert_bool(_play.is_held()).is_false()
	assert_bool(_player.can_step(Vector2i.RIGHT)).is_false()
	_hold(false, KEY_SHIFT)


func test_no_wild_pokemon_comes_out_while_the_key_is_held() -> void:
	var wild := {"species": &"pichu", "level": 3}
	assert_that(_world.hooks.filter(&"wild_encounter", wild)).is_equal(wild)
	_hold(true)
	assert_that(_world.hooks.filter(&"wild_encounter", wild)).is_equal({})
	_hold(false)
	assert_that(_world.hooks.filter(&"wild_encounter", wild)).is_equal(wild)


func test_the_story_page_turns_flags_on_and_off_and_keeps_one_turned_off() -> void:
	_world.story.set_flag(&"met_rival")
	_world.story.set_value(&"badges", 2)
	_world.story.set_value(&"name", "Alix")
	var lines := _play.story_lines()
	assert_array(_labels(lines)).is_equal(["met_rival: on", "badges: 2", "name: Alix"])
	assert_bool((lines[0]["action"] as Callable).call()).is_true()
	assert_bool(_world.story.has(&"met_rival")).is_false()
	lines = _play.story_lines()
	assert_array(_labels(lines).slice(0, 1)).is_equal(["met_rival: off"])
	(lines[0]["action"] as Callable).call()
	assert_bool(_world.story.has(&"met_rival")).is_true()
	assert_bool((lines[2]["action"] as Callable).call()).is_true()
	assert_that(_world.story.value(&"name")).is_equal("Alix")


func test_a_whole_value_is_asked_once_the_tools_close_cancelled_it_stays() -> void:
	_world.story.set_value(&"badges", 2)
	var asking: Callable = _play.story_lines()[0]["action"]
	assert_bool(asking.call()).is_false()
	assert_that(_world.story.value(&"badges")).is_equal(2)
	_world.debug._run_pending()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	assert_str(box.shown_text()).is_equal("badges?")
	assert_str((box.get_node("Number/Value") as Label).text).is_equal("2")
	_press("ui_up")
	_press("ui_accept")
	assert_that(_world.story.value(&"badges")).is_equal(3)
	asking.call()
	_world.debug._run_pending()
	box = _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	_press("ui_up")
	_press("ui_cancel")
	assert_that(_world.story.value(&"badges")).is_equal(3)


func test_a_value_below_zero_may_be_kept() -> void:
	_world.story.set_value(&"debt", -5)
	(_play.story_lines()[0]["action"] as Callable).call()
	_world.debug._run_pending()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	assert_str((box.get_node("Number/Value") as Label).text).is_equal("-5")
	_press("ui_accept")
	assert_that(_world.story.value(&"debt")).is_equal(-5)


func test_the_battle_page_lists_a_wild_battle_then_each_trainer() -> void:
	var joey := WgTrainer.new()
	joey.id = &"youngster_joey"
	_world.battles.trainers.register(joey)
	assert_array(_labels(_play.battle_lines())).is_equal(["A wild Pokémon here", "youngster_joey"])


func test_a_trainer_battle_starts_once_the_tools_close() -> void:
	assert_bool(_play.trainer_battle(&"nobody")).is_false()
	assert_array(_world.logged).is_empty()
	_world.debug._run_pending()
	await get_tree().process_frame
	assert_array(_world.logged).contains(
		["WARN no battle against trainer nobody: unknown, no Pokémon, or none able in the party"]
	)


func test_a_wild_battle_brings_out_a_pokemon_of_the_player_s_ground() -> void:
	_species(&"pichu")
	_world.party.add(_world.pokemon.make(&"pichu", 10))
	await _world.maps.go_to(&"town", &"Spawn")
	_player.set_process(false)
	var node := WgEncounters.new()
	var ground := WgEncounterTable.new()
	ground.id = &"ground"
	ground.terrain = WgEncounterTable.GROUND
	ground.pokemon.assign([{"species": &"pichu", "min_level": 3}])
	node.tables.append(ground)
	_world.maps.current.add_child(node)
	var met: Array[String] = []
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		met.append("%s %d" % [pokemon["species"], pokemon["level"]])
	assert_bool(_play.wild_here()).is_false()
	assert_array(met).is_empty()
	_world.debug._run_pending()
	await get_tree().process_frame
	assert_array(met).is_equal(["pichu 3"])


func test_a_wild_battle_where_none_lives_is_said() -> void:
	await _world.maps.go_to(&"town", &"Spawn")
	_player.set_process(false)
	assert_bool(_play.wild_here()).is_false()
	assert_str(_said()).is_equal("No wild Pokémon here.")


func test_heal_the_party_heals_and_says_it() -> void:
	_species(&"pichu")
	var pichu := _world.pokemon.make(&"pichu", 10)
	pichu.hp = 1
	_world.party.add(pichu)
	assert_bool(_play.heal()).is_false()
	assert_int(pichu.hp).is_equal(pichu.max_hp())
	assert_str(_said()).is_equal("The party was healed.")


func test_give_lists_each_species_and_gives_one_at_the_config_s_level() -> void:
	assert_array(_play.give_lines()).is_empty()
	_species(&"pichu")
	var lines := _play.give_lines()
	assert_array(_labels(lines)).is_equal(["Pichu"])
	_world.debug.config().give_level = 12
	assert_bool((lines[0]["action"] as Callable).call()).is_false()
	assert_int(_world.party.size()).is_equal(1)
	assert_that(_world.party.at(0).species).is_equal(&"pichu")
	assert_int(_world.party.at(0).level).is_equal(12)
	assert_str(_said()).is_equal("Pichu was given.")
