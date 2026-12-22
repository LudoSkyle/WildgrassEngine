## Studio's words that grow the party's Pokémon: `give_exp`, `give_level`
## and their `_all`, `force_evolution`.
extends GdUnitTestSuite

const World := preload("res://tests/studio/support/studio_script_world.gd")

var _world: World
## The screens and messages each run met: `level_up`, `evolution`, or the
## message's text.
var _met: Array = []


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	for named: Array in [[&"pichu", "Pichu"], [&"pikachu", "Pikachu"]]:
		var species := WgSpecies.new()
		species.id = named[0]
		species.name = named[1]
		var form := WgSpeciesForm.new()
		form.base_stats.assign(
			{
				&"hp": 20,
				&"attack": 40,
				&"defense": 15,
				&"speed": 60,
				&"special_attack": 35,
				&"special_defense": 35
			}
		)
		species.forms.append(form)
		_world.species.register(species)
	_world.species.find(&"pichu").forms[0].evolutions.assign(
		[{"species": &"pikachu", "form": 0, "conditions": [{"type": &"min_level", "value": 11}]}]
	)
	_world.screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	_world.screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")
	_met.clear()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_give_level_grows_as_a_rare_candy_its_stats_shown_then_it_evolves() -> void:
	var pichu := _pichu(9)
	await _run("await give_level(0, 3)")
	assert_array([pichu.species, pichu.level]).is_equal([&"pikachu", 12])
	assert_int(_met.count("level_up")).is_equal(3)
	assert_int(_met.count("evolution")).is_equal(1)


func test_an_evolution_cancelled_unless_forced() -> void:
	var pichu := _pichu(10)
	await _run("await give_level(0, 1)", true)
	assert_array([pichu.species, pichu.level]).is_equal([&"pichu", 11])
	await _run("await give_level(0, 1, {force_evolution = true})", true)
	assert_array([pichu.species, pichu.level]).is_equal([&"pikachu", 12])
	var other := _pichu(10)
	await _run('await give_exp(1, 400, {"force_evolution": true})', true)
	assert_object(other.species).is_equal(&"pikachu")


func test_give_exp_gains_experience_without_the_stats_its_index_held_in_the_party() -> void:
	var pichu := _pichu(5)
	var before := pichu.experience
	await _run("await give_exp(7, 10)")
	assert_int(pichu.experience).is_equal(before + 10)
	await _run("await give_exp(-2, %d)" % pichu.experience_to_next())
	assert_int(pichu.level).is_equal(6)
	assert_bool(_met.has("level_up")).is_false()


func test_the_whole_party_an_egg_and_one_at_the_limit_left_as_they_are() -> void:
	var first := _pichu(5)
	var egg := _pichu(5)
	egg.steps_left = 100
	var topped := _pichu(11)
	_world.pokemon.level_limit = 11
	await _run("await give_level_all(2)")
	assert_array([first.level, egg.level, topped.level, topped.species]).is_equal(
		[7, 5, 11, &"pichu"]
	)
	var before := egg.experience
	await _run("await give_exp_all(1)")
	assert_array([first.experience > 0, egg.experience, topped.level]).is_equal([true, before, 11])
	await _run("await give_level(5, 1)")
	assert_array(_world.logged_lines("growing: no Pokémon 5")).has_size(1)


## A Pichu of the party at `level`.
func _pichu(level: int) -> WgPokemon:
	var made := _world.pokemon.make(&"pichu", level)
	_world.party.add(made)
	return made


## Runs `source`, every message read, every stats screen confirmed and
## every evolution cancelled if `cancelling`, as soon as it can be.
func _run(source: String, cancelling := false) -> void:
	var done := [false]
	var run := func() -> void:
		await _world.run_script(source)
		done[0] = true
	run.call()
	var seen: Array[WgScreen] = []
	for _frame in 600:
		if done[0]:
			return
		await get_tree().process_frame
		for screen: WgScreen in _world.screens.stack():
			if not screen in seen and (screen is WgLevelUpScreen or screen is WgEvolutionScreen):
				seen.append(screen)
				_met.append("level_up" if screen is WgLevelUpScreen else "evolution")
		var top := _world.screens.top()
		var evolving := _world.screens.stack().filter(
			func(each: WgScreen) -> bool: return each is WgEvolutionScreen
		)
		if not evolving.is_empty() and (evolving[0] as WgEvolutionScreen).clock >= 0.0:
			if cancelling:
				_world.press("ui_cancel")
			(evolving[0] as WgEvolutionScreen)._process(1.0)
		elif top is WgLevelUpScreen:
			_world.press("ui_accept")
		elif (
			_world.dialogue.is_open()
			and _world.dialogue.box != null
			and _world.dialogue.box.state != WgMessageBox.State.IDLE
		):
			_world.dialogue.box.set_process(false)
			_world.dialogue.box.advance(10.0)
			if _world.dialogue.box.state != WgMessageBox.State.HELD:
				_world.press("ui_accept")
	fail("the script never ended")
