extends GdUnitTestSuite

# The moves the party screen uses by the engine's own work (feature 42):
# Milk Drink and Soft-Boiled on the screen, Sweet Scent and Defog on the
# map, as the reference's moves of its own process and the main games'.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _player: WgWalker
var _met: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_met = []
	for id: StringName in [&"pichu", &"eevee"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.female_rate = -1.0
		form.base_stats.assign(
			{
				&"hp": 60,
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
	# Milk Drink keeps its Studio common event: the engine's use wins.
	for entry: Array in [
		[&"tackle", 0], [&"cut", 7], [&"milk_drink", 15], [&"sweet_scent", 0], [&"defog", 0]
	]:
		var move := WgMove.new()
		move.id = entry[0]
		move.name = String(entry[0]).capitalize().replace("_", " ")
		move.pp = 10
		move.map_use = entry[1]
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var fog := WgWeather.new()
	fog.id = &"fog"
	_world.weather.register(fog)
	# Grass from x 3 to 5, ground elsewhere.
	var cells := {}
	for x in range(3, 6):
		for y in range(0, 6):
			cells[Vector2i(x, y)] = T.GRASS
	# Grass of area 1, where no table is.
	cells[Vector2i(6, 1)] = T.NORTH_GRASS
	_world.map(cells, Vector2i(8, 6))
	_player = _world.walker(Vector2i(4, 2), WgPlayerInput.new())
	_world.maps.traveller = _player
	var node := WgEncounters.new()
	var grass := WgEncounterTable.new()
	grass.id = &"grass"
	grass.terrain = &"grass"
	grass.pokemon.assign([{"species": &"eevee", "min_level": 3}])
	node.tables.append(grass)
	_world.maps.current.add_child(node)
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		_met.append("%s %d" % [pokemon["species"], pokemon["level"]])
	_world.encounters.seed(4)
	var honey := WgItem.new()
	honey.id = &"honey"
	honey.name = "Honey"
	honey.kind = &"honey"
	honey.usable = true
	honey.consumed = true
	_world.items.register(honey)
	_world.trainer.name = "Red"


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _party(made: Array) -> Array[WgPokemon]:
	var all: Array[WgPokemon] = []
	for entry: Array in made:
		var pokemon := _world.pokemon.make(entry[0], 20, {"moves": entry[1], "nature": &"hardy"})
		_world.party.add(pokemon)
		all.append(pokemon)
	return all


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _write() -> void:
	var box := _world.dialogue.box
	if is_instance_valid(box):
		box.set_process(false)
		box.advance(10.0)


func _settle() -> void:
	for _frame in 3:
		await get_tree().process_frame


func _choices() -> Array[String]:
	var shown: Array[String] = []
	for child: Node in _world.dialogue.box.get_node("Choices").get_children():
		var button := child as Button
		if button.visible:
			shown.append(button.text)
	return shown


## Asks what to do with the Pokémon under the cursor and takes `what`.
func _choose(what: String) -> void:
	_press("ui_accept")
	_write()
	var at := _choices().find(what)
	assert_int(at).override_failure_message("no %s in %s" % [what, _choices()]).is_greater_equal(0)
	for _down in at:
		_press("ui_down")
	_press("ui_accept")
	await _settle()


func _open() -> WgPartyScreen:
	return _world.screens.open(&"party", {"mode": &"menu"}) as WgPartyScreen


func test_a_move_of_the_engine_s_own_use_is_offered_whatever_its_common_event() -> void:
	_party([[&"pichu", [&"tackle", &"milk_drink", &"sweet_scent", &"defog"]]])
	_open()
	_press("ui_accept")
	_write()
	assert_array(_choices()).is_equal(["Milk Drink", "Sweet Scent", "Defog", "Give"])


func test_milk_drink_gives_a_fifth_of_the_user_s_hp_to_another_one_hurt() -> void:
	var made := _party([[&"pichu", [&"milk_drink"]], [&"eevee", [&"tackle"]]])
	var given := made[0].max_hp() * 20 / 100
	made[1].hp = 1
	var screen := _open()
	await _choose("Milk Drink")
	_write()
	assert_str((screen.get_node("Prompt") as Label).text).is_equal("Choose a Pokémon.")
	_press("ui_right")
	_press("ui_accept")
	await _settle()
	assert_array([made[0].hp, made[1].hp]).is_equal([made[0].max_hp() - given, 1 + given])
	assert_bool(screen.is_closed()).is_false()
	assert_int(screen.used_move).is_equal(0)
	# On itself, or on one whose HP is full: no effect, nothing given.
	made[1].hp = made[1].max_hp()
	_press("ui_left")
	for target: int in [0, 1]:
		await _choose("Milk Drink")
		if target == 1:
			_press("ui_right")
		_press("ui_accept")
		await _settle()
		_write()
		assert_str(_world.dialogue.box.shown_text()).is_equal("It won't have any effect.")
		_press("ui_accept")
		await _settle()
		if target == 1:
			_press("ui_left")
	assert_int(made[0].hp).is_equal(made[0].max_hp() - given)
	# Cancelled: nothing given, the screen back to looking.
	made[1].hp = 1
	await _choose("Milk Drink")
	_press("ui_cancel")
	await _settle()
	assert_int(made[1].hp).is_equal(1)
	assert_int(screen.step).is_equal(WgPartyScreen.Step.NORMAL)


func test_milk_drink_is_refused_to_one_that_would_give_its_last_hp() -> void:
	var made := _party([[&"pichu", [&"milk_drink"]], [&"eevee", [&"tackle"]]])
	made[0].hp = made[0].max_hp() * 20 / 100
	made[1].hp = 1
	var screen := _open()
	await _choose("Milk Drink")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("It won't have any effect.")
	assert_int(screen.step).is_equal(WgPartyScreen.Step.NORMAL)
	assert_int(made[1].hp).is_equal(1)


func test_sweet_scent_closes_the_screen_and_brings_out_a_pokemon_of_the_ground() -> void:
	_party([[&"pichu", [&"sweet_scent"]]])
	var screen := _open()
	var closed_with := []
	screen.closed.connect(
		func() -> void: closed_with.append_array([screen.chosen, screen.used_call])
	)
	await _choose("Sweet Scent")
	assert_int(closed_with[0]).is_equal(0)
	await (closed_with[1] as Callable).call()
	assert_array(_met).is_equal(["eevee 3"])
	# On ground no table fits: nothing comes out.
	_player.place_at(Vector2i(1, 2))
	var said := await _run(_world.party.field_moves.sweet_scent.bind(_world.party.at(0)))
	assert_array(_met).is_equal(["eevee 3"])
	# Under a weather, the scent fades, even on the grass.
	_player.place_at(Vector2i(4, 2))
	_world.weather.current = &"fog"
	said.append_array(await _run(_world.party.field_moves.sweet_scent.bind(_world.party.at(0))))
	assert_array(_met).is_equal(["eevee 3"])
	assert_array(said).is_equal(
		["There doesn't seem to be anything here...", "The sweet scent faded for some reason..."]
	)


func test_honey_on_the_grass_is_used_up_and_brings_out_a_pokemon_once_the_bag_is_shut() -> void:
	_party([[&"pichu", [&"tackle"]]])
	_world.bag.add(&"honey", 2)
	var said := await _run(_world.bag.use.bind(&"honey"))
	assert_array(said).is_equal(["Red used the Honey."])
	assert_int(_world.bag.count(&"honey")).is_equal(1)
	# Nothing comes out before the screens are shut: it waits for the map.
	assert_array(_met).is_empty()
	assert_bool(_world.events.commons.is_common_wanted()).is_true()
	var waiting: WgEventCall = _world.events.commons.wanted_list[0]
	_world.events.commons.wanted_list = []
	await waiting.callable.call()
	assert_array(_met).is_equal(["eevee 3"])


func test_honey_is_refused_on_ordinary_ground_and_under_a_weather() -> void:
	_party([[&"pichu", [&"tackle"]]])
	_world.bag.add(&"honey", 1)
	_player.place_at(Vector2i(1, 2))
	var said := await _run(_world.bag.use.bind(&"honey"))
	_player.place_at(Vector2i(4, 2))
	_world.weather.current = &"fog"
	said.append_array(await _run(_world.bag.use.bind(&"honey")))
	assert_array(said).is_equal(
		["Red! This isn't the time for that!", "Red! This isn't the time for that!"]
	)
	assert_int(_world.bag.count(&"honey")).is_equal(1)
	assert_bool(_world.events.commons.is_common_wanted()).is_false()


func test_honey_where_no_table_fits_says_nothing_is_here_and_is_used_up() -> void:
	_party([[&"pichu", [&"tackle"]]])
	_world.bag.add(&"honey", 1)
	_player.place_at(Vector2i(6, 1))
	assert_array(await _run(_world.bag.use.bind(&"honey"))).is_equal(
		["Red used the Honey.", "There doesn't seem to be anything here..."]
	)
	assert_int(_world.bag.count(&"honey")).is_equal(0)
	assert_bool(_world.events.commons.is_common_wanted()).is_false()


## Awaits `work`, each message written and passed: the messages said.
func _run(work: Callable) -> Array[String]:
	var said: Array[String] = []
	var done := [false]
	var running := func() -> void:
		await work.call()
		done[0] = true
	running.call()
	for _frame in 100:
		if done[0]:
			break
		_write()
		var box := _world.dialogue.box
		var shown := box.shown_text() if is_instance_valid(box) and box.visible else ""
		if not shown.is_empty() and (said.is_empty() or said[-1] != shown):
			said.append(shown)
		_press("ui_accept")
		await get_tree().create_timer(0.03).timeout
	assert_bool(done[0]).is_true()
	return said


func test_defog_blows_the_fog_away_until_the_map_changes_and_only_the_fog() -> void:
	var made := _party([[&"pichu", [&"defog"]]])
	var moves := _world.party.field_moves
	assert_bool(moves.can_defog(made[0])).is_false()
	_world.weather.current = &"fog"
	assert_bool(moves.can_defog(made[0])).is_true()
	_world.weather.clear_on_map()
	assert_array([_world.weather.shown(), _world.weather.current]).is_equal([&"none", &"fog"])
	_world.maps.map_changed.emit(_world.maps.current)
	assert_str(_world.weather.shown()).is_equal("fog")
	# A weather set after it shows.
	_world.weather.clear_on_map()
	_world.weather.current = &"fog"
	assert_str(_world.weather.shown()).is_equal("fog")


func test_defog_without_fog_has_no_effect_and_the_screen_stays() -> void:
	_party([[&"pichu", [&"defog"]]])
	var screen := _open()
	await _choose("Defog")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal("It won't have any effect.")
	assert_bool(screen.is_closed()).is_false()
	assert_bool(screen.used_call.is_valid()).is_false()


func test_defog_says_it_is_used_and_clears_the_fog() -> void:
	var made := _party([[&"pichu", [&"defog"]]])
	_world.weather.current = &"fog"
	var said := await _run(_world.party.field_moves.defog.bind(made[0]))
	assert_array(said).is_equal(["Pichu used Defog!"])
	assert_str(_world.weather.shown()).is_equal("none")


func test_a_game_s_use_wins_and_a_use_the_config_does_not_know_is_left_out() -> void:
	var calls := []
	_world.party.field_moves.add(&"cut", func(_pokemon: WgPokemon) -> void: calls.append("cut"))
	_party([[&"pichu", [&"cut"]]])
	var screen := _open()
	var closed_with := []
	screen.closed.connect(
		func() -> void: closed_with.append_array([screen.used_move, screen.used_call])
	)
	await _choose("Cut")
	assert_int(closed_with[0]).is_equal(0)
	(closed_with[1] as Callable).call()
	assert_array(calls).is_equal(["cut"])
	assert_bool(_world.party.field_moves.remove(&"cut")).is_true()
	assert_dict(_world.party.field_moves.use_of(&"cut")).is_empty()
	var config := WgPartyConfig.new()
	config.field_moves = {"cut": "fly_away", "sweet_scent": "sweet_scent"}
	var problems := config._validate()
	assert_array(problems).has_size(1)
	assert_dict(config.field_moves).is_equal({"sweet_scent": "sweet_scent"})


func test_a_use_on_the_map_runs_once_the_screens_are_shut_holding_the_player() -> void:
	var ran := []
	var gate := [false]
	_world.events.commons.start_call(
		func() -> void:
			ran.append("started")
			while not gate[0]:
				await get_tree().process_frame
			ran.append("ended")
	)
	assert_bool(_world.events.commons.is_common_wanted()).is_true()
	_world.events.advance(0.016)
	assert_array(ran).is_equal(["started"])
	assert_bool(_world.events.main.is_running()).is_true()
	gate[0] = true
	await _settle()
	_world.events.advance(0.016)
	assert_array(ran).is_equal(["started", "ended"])
	assert_bool(_world.events.main.is_running()).is_false()
