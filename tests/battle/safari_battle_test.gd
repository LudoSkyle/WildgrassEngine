extends GdUnitTestSuite

# The Safari battle's rules (feature 53): the ball, the Bait, the Mud, the
# two stages, the Pokémon's flight; the player's party out of it.

const World := preload("res://tests/support/battle_world.gd")
const Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const Safari := preload("res://addons/wildgrass/battle/battle_safari.gd")

var _world: World
var _ball: WgItem


func before_test() -> void:
	_world = World.new(self)
	_world.battles.bag = _world.bag
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45
	_ball = WgItem.new()
	_ball.id = &"safari_ball"
	_ball.kind = &"ball"
	_ball.name = "Safari Ball"
	_ball.battle_usable = true
	_ball.data = {"catch_rate": 1.5}
	_world.items.register(_ball)
	_world.bag.add(&"safari_ball", 5)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Safari battle against a wild Flamon, one Pokémon in the party.
func _battle(party: Array = [], change := Callable(), start := true) -> WgBattle:
	if party.is_empty():
		party = [_world.make(&"plainmon")]
	var setup := WgBattleSetup.wild(party, [_world.make(&"flamon", [&"tackle"])])
	setup.safari = true
	setup.player = "Red"
	if change.is_valid():
		change.call(setup)
	var made := _world.battles.create(setup)
	made.seed_all(1)
	if start:
		made.start()
	return made


## The Bait's and the Mud's other effect always or never.
func _also(always: bool) -> void:
	_world.battles.safari_config().side_effect_chance = 1.0 if always else 0.0


## The wild Pokémon surely flees, or (all but) surely stays.
func _flees(battle: WgBattle, sure: bool) -> void:
	if sure:
		battle.safari.flee_stage = 6
	else:
		battle.safari.flee_stage = -6
		battle.active(1).pokemon.form_data().catch_rate = 255
		battle.active(1).pokemon.form_data().base_stats[&"speed"] = 0


func test_the_wild_pokemon_appears_alone_and_the_party_stays_out() -> void:
	var battle := _battle([], Callable(), false)
	var events := battle.start()
	assert_array(World.said(events)).is_equal(["send_out flamon", "wg.wild.appeared"])
	assert_array(battle.sides[0]).is_empty()
	assert_object(battle.active(1)).is_not_null()
	assert_bool(battle.is_over()).is_false()
	assert_bool(battle.has_chosen()).is_false()


func test_any_other_battle_has_no_safari_stages() -> void:
	(
		assert_object(_world.battle([_world.make(&"plainmon")], [_world.make(&"flamon")]).safari)
		. is_null()
	)


func test_a_party_with_none_able_to_fight_plays_it_all_the_same() -> void:
	var fainted := _world.make(&"plainmon")
	fainted.hp = 0
	var battle := _battle([fainted])
	assert_bool(battle.is_over()).is_false()
	assert_array(battle.choose(WgBattleChoice.bait())).is_not_empty()


func test_the_bait_makes_it_easier_to_catch_and_readier_to_flee_most_times() -> void:
	_also(true)
	var battle := _battle()
	var events := battle.choose(WgBattleChoice.bait())
	assert_array(World.said(events)).is_equal(["lure flamon", "wg.battle.safari.bait"])
	assert_str(events[0].what).is_equal("bait")
	assert_str(str(events[1].values["pokemon"])).is_equal("Flamon")
	assert_array([battle.safari.catch_stage, battle.safari.flee_stage]).is_equal([1, 1])
	assert_bool(battle.has_chosen()).is_true()


func test_the_bait_without_its_other_effect_the_pokemon_eats() -> void:
	_also(false)
	var battle := _battle()
	assert_array(World.keys(battle.choose(WgBattleChoice.bait()))).is_equal(
		["wg.battle.safari.bait", "wg.battle.safari.eating"]
	)
	assert_array([battle.safari.catch_stage, battle.safari.flee_stage]).is_equal([1, 0])


