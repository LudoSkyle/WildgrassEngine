extends GdUnitTestSuite

# The moves of Generations 8 and 9 with a rule of their own: Dragon Darts,
# Fickle Beam, Poltergeist, Gigaton Hammer, Glaive Rush
# (`newer_procedures.gd`).

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")
const Protect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const GlaiveRush := preload("res://addons/wildgrass/battle/effects/glaive_rush.gd")
const StudioTexts := preload("res://addons/wildgrass/studio/studio_battle_texts.gd")

var _newer: Newer


func before_test() -> void:
	_newer = Newer.new(self)


func after_test() -> void:
	_newer.free_all()


func _mon(known: Array = [&"splash"], species := &"plainmon", more := {}) -> WgPokemon:
	return _newer.world.make(species, known, 50, more)


# --- Dragon Darts -------------------------------------------------------------


## Two against two, the foes of these species.
func _pair(first := &"plainmon", second := &"plainmon") -> WgBattle:
	return _newer.battle(
		[_mon([&"dragon_darts"]), _mon()],
		[_mon([&"splash"], first), _mon([&"splash"], second)],
		true
	)


## The blows each foe took from `used` aimed at the first.
static func _darts(battle: WgBattle, used: WgMove) -> Array[int]:
	var foes: Array = battle.sides[1]
	var events := Newer.play(battle, used, [foes[0]])
	return [Newer.lost(events, foes[0]).size(), Newer.lost(events, foes[1]).size()]


func test_dragon_darts_strikes_a_lone_target_twice() -> void:
	var darts := _newer.move(&"dragon_darts", &"dragon", 50)
	var battle := _newer.duel([&"dragon_darts"])
	var foe: WgBattler = battle.sides[1][0]
	var events := Newer.play(battle, darts, [foe])
	assert_array(Newer.lost(events, foe)).has_size(2)
	assert_dict(Newer.values(events, "wg.battle.hit_times")).is_equal({"count": 2, "plural": true})
	foe.hp = 1
	events = Newer.play(battle, darts, [foe])
	assert_dict(Newer.values(events, "wg.battle.hit_times")).is_equal({"count": 1, "plural": false})


func test_dragon_darts_strikes_each_foe_of_a_pair_once() -> void:
	var darts := _newer.move(&"dragon_darts", &"dragon", 50)
	assert_array(_darts(_pair(), darts)).is_equal([1, 1])


func test_dragon_darts_strikes_twice_the_one_left_of_a_pair() -> void:
	var darts := _newer.move(&"dragon_darts", &"normal", 50)
	assert_array(_darts(_pair(&"spookmon", &"plainmon"), darts)).is_equal([0, 2])
	assert_array(_darts(_pair(&"plainmon", &"spookmon"), darts)).is_equal([2, 0])
	var guarded := _pair()
	var shield := Protect.new(&"protect")
	(guarded.sides[1][0] as WgBattler).add_effect(shield)
	assert_array(_darts(guarded, darts)).is_equal([0, 2])
	assert_array(_darts(_pair(&"spookmon", &"spookmon"), darts)).is_equal([0, 0])
	# The second fainted: the first alone.
	var alone := _pair()
	(alone.sides[1][1] as WgBattler).hp = 0
	assert_array(_darts(alone, darts)).is_equal([2, 0])


func test_dragon_darts_strikes_twice_its_ally_or_who_draws_the_moves() -> void:
	var darts := _newer.move(&"dragon_darts", &"dragon", 30)
	var battle := _pair()
	var ally: WgBattler = battle.sides[0][1]
	assert_array(Newer.lost(Newer.play(battle, darts, [ally]), ally)).has_size(2)
	assert_int(battle.sides[0][0].hp).is_equal(battle.sides[0][0].max_hp)
	var center := WgBattleEffect.new()
	center.name = &"center_of_attention"
	(battle.sides[1][0] as WgBattler).add_effect(center)
	assert_array(_darts(battle, darts)).is_equal([2, 0])


func test_the_ai_weighs_dragon_darts_for_two_blows() -> void:
	var darts := _newer.move(&"dragon_darts", &"dragon", 50)
	var battle := _newer.duel([&"dragon_darts"])
	assert_float(Newer.weight(battle, darts, 3)).is_equal_approx(
		Newer.blows_weight(battle, darts, 2.0, 50), 0.000001
	)


# --- Fickle Beam --------------------------------------------------------------


