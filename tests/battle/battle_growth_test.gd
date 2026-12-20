extends GdUnitTestSuite

# What a battle leaves to grow on (feature 29): the counts of the
# evolutions that count in battle, as the reference's, and the Pokérus
# caught after it.

const World := preload("res://tests/support/battle_world.gd")
const BattleGrowth := preload("res://addons/wildgrass/battle/battle_growth.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Plainmon evolves into Crowmon by `condition`.
func _counting(condition: Dictionary) -> void:
	_world.species.find(&"plainmon").forms[0].evolutions.assign(
		[{"species": &"crowmon", "form": 0, "conditions": [condition]}]
	)


func _battle(own: Array, foe: Array, critical := false) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([100000 if critical else 0])
	battle.start()
	return battle


func _turn(battle: WgBattle, move := 0) -> void:
	battle.choose(WgBattleChoice.use(move))
	battle.play_turn()


func test_a_counting_condition_holds_once_its_count_reached_the_number() -> void:
	var own := _world.make(&"plainmon")
	var conditions := _world.party.evolutions
	var config := WgPartyConfig.new()
	for type: StringName in BattleGrowth.TYPES:
		var condition := {"type": type, "value": 3}
		own.evolution_count = 2
		assert_bool(conditions._holds(condition, own, &"level", &"", config, null)).is_false()
		own.evolution_count = 3
		assert_bool(conditions._holds(condition, own, &"level", &"", config, null)).is_true()
	assert_int(WgPokemon.from_data(own.to_data()).evolution_count).is_equal(3)


func test_a_form_without_evolutions_of_its_own_counts_as_form_0_s() -> void:
	_world.species.find(&"schoolmon").forms[0].evolutions.assign(
		[{"species": &"crowmon", "form": 0, "conditions": [{"type": &"recoil", "value": 9}]}]
	)
	var school := _world.make(&"schoolmon")
	school.form = 1
	assert_dict(BattleGrowth.counting(school)).is_equal({"type": &"recoil", "value": 9})
	assert_dict(BattleGrowth.counting(_world.make(&"plainmon"))).is_empty()


func test_critical_hits_count_and_go_back_to_0_under_the_number_as_the_battle_ends() -> void:
	_counting({"type": &"critical_hits", "value": 3})
	var own := _world.make(&"plainmon")
	var battle := _battle([own], [_world.make(&"aquamon")], true)
	_turn(battle)
	_turn(battle)
	assert_int(own.evolution_count).is_equal(2)
	BattleGrowth.finish(battle, null)
	assert_int(own.evolution_count).is_equal(0)
	assert_array(battle.leveled).is_equal([own])
	battle = _battle([own], [_world.make(&"aquamon")], true)
	for _turn_at in 3:
		_turn(battle)
	BattleGrowth.finish(battle, null)
	assert_int(own.evolution_count).is_equal(3)


func test_a_blow_not_critical_counts_no_critical_hit() -> void:
	_counting({"type": &"critical_hits", "value": 3})
	var own := _world.make(&"plainmon")
	_turn(_battle([own], [_world.make(&"aquamon")]))
	assert_int(own.evolution_count).is_equal(0)


func test_the_blows_of_the_condition_s_move_count_not_another_s() -> void:
	_counting({"type": &"move_hits", "value": 20, "move": &"slash"})
	var own := _world.make(&"plainmon", [&"tackle", &"slash"])
	var battle := _battle([own], [_world.make(&"aquamon")])
	_turn(battle, 1)
	_turn(battle, 0)
	assert_int(own.evolution_count).is_equal(1)


func test_a_foe_of_its_species_holding_its_item_knocked_out_counts() -> void:
	_counting({"type": &"knocked_out", "value": 3, "species": &"aquamon", "item": &"crest"})
	var own := _world.make(&"plainmon")
	var bare := _world.make(&"aquamon")
	var holder := _world.make(&"aquamon")
	holder.held_item = &"crest"
	var other := _world.make(&"flamon")
	other.held_item = &"crest"
	for foe: WgPokemon in [bare, holder, other]:
		foe.hp = 1
	var battle := _battle([own], [bare, holder, other])
	for _turn_at in 3:
		_turn(battle)
	assert_bool(battle.is_over()).is_true()
	assert_int(own.evolution_count).is_equal(1)


func test_hp_lost_to_recoil_count_while_it_stands_and_go_back_to_0_as_it_faints() -> void:
	_counting({"type": &"recoil", "value": 294})
	var own := _world.make(&"plainmon", [&"double_edge"])
	var battle := _battle([own], [_world.make(&"aquamon", [&"splash"])])
	var user: WgBattler = battle.sides[0][0]
	var before := user.hp
	_turn(battle)
	var lost := before - user.hp
	assert_int(lost).is_greater(0)
	assert_int(own.evolution_count).is_equal(lost)
	user.hp = 1
	_turn(battle)
	assert_bool(user.is_alive()).is_false()
	assert_int(own.evolution_count).is_equal(0)


func test_a_recoil_count_goes_back_to_0_as_a_foe_knocks_it_out() -> void:
	_counting({"type": &"recoil", "value": 294})
	var own := _world.make(&"plainmon", [&"splash"])
	own.evolution_count = 200
	own.hp = 1
	_turn(_battle([own], [_world.make(&"aquamon")]))
	assert_int(own.evolution_count).is_equal(0)


func test_each_of_the_player_s_own_that_counts_may_evolve_once_whatever_the_result() -> void:
	_counting({"type": &"move_hits", "value": 20, "move": &"slash"})
	var own := _world.make(&"plainmon")
	var not_counting := _world.make(&"flamon")
	var ally := _world.make(&"plainmon")
	var battle := _battle([own, not_counting, ally], [_world.make(&"aquamon")])
	battle.sides[0][2].trainer_index = 1
	battle.leveled.append(own)
	battle.result = &"lost"
	BattleGrowth.finish(battle, null)
	assert_array(battle.leveled).is_equal([own])


func test_after_a_battle_who_fought_draws_the_pokerus_and_the_infected_pass_it_on() -> void:
	var lead := _world.make(&"plainmon")
	var bench := _world.make(&"flamon")
	var infected := _world.make(&"aquamon")
	infected.pokerus = 0x12
	for pokemon: WgPokemon in [lead, bench, infected]:
		_world.party.add(pokemon)
	var battle := _battle([lead, bench, infected], [_world.make(&"leafmon", [&"splash"])])
	_turn(battle)
	var drawn := RandomNumberGenerator.new()
	drawn.seed = battle.random.seed
	drawn.state = battle.random.state
	BattleGrowth.finish(battle, _world.party)
	# Its neighbours in the ring: the bench, then the lead; the lead, that
	# fought, draws no more.
	var bench_strain := drawn.randi_range(1, 15)
	var lead_strain := drawn.randi_range(1, 15)
	assert_int(bench.pokerus).is_equal(bench_strain << 4 | (bench_strain % 4 + 1))
	assert_int(lead.pokerus).is_equal(lead_strain << 4 | (lead_strain % 4 + 1))
	assert_int(infected.pokerus).is_equal(0x12)


func test_only_the_player_s_own_that_were_on_the_field_during_a_turn_draw_the_pokerus() -> void:
	var lead := _world.make(&"plainmon")
	var bench := _world.make(&"flamon")
	for pokemon: WgPokemon in [lead, bench]:
		_world.party.add(pokemon)
	var battle := _battle([lead, bench], [_world.make(&"leafmon", [&"splash"])])
	_turn(battle)
	var drawn := RandomNumberGenerator.new()
	drawn.seed = battle.random.seed
	drawn.state = battle.random.state
	BattleGrowth.finish(battle, _world.party)
	# The lead's draw, and its strain had it caught it.
	if drawn.randi_range(0, WgPokerus.OUT_OF - 1) < WgPokerus.CHANCE:
		drawn.randi_range(1, 15)
	assert_int(battle.random.state).is_equal(drawn.state)
	assert_int(bench.pokerus).is_equal(0)


func test_a_foe_s_critical_hits_count_not() -> void:
	_counting({"type": &"critical_hits", "value": 3})
	var foe := _world.make(&"plainmon")
	_turn(_battle([_world.make(&"aquamon", [&"splash"])], [foe], true))
	assert_int(foe.evolution_count).is_equal(0)


func test_a_foe_s_recoil_counts_not_nor_does_its_faint_take_its_count() -> void:
	_counting({"type": &"recoil", "value": 294})
	var foe := _world.make(&"plainmon", [&"double_edge"])
	foe.evolution_count = 50
	var battle := _battle([_world.make(&"aquamon", [&"splash", &"tackle"])], [foe])
	var foe_battler: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(foe_battler.hp).is_less(foe.max_hp())
	foe_battler.hp = 1
	_turn(battle, 1)
	assert_bool(battle.is_over()).is_true()
	assert_int(foe.evolution_count).is_equal(50)


func test_one_of_the_player_s_knocked_out_by_a_foe_counts_not_for_the_foe() -> void:
	_counting({"type": &"knocked_out", "value": 3, "species": &"aquamon", "item": &"crest"})
	var own := _world.make(&"aquamon", [&"splash"])
	own.held_item = &"crest"
	own.hp = 1
	var foe := _world.make(&"plainmon")
	_turn(_battle([own], [foe]))
	assert_int(own.hp).is_equal(0)
	assert_int(foe.evolution_count).is_equal(0)