func test_the_mud_makes_it_less_ready_to_flee_and_harder_to_catch_most_times() -> void:
	_also(true)
	var battle := _battle()
	var events := battle.choose(WgBattleChoice.mud())
	assert_array(World.said(events)).is_equal(["lure flamon", "wg.battle.safari.mud"])
	assert_str(events[0].what).is_equal("mud")
	assert_array([battle.safari.catch_stage, battle.safari.flee_stage]).is_equal([-1, -1])


func test_the_mud_without_its_other_effect_the_pokemon_is_angry() -> void:
	_also(false)
	var battle := _battle()
	assert_array(World.keys(battle.choose(WgBattleChoice.mud()))).is_equal(
		["wg.battle.safari.mud", "wg.battle.safari.angry"]
	)
	assert_array([battle.safari.catch_stage, battle.safari.flee_stage]).is_equal([0, -1])


func test_the_other_effect_comes_nine_times_in_ten() -> void:
	assert_float(_world.battles.safari_config().side_effect_chance).is_equal(0.9)
	var battle := _battle()
	var times := 0
	for _throw in 1000:
		times += 1 if Safari._also(battle) else 0
	assert_int(times).is_between(860, 940)


func test_the_stages_stop_at_six_either_way() -> void:
	_also(true)
	var battle := _battle()
	for _throw in 8:
		battle.choose(WgBattleChoice.bait())
		battle._turn_lost = false
	assert_array([battle.safari.catch_stage, battle.safari.flee_stage]).is_equal([6, 6])
	for _throw in 14:
		battle.choose(WgBattleChoice.mud())
		battle._turn_lost = false
	assert_array([battle.safari.catch_stage, battle.safari.flee_stage]).is_equal([-6, -6])


func test_a_stage_multiplies_by_halves_up_and_divides_down() -> void:
	assert_array([-6, -2, -1, 0, 1, 2, 6].map(Safari.factor)).is_equal(
		[0.25, 0.5, 2.0 / 3.0, 1.0, 1.5, 2.0, 4.0]
	)


func test_each_throw_starts_from_the_species_own_catch_rate() -> void:
	var battle := _battle()
	var foe := battle.active(1)
	var rules := _world.battles.catch_rules()
	assert_float(Catch.species_rate(battle, foe, _ball, rules)).is_equal(45.0)
	battle.safari.catch_stage = 2
	assert_float(Catch.species_rate(battle, foe, _ball, rules)).is_equal(90.0)
	# The next one, the same: nothing kept from the one before.
	assert_float(Catch.species_rate(battle, foe, _ball, rules)).is_equal(90.0)
	battle.safari.catch_stage = -2
	assert_float(Catch.species_rate(battle, foe, _ball, rules)).is_equal(22.5)
	battle.safari.catch_stage = 6
	foe.pokemon.form_data().catch_rate = 200
	assert_float(Catch.species_rate(battle, foe, _ball, rules)).is_equal(255.0)
	battle.safari.catch_stage = -6
	foe.pokemon.form_data().catch_rate = 2
	assert_float(Catch.species_rate(battle, foe, _ball, rules)).is_equal(1.0)


func test_it_flees_by_its_catch_rate_and_its_speed_at_the_flee_stage() -> void:
	var battle := _battle()
	var foe := battle.active(1)
	# (255 - 45 + 100) / 2.
	assert_float(battle.safari.flee_rate(foe)).is_equal(155.0)
	battle.safari.flee_stage = -2
	assert_float(battle.safari.flee_rate(foe)).is_equal(77.5)
	battle.safari.flee_stage = 6
	assert_float(battle.safari.flee_rate(foe)).is_equal(255.0)
	battle.safari.flee_stage = 0
	foe.pokemon.form_data().catch_rate = 44
	# Rounded down.
	assert_float(battle.safari.flee_rate(foe)).is_equal(155.0)
	foe.pokemon.form_data().catch_rate = 255
	foe.pokemon.form_data().base_stats[&"speed"] = 0
	assert_float(battle.safari.flee_rate(foe)).is_equal(1.0)


func test_after_a_throw_it_flees_and_the_battle_ends() -> void:
	var battle := _battle()
	battle.choose(WgBattleChoice.mud())
	_flees(battle, true)
	var events := battle.play_turn()
	assert_array(World.keys(events)).is_equal(["wg.battle.safari.flees"])
	assert_str(battle.result).is_equal("foe_fled")
	assert_int(battle.turn).is_equal(1)