func test_fickle_beam_goes_all_out_30_times_in_100_said_and_twice_as_strong() -> void:
	var beam := _newer.move(&"fickle_beam", &"dragon", 40)
	var battle := _newer.duel([&"fickle_beam"])
	var foe: WgBattler = battle.sides[1][0]
	var plain := Newer.damage(battle, beam)
	var all_out := 0
	for _use in 400:
		foe.hp = foe.max_hp
		var events := Newer.play(battle, beam, [foe])
		var said := World.keys(events).has("wg.battle.fickle_beam")
		all_out += int(said)
		var dealt := Newer.lost(events, foe)[0]
		assert_bool(dealt > plain * 1.8).is_equal(said)
		# Its power back once used: the AI reads it undoubled.
		assert_int(Newer.power(battle, beam)).is_equal(40)
	assert_int(all_out).is_between(90, 150)


func test_a_fickle_beam_kept_off_draws_and_says_nothing() -> void:
	var beam := _newer.move(&"fickle_beam", &"normal", 40)
	var battle := _newer.duel([&"fickle_beam"], &"spookmon")
	for _use in 30:
		var keys := World.keys(Newer.play(battle, beam, [battle.sides[1][0]]))
		assert_array(keys).is_equal(["wg.battle.no_effect.wild"])


# --- Poltergeist --------------------------------------------------------------


func test_poltergeist_names_its_target_s_item_before_its_blow() -> void:
	var haunt := _newer.move(&"poltergeist", &"normal", 40)
	var battle := _newer.duel(
		[&"poltergeist"], &"plainmon", &"plainmon", {}, {"held_item": &"odd_thing"}
	)
	var foe: WgBattler = battle.sides[1][0]
	var events := Newer.play(battle, haunt, [foe])
	assert_str(World.keys(events)[0]).is_equal("wg.battle.poltergeist.wild")
	assert_dict(Newer.values(events, "wg.battle.poltergeist.wild")).is_equal(
		{"pokemon": foe.name(), "item": "odd_thing"}
	)
	assert_array(Newer.lost(events, foe)).has_size(1)


func test_poltergeist_fails_on_a_target_with_no_item_that_works() -> void:
	var haunt := _newer.move(&"poltergeist", &"normal", 40)
	for more: Dictionary in [{}, {"held_item": &"odd_thing", "ability": &"klutz"}]:
		var battle := _newer.duel([&"poltergeist"], &"plainmon", &"plainmon", {}, more)
		var events := Newer.play(battle, haunt, [battle.sides[1][0]])
		assert_array(World.keys(events)).is_equal(["wg.battle.failed"])
		assert_array(Newer.lost(events, battle.sides[1][0])).is_empty()


func test_the_ai_weighs_poltergeist_low_on_a_target_with_no_item() -> void:
	var haunt := _newer.move(&"poltergeist", &"normal", 40)
	var bare := _newer.duel([&"poltergeist"])
	(bare.sides[0][0] as WgBattler).set_basis(&"attack", 400)
	(bare.sides[1][0] as WgBattler).set_basis(&"defense", 100)
	assert_float(Newer.weight(bare, haunt, 2)).is_between(0.25, 0.5)
	(bare.sides[1][0] as WgBattler).held_item = &"odd_thing"
	assert_float(Newer.weight(bare, haunt, 2)).is_equal_approx(2.0, 0.000001)
	assert_dict(bare.procedures.ai_weighing_of(&"poltergeist", 1)).is_empty()


# --- Gigaton Hammer -----------------------------------------------------------


func test_gigaton_hammer_cannot_be_chosen_twice_in_a_row() -> void:
	_newer.move(&"gigaton_hammer", &"steel", 10)
	var battle := _newer.duel([&"gigaton_hammer", &"tackle"])
	var own: WgBattler = battle.sides[0][0]
	Newer.turn(battle, 0)
	assert_array(battle.usable_moves(own)).is_equal([1])
	var refused := battle.choose(WgBattleChoice.use(0))
	assert_array(World.keys(refused)).is_equal(["wg.battle.cannot_use"])
	assert_str(String(refused[0].values["move"])).is_equal("Gigaton Hammer")
	Newer.turn(battle, 1)
	assert_array(battle.usable_moves(own)).is_equal([0, 1])


func test_gigaton_hammer_missed_is_refused_too_but_not_once_its_user_left() -> void:
	_newer.move(&"gigaton_hammer", &"normal", 10)
	var battle := _newer.battle(
		[_mon([&"gigaton_hammer", &"tackle"]), _mon()], [_mon([&"splash"], &"spookmon")]
	)
	var own: WgBattler = battle.sides[0][0]
	Newer.turn(battle, 0)
	assert_array(battle.usable_moves(own)).is_equal([1])
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	battle.choose(WgBattleChoice.switch_to(0))
	battle.play_turn()
	assert_array(battle.usable_moves(own)).is_equal([0, 1])


