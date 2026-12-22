extends GdUnitTestSuite

# What each step on the map does to the party (`WgFieldSteps`): poison
# hurts the poisoned every fourth step counted, cures one brought to 1 HP
# or knocks it out under its flag, the Nuzlocke mode burying it, and plays
# at the step's end; the last one able knocked out, the player blacks out
# as from a wild battle lost; walking makes the party friendlier; the save
# keeps the steps counted.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")

var _world: World
var _steps: WgFieldSteps
var _audio: FakeAudio


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	for id: StringName in [&"zubat", &"togepi"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.base_stats.assign(
			{
				&"hp": 100,
				&"attack": 40,
				&"defense": 40,
				&"speed": 40,
				&"special_attack": 40,
				&"special_defense": 40
			}
		)
		form.abilities.assign([&"inner_focus"])
		form.female_rate = -1.0
		species.forms.append(form)
		_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_steps = _world.services.field_steps
	_audio = FakeAudio.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_steps.audio = _audio


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Pokémon of the party at `hp`, with `status`.
func _member(status: StringName = &"", hp := 20, ability: StringName = &"inner_focus") -> WgPokemon:
	var made := _world.pokemon.make(&"zubat", 30, {"nature": &"hardy", "trainer_id": 7})
	made.ability = ability
	made.hp = hp
	made.status = status
	_world.party.add(made)
	return made


func _walk(count: int, counted := true) -> void:
	for _step in count:
		_steps.step(counted)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## Plays what poison did, not waited for: its first value true once over.
func _play() -> Array:
	var done := [false]
	var playing := func() -> void:
		await _steps.play()
		done[0] = true
	playing.call()
	return done


## The message under way once written.
func _written() -> String:
	for _frame in 3:
		await await_idle_frame()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	return box.shown_text()


func test_every_fourth_counted_step_hurts_the_poisoned_by_status_not_immunity_nor_an_egg() -> void:
	var poisoned := _member(&"poison")
	var badly := _member(&"toxic")
	var immune := _member(&"poison", 20, &"immunity")
	var burnt := _member(&"burn")
	var egg := _member(&"poison")
	egg.steps_left = 5
	var told := [0]
	_world.party.changed.connect(func() -> void: told[0] += 1)
	# Steps not counted count nothing.
	_walk(8, false)
	assert_array([_steps.steps, poisoned.hp, _steps.has_news()]).is_equal([0, 20, false])
	_walk(3)
	assert_array([poisoned.hp, badly.hp, _steps.has_news(), told[0]]).is_equal([20, 20, false, 0])
	_walk(1)
	assert_array([poisoned.hp, badly.hp, immune.hp, burnt.hp, egg.hp, told[0]]).is_equal(
		[19, 18, 20, 20, 20, 1]
	)
	assert_array([poisoned.status, badly.status, _steps.has_news()]).is_equal(
		[&"poison", &"toxic", true]
	)
	# Every fourth: three more, nothing.
	_walk(3)
	assert_int(poisoned.hp).is_equal(19)
	_walk(1)
	assert_array([poisoned.hp, badly.hp]).is_equal([18, 16])
	# Off, as from the fifth generation.
	_world.party.config().poison_steps = 0
	_walk(8)
	assert_array([poisoned.hp, _steps.steps]).is_equal([18, 16])
	# A rhythm of the game's, and its own spared.
	_world.party.config().poison_steps = 2
	_world.party.config().poison_spared.assign(["inner_focus"])
	_walk(2)
	assert_array([poisoned.hp, immune.hp]).is_equal([18, 19])


func test_brought_down_to_1_hp_it_is_cured_there_then_said_after_the_sound_and_flash() -> void:
	var weak := _member(&"poison", 2)
	weak.nickname = "Weak"
	var badly := _member(&"toxic", 3)
	badly.nickname = "Badly"
	badly.status_count = 4
	var strong := _member(&"poison", 3)
	var last := _member(&"poison", 1)
	last.nickname = "Last"
	_walk(4)
	(
		assert_array(
			[weak.hp, weak.status, badly.hp, badly.status, badly.status_count, last.hp, last.status]
		)
		. is_equal([1, &"", 1, &"", 0, 1, &""])
	)
	assert_array([strong.hp, strong.status]).is_equal([2, &"poison"])
	assert_array(_audio.played).is_empty()
	var done := _play()
	assert_array(_audio.played).is_equal(["play poison"])
	assert_object(_world.screen.flash_color).is_equal(Color8(123, 55, 123, 128))
	assert_str(await _written()).is_equal("Weak was cured of poisoning.")
	_press("ui_accept")
	assert_str(await _written()).is_equal("Badly was cured of poisoning.")
	_press("ui_accept")
	assert_str(await _written()).is_equal("Last was cured of poisoning.")
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	assert_array([done[0], _steps.has_news()]).is_equal([true, false])
	# Played once: nothing more.
	await _steps.play()
	assert_array(_audio.played).is_equal(["play poison"])


func test_under_its_flag_it_is_knocked_out_at_0_said_and_buried_by_the_nuzlocke() -> void:
	_world.party.config().poison_faint_flag = "hard"
	_world.story.set_flag(&"hard")
	var fainting := _member(&"poison", 1)
	fainting.nickname = "Gone"
	fainting.held_item = &"oran_berry"
	var staying := _member(&"poison", 2)
	var healthy := _member()
	_walk(4)
	assert_array([fainting.hp, fainting.status, staying.hp, staying.status]).is_equal(
		[0, &"", 1, &"poison"]
	)
	# No Nuzlocke: it stays in the party, knocked out.
	assert_int(_world.party.size()).is_equal(3)
	var done := _play()
	assert_str(await _written()).is_equal("Gone fainted!")
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	assert_bool(done[0]).is_true()
	# The flag off: cured at 1 HP again.
	_world.story.clear_flag(&"hard")
	_walk(4)
	assert_array([staying.hp, staying.status]).is_equal([1, &""])
	# The Nuzlocke mode on: buried, its item taken back (to the bag).
	_world.services.nuzlocke.config().on_flag = "nuzlocke"
	_world.story.set_flag(&"nuzlocke")
	_world.story.set_flag(&"hard")
	staying.status = &"poison"
	_walk(4)
	assert_array([_world.party.size(), _world.services.nuzlocke.graveyard.size()]).is_equal([1, 2])
	assert_object(_world.services.nuzlocke.graveyard[1]).is_same(staying)
	assert_object(_world.services.nuzlocke.graveyard[0]).is_same(fainting)
	assert_object(_world.party.at(0)).is_same(healthy)
	assert_str(String(fainting.held_item)).is_empty()


func test_poison_plays_at_the_step_s_end_after_the_repel_before_the_hatching_and_battle() -> void:
	_member(&"poison")
	var egg := _world.pokemon.make(&"togepi", 1, {"nature": &"hardy", "trainer_id": 7})
	egg.steps_left = 1
	_world.party.add(egg)
	_world.screens.register(&"hatching", "")
	var fake := FakeEncounters.new(
		_world.paths,
		_world.logger,
		_world.config,
		_world.maps,
		_world.story,
		_world.species,
		_world.tiles,
		_world.hooks,
		_world.pokedex,
		_world.dialogue
	)
	fake.party = _world.party
	_audio.order = fake.order
	_audio.waiting = _world.party
	_world.walkers.encounters = fake
	_world.map()
	var player := _world.walker(Vector2i(2, 2))
	_world.maps.traveller = player
	_steps.steps = 3
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	await await_idle_frame()
	assert_array(fake.order).is_equal(["repel", "poison hatching", "battle hatched"])
	assert_bool(_steps.has_news()).is_false()


func test_poison_alone_at_the_step_s_end_plays_too() -> void:
	_member(&"poison")
	_world.walkers.encounters = null
	_world.map()
	var player := _world.walker(Vector2i(2, 2))
	_world.maps.traveller = player
	_steps.steps = 3
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	await await_idle_frame()
	assert_array(_audio.played).is_equal(["play poison"])
	assert_bool(_steps.has_news()).is_false()


## Two maps saved, field and town (number 3); the player on field; the
## return point town (5, 6), common event 3 after a defeat: the player.
func _return_point() -> WgWalker:
	(_world.config.get_config(&"map") as WgMapConfig).numbers[3] = &"town"
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["field", "town"]:
		var made := build.map(&"", Vector2i(12, 12))
		MapBuilder.spawn(made, "Spawn", _world.tiles.center_of(Vector2i(1, 1)), Vector2i.DOWN)
		build.save(id, made)
	_world.map({}, Vector2i(12, 12))
	var player := _world.walker(Vector2i(0, 0))
	_world.maps.traveller = player
	await _world.maps.go_to(&"field", &"Spawn")
	var rules := _world.battles.config()
	rules.return_map_variable = "variable_47"
	rules.return_x_variable = "variable_48"
	rules.return_y_variable = "variable_49"
	rules.defeat_common_event = 3
	for value: Array in [[&"variable_47", 3], [&"variable_48", 5], [&"variable_49", 6]]:
		_world.story.set_value(value[0], value[1])
	return player


## The `blacked_out` hook's runs: what it was given, the map it ran on.
func _blacked_out() -> Array:
	var blacked := []
	_world.hooks.add(
		&"blacked_out",
		&"test",
		func(battle: Object) -> void: blacked.append([battle, _world.maps.current_id])
	)
	return blacked


func test_the_last_able_knocked_out_by_poison_blacks_out_as_a_wild_battle_lost() -> void:
	var player := await _return_point()
	var blacked := _blacked_out()
	_world.trainer.name = "Red"
	_world.bag.add_money(500)
	_world.party.config().poison_faint_flag = "hard"
	_world.story.set_flag(&"hard")
	var gone := _member(&"poison", 1)
	gone.nickname = "Gone"
	# An egg is not able: it does not keep the player standing.
	var egg := _member()
	egg.steps_left = 5
	# Sent back through the fade, not under a black battle screen.
	_world.screens.register(&"transition_fade", "res://addons/wildgrass/maps/transitions/fade.tscn")
	(_world.config.get_config(&"map") as WgMapConfig).fade_seconds = 0.0
	var opened: Array[StringName] = []
	_world.screens.screen_opened.connect(
		func(screen_name: StringName, _screen: WgScreen) -> void: opened.append(screen_name)
	)
	_walk(4)
	var result := [null]
	var playing := func() -> void: result[0] = await _steps.play()
	playing.call()
	var said: Array[String] = []
	for _text in 4:
		said.append(await _written())
		_press("ui_accept")
	for _frame in 5:
		await await_idle_frame()
	assert_array(said).is_equal(
		[
			"Gone fainted!",
			"Red has no more Pokémon that can fight!",
			"Red panicked and dropped $240...",
			"Red blacked out!"
		]
	)
	assert_bool(result[0]).is_true()
	# Dropped as a wild battle lost: the first payout, 8, times level 30.
	assert_int(_world.bag.money).is_equal(260)
	# The hook ran on the map the player blacked out on, given no battle.
	assert_array(blacked).is_equal([[null, &"field"]])
	assert_str(_world.maps.current_id).is_equal("town")
	assert_array([player.cell, player.facing]).is_equal([Vector2i(5, 6), Vector2i.UP])
	assert_array(opened).contains([&"transition_fade"])
	assert_array(_world.screens.stack()).is_empty()
	# The common event heals: the party is left to it.
	assert_bool(_world.events.commons.is_common_wanted()).is_true()
	assert_int(gone.hp).is_equal(0)
	# Played once: poison hurting again blacks out no more.
	gone.hp = 20
	gone.status = &"poison"
	_walk(4)
	var again := _play()
	for _frame in 3:
		await await_idle_frame()
	assert_array([again[0], _world.dialogue.is_open(), gone.hp]).is_equal([true, false, 19])


func test_a_survivor_keeps_the_player_standing_no_return_point_heals_where_it_stands() -> void:
	_world.trainer.name = "Red"
	_world.party.config().poison_faint_flag = "hard"
	_world.story.set_flag(&"hard")
	var gone := _member(&"poison", 1)
	var standing := _member()
	_walk(4)
	var done := _play()
	await _written()
	_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	assert_bool(done[0]).is_true()
	assert_array([gone.hp, standing.hp, _world.dialogue.is_open()]).is_equal([0, 20, false])
	# The last one down, no return point: healed where it stands.
	standing.status = &"poison"
	standing.hp = 1
	_walk(4)
	var result := [null]
	var playing := func() -> void: result[0] = await _steps.play()
	playing.call()
	for _text in 4:
		await _written()
		_press("ui_accept")
	for _frame in 3:
		await await_idle_frame()
	assert_bool(result[0]).is_true()
	assert_array([gone.hp, standing.hp, standing.status]).is_equal(
		[gone.max_hp(), standing.max_hp(), &""]
	)
	# A save restored forgets a black out not played: poison after it
	# hurts, no more.
	standing.status = &"poison"
	standing.hp = 1
	gone.hp = 0
	_walk(4)
	_steps.restore({"steps": 4})
	standing.hp = 20
	standing.status = &"poison"
	_walk(4)
	var again := _play()
	for _frame in 3:
		await await_idle_frame()
	assert_array([again[0], _world.dialogue.is_open(), standing.hp]).is_equal([true, false, 19])


func test_blacked_out_by_poison_on_a_step_no_battle_starts() -> void:
	_world.party.config().poison_faint_flag = "hard"
	_world.story.set_flag(&"hard")
	_member(&"poison", 1)
	var fake := FakeEncounters.new(
		_world.paths,
		_world.logger,
		_world.config,
		_world.maps,
		_world.story,
		_world.species,
		_world.tiles,
		_world.hooks,
		_world.pokedex,
		_world.dialogue
	)
	fake.party = _world.party
	_audio.order = fake.order
	_world.walkers.encounters = fake
	_world.map()
	var player := _world.walker(Vector2i(2, 2))
	_world.maps.traveller = player
	_steps.steps = 3
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	for _text in 4:
		await _written()
		_press("ui_accept")
	for _frame in 5:
		await await_idle_frame()
	assert_array(fake.order).is_equal(["repel"])
	assert_bool(_world.walkers.is_busy(player)).is_false()


func test_every_128th_counted_step_one_time_in_two_each_but_an_egg_gains_friendship() -> void:
	var low := _member()
	low.friendship = 50
	var middle := _member()
	middle.friendship = 100
	var high := _member()
	high.friendship = 220
	var luxury := _member()
	luxury.friendship = 50
	luxury.ball = &"luxury_ball"
	var belled := _member()
	belled.friendship = 50
	belled.held_item = &"soothe_bell"
	var both := _member()
	both.friendship = 50
	both.ball = &"luxury_ball"
	both.held_item = &"soothe_bell"
	# Nothing gained from 200: its ball adds nothing either.
	var high_luxury := _member()
	high_luxury.friendship = 220
	high_luxury.ball = &"luxury_ball"
	var egg := _member()
	egg.steps_left = 9
	egg.friendship = 30
	# Each bracket its own gain: 100 is the second's first.
	_world.party.config().walking_friendship.assign([3, 2, 0])
	var probe := RandomNumberGenerator.new()
	probe.seed = 7
	_steps.random.seed = 7
	var expected := [50, 100, 220, 50, 50, 50, 220, 30]
	for period in 6:
		_walk(127)
		assert_int(low.friendship).is_equal(expected[0])
		_walk(1)
		if probe.randi_range(1, 2) == 1:
			expected[0] += 3
			expected[1] += 2
			# 3 and the Luxury Ball's 1.
			expected[3] += 4
			# 3 × 1.5, rounded down.
			expected[4] += 4
			# The bell first, then the ball.
			expected[5] += 5
		(
			assert_array(
				[
					low.friendship,
					middle.friendship,
					high.friendship,
					luxury.friendship,
					belled.friendship,
					both.friendship,
					high_luxury.friendship,
					egg.friendship
				]
			)
			. is_equal(expected)
		)
	# Both sides of the draw were seen.
	assert_int(low.friendship).is_between(53, 65)
	# Off.
	_world.party.config().friendship_steps = 0
	_walk(256)
	assert_int(egg.friendship).is_equal(30)


func test_the_save_keeps_the_steps_counted_an_older_one_none() -> void:
	_walk(3)
	assert_dict(_steps.state()).is_equal({"steps": 3})
	_member(&"poison")
	_walk(1)
	assert_bool(_steps.has_news()).is_true()
	_steps.restore({"steps": 9})
	assert_array([_steps.steps, _steps.has_news()]).is_equal([9, false])
	_steps.restore({})
	assert_int(_steps.steps).is_equal(0)
	_steps.restore({"steps": -2})
	assert_int(_steps.steps).is_equal(0)
	_walk(5)
	_steps.reset()
	assert_int(_steps.steps).is_equal(0)
	assert_bool(_world.save.has_part(&"field_steps")).is_true()


func test_a_walking_friendship_not_of_three_values_is_the_default_said() -> void:
	var config := WgPartyConfig.new()
	var problems := config.load_data({"walking_friendship": [1]}, "party")
	assert_array(problems).is_equal(["party: walking_friendship: 1 values, not 3; using 2, 2, 1"])
	assert_array(config.walking_friendship).is_equal([2, 2, 1])


## What the walkers ask at a step's end, and what poison played, in order.
class FakeEncounters:
	extends WgEncountersService
	var order: Array[String] = []

	func roll(_walker: WgWalker, counted := true) -> Dictionary:
		return {"species": &"zubat", "level": 3} if counted else {}

	func repel_ended() -> bool:
		return true

	func end_repel() -> void:
		order.append("repel")

	func meet(_pokemon: Dictionary) -> bool:
		order.append("battle %s" % ("hatching" if party.has_hatched() else "hatched"))
		return true


## The sounds played; with `waiting`, in `order` too, whether its eggs
## hatched still wait.
class FakeAudio:
	extends WgAudioService
	var played: Array = []
	var order: Array[String] = []
	var waiting: WgPartyService

	func play(role: StringName) -> void:
		played.append("play %s" % role)
		if waiting != null:
			order.append("%s %s" % [role, "hatching" if waiting.has_hatched() else "hatched"])