func test_or_watches_and_the_player_chooses_again() -> void:
	var battle := _battle()
	battle.choose(WgBattleChoice.mud())
	_flees(battle, false)
	assert_array(World.keys(battle.play_turn())).is_equal(["wg.battle.safari.watches"])
	assert_bool(battle.is_over()).is_false()
	assert_bool(battle.has_chosen()).is_false()
	assert_array(battle.choose(WgBattleChoice.bait())).is_not_empty()


func test_nothing_more_is_thrown_before_the_pokemon_answers() -> void:
	var battle := _battle()
	battle.choose(WgBattleChoice.bait())
	assert_array(battle.choose(WgBattleChoice.bait())).is_empty()


func test_a_ball_leaves_the_bag_and_the_pokemon_answers_if_it_breaks_free() -> void:
	var battle := _battle()
	battle.active(1).pokemon.form_data().catch_rate = 1
	var events := battle.choose(WgBattleChoice.use_item(&"safari_ball"))
	assert_str(events[0].kind).is_equal("throw")
	assert_bool(events[0].values["caught"]).is_false()
	assert_int(_world.bag.count(&"safari_ball")).is_equal(4)
	assert_bool(battle.has_chosen()).is_true()


func test_a_ball_that_holds_ends_the_battle() -> void:
	_ball.data["always"] = true
	var battle := _battle()
	battle.choose(WgBattleChoice.use_item(&"safari_ball"))
	assert_str(battle.result).is_equal("caught")
	assert_int(_world.bag.count(&"safari_ball")).is_equal(4)


func test_with_no_ball_left_it_is_said_and_the_pokemon_flees() -> void:
	_world.bag.remove(&"safari_ball", 5)
	var battle := _battle()
	assert_array(World.keys(battle.choose(WgBattleChoice.use_item(&"safari_ball")))).is_equal(
		["wg.battle.safari.no_balls", "wg.battle.safari.flees"]
	)
	assert_str(battle.result).is_equal("foe_fled")


func test_no_other_item_nor_a_move_is_used() -> void:
	var other := WgItem.new()
	other.id = &"poke_ball"
	other.kind = &"ball"
	other.battle_usable = true
	_world.items.register(other)
	_world.bag.add(&"poke_ball")
	var battle := _battle()
	assert_array(World.keys(battle.choose(WgBattleChoice.use_item(&"poke_ball")))).is_equal(
		["wg.bag.not_now"]
	)
	assert_int(_world.bag.count(&"poke_ball")).is_equal(1)
	assert_array(battle.choose(WgBattleChoice.use(0))).is_empty()
	assert_bool(battle.has_chosen()).is_false()


func test_a_ball_refused_as_anywhere_stays_and_the_player_chooses_again() -> void:
	var battle := _battle([], func(setup: WgBattleSetup) -> void: setup.catch_locked = true)
	var events := battle.choose(WgBattleChoice.use_item(&"safari_ball"))
	assert_int(events.size()).is_equal(1)
	assert_int(_world.bag.count(&"safari_ball")).is_equal(5)
	assert_bool(battle.has_chosen()).is_false()


func test_a_species_never_caught_stays_so_whatever_the_bait() -> void:
	var battle := _battle()
	battle.active(1).pokemon.form_data().catch_rate = 0
	battle.safari.catch_stage = 6
	var events := battle.choose(WgBattleChoice.use_item(&"safari_ball"))
	assert_bool(events[0].values["blocked"]).is_true()


func test_running_away_always_works() -> void:
	var battle := _battle([], func(setup: WgBattleSetup) -> void: setup.can_flee = false)
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.got_away"])
	assert_str(battle.result).is_equal("fled")
	assert_array(battle.choose(WgBattleChoice.run())).is_empty()


func test_the_game_s_config_names_another_ball() -> void:
	_world.battles.safari_config().ball = "park_ball"
	var battle := _battle()
	assert_array(World.keys(battle.choose(WgBattleChoice.use_item(&"safari_ball")))).is_equal(
		["wg.bag.not_now"]
	)