func test_another_move_of_its_procedure_is_not_refused() -> void:
	_newer.move(&"gigaton_hammer", &"steel", 10)
	_newer.move(&"blood_moon", &"normal", 10, {"effect": &"gigaton_hammer"})
	var battle := _newer.duel([&"gigaton_hammer", &"blood_moon"])
	Newer.turn(battle, 0)
	assert_array(battle.usable_moves(battle.sides[0][0])).is_equal([1])
	Newer.turn(battle, 1)
	assert_array(battle.usable_moves(battle.sides[0][0])).is_equal([0])


# --- Glaive Rush --------------------------------------------------------------


func test_glaive_rush_leaves_its_user_open_till_its_next_move() -> void:
	var rush := _newer.move(&"glaive_rush", &"dragon", 10)
	var blow := _newer.move(&"plain_blow", &"normal", 20, {"effect": &"basic", "accuracy": 50})
	var battle := _newer.duel([&"glaive_rush", &"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var procedure := Newer.procedure(battle, blow)
	var plain := procedure.damage_of(battle, foe, own, blow, false)
	var given := procedure.damage_of(battle, own, foe, blow, false)
	Newer.play(battle, rush, [foe])
	assert_object(own.effect(&"glaive_rush")).is_not_null()
	assert_int(procedure.damage_of(battle, foe, own, blow, false)).is_equal(plain * 2)
	assert_float(procedure.chance_on(battle, foe, own, blow)).is_equal(-1.0)
	# Its own blows, and those on another, as ever.
	assert_float(procedure.chance_on(battle, own, foe, blow)).is_equal(50.0)
	assert_int(procedure.damage_of(battle, own, foe, blow, false)).is_equal(given)
	Newer.turn(battle, 1)
	assert_object(own.effect(&"glaive_rush")).is_null()
	assert_int(procedure.damage_of(battle, foe, own, blow, false)).is_equal(plain)


func test_no_kick_of_a_triple_kick_misses_a_target_open_from_glaive_rush() -> void:
	var kick := _newer.move(&"triple_kick", &"normal", 1, {"accuracy": 1})
	var battle := _newer.duel([&"triple_kick"])
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(GlaiveRush.new(battle.turn))
	assert_array(Newer.lost(Newer.play(battle, kick, [foe]), foe)).has_size(3)


func test_glaive_rush_used_again_leaves_its_user_open_again() -> void:
	_newer.move(&"glaive_rush", &"dragon", 10)
	var battle := _newer.duel([&"glaive_rush"])
	var own: WgBattler = battle.sides[0][0]
	for _turn in 3:
		Newer.turn(battle)
		assert_object(own.effect(&"glaive_rush")).is_not_null()


func test_glaive_rush_that_hits_nothing_leaves_its_user_as_it_was() -> void:
	var rush := _newer.move(&"glaive_rush", &"normal", 10)
	var battle := _newer.duel([&"glaive_rush"], &"spookmon")
	Newer.play(battle, rush, [battle.sides[1][0]])
	assert_object((battle.sides[0][0] as WgBattler).effect(&"glaive_rush")).is_null()


func test_glaive_rush_s_opening_ends_with_the_next_turn_without_a_move() -> void:
	var battle := _newer.duel([&"splash"])
	var opening := GlaiveRush.new(battle.turn)
	opening.on_end_turn_event(battle)
	assert_bool(opening.is_dead()).is_false()
	battle.turn += 1
	opening.on_end_turn_event(battle)
	assert_bool(opening.is_dead()).is_true()


func test_a_one_hit_ko_never_reaches_a_higher_level_even_open() -> void:
	var battle := _newer.duel([&"guillotine"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var guillotine := _newer.world.moves.find(&"guillotine")
	var procedure := Newer.procedure(battle, guillotine)
	foe.add_effect(GlaiveRush.new(battle.turn))
	own.add_effect(GlaiveRush.new(battle.turn))
	assert_float(procedure.chance_on(battle, own, foe, guillotine)).is_equal(0.0)
	assert_float(procedure.chance_on(battle, foe, own, guillotine)).is_equal(-1.0)


# --- The words ----------------------------------------------------------------


func test_the_words_of_these_moves_are_studio_s() -> void:
	var labels := StudioTexts.labels()
	assert_str(labels["wg.battle.poltergeist"]).is_equal("100066:1470")
	assert_str(labels["wg.battle.poltergeist.wild"]).is_equal("100066:1471")
	assert_str(labels["wg.battle.poltergeist.foe"]).is_equal("100066:1472")
	assert_str(labels["wg.battle.fickle_beam"]).is_equal("100066:1758")
	assert_bool(labels.has("wg.battle.fickle_beam.foe")).is_false()
	var values := StudioTexts.values()
	assert_dict(values["wg.battle.poltergeist.foe"]).is_equal(
		{"PKNICK(0000)": "pokemon", "0109(0001)": "item", "ITEM2(0001)": "item"}
	)
	assert_dict(values["wg.battle.fickle_beam"]).is_equal({"PKNICK(0000)": "pokemon"})
