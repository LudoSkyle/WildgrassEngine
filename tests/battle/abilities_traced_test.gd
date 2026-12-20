extends GdUnitTestSuite

# An ability changed, a move's type at use, a form won by a knock-out
# (feature 33, step 6e'''b): `change_ability()`, Trace, the move played,
# Liquid Voice, Protean, Battle Bond.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleBond := preload("res://addons/wildgrass/battle/abilities/battle_bond.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


## An effect keeping the type each move is played with, as it is asked
## (`change` its own answer, if any).
class Typing:
	extends WgBattleEffect

	var change := &""
	var told: Array[String] = []

	func on_move_type_change(
		_battle: WgBattle,
		user: WgBattler,
		targets: Array[WgBattler],
		move: WgMove,
		type: StringName
	) -> StringName:
		told.append("type %d %d %s %s" % [user.side, targets.size(), move.id, type])
		return change if not change.is_empty() else type

	func on_pre_accuracy_check(
		_battle: WgBattle, user: WgBattler, targets: Array[WgBattler], move: WgMove
	) -> void:
		told.append("accuracy %d %d %s %s" % [user.side, targets.size(), move.id, move.type])


func before_test() -> void:
	_world = World.new(self)
	var intimidate := WgAbility.new()
	intimidate.id = &"intimidate"
	intimidate.name = "Intimidate"
	_world.abilities.register(intimidate)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Pokémon of `species` with `ability`, knowing `moves`.
func _mon(
	ability := &"", moves: Array = [&"splash"], species := &"plainmon", level := 50
) -> WgPokemon:
	return _world.make(species, moves, level, {"ability": ability})


## A battle not started, no critical hit, the damage's random factor at
## 100.
func _made(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	return battle


## A started battle, the player's Pokémon faster, the start's events gone.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _made(own, foe, kind)
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's choice made: what was said and shown.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return _told(events)


## The messages' keys, the banners ("ability 0 trace": the player's side,
## the ability shown) and the forms ("form 0").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %d %s" % [event.battler.side, event.what])
		elif event.kind == &"form":
			found.append("form %d" % event.battler.side)
	return found


## The first event said with `key`.
static func _said(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


# --- change_ability() ---------------------------------------------------------


func test_change_ability_makes_a_new_one_come_in_as_on_entering() -> void:
	var battle := _battle([_mon()], [_mon()])
	BattleAbilities.change_ability(battle, _own(battle), &"intimidate")
	assert_str(_own(battle).ability).is_equal("intimidate")
	assert_int(_foe(battle).stages[&"attack"]).is_equal(-1)
	assert_str(_own(battle).pokemon.ability).is_equal("")
	assert_array(_told(battle.events)).contains(["ability 0 intimidate"])


func test_change_ability_to_the_one_it_has_does_nothing() -> void:
	var battle := _battle([_mon(&"intimidate")], [_mon()])
	_foe(battle).stages[&"attack"] = 0
	BattleAbilities.change_ability(battle, _own(battle), &"intimidate")
	assert_int(_foe(battle).stages[&"attack"]).is_equal(0)
	assert_array(battle.events).is_empty()


func test_change_ability_to_one_without_an_effect_only_sets_it() -> void:
	var battle := _battle([_mon(&"intimidate")], [_mon()])
	BattleAbilities.change_ability(battle, _own(battle), &"honey_gather")
	assert_str(_own(battle).ability).is_equal("honey_gather")
	assert_object(BattleField.ability_of(battle, _own(battle))).is_null()
	assert_array(battle.events).is_empty()


func test_an_ability_is_named_by_the_game_s_name_else_its_id() -> void:
	var battle := _battle([_mon()], [_mon()])
	assert_str(BattleAbilities.ability_name(battle, &"intimidate")).is_equal("Intimidate")
	assert_str(BattleAbilities.ability_name(battle, &"run_away")).is_equal("run_away")


# --- Trace ---------------------------------------------------------------------


func test_trace_copies_the_foe_s_ability_its_banners_then_its_words_then_its_entry() -> void:
	var battle := _made([_mon(&"trace", [&"splash"], &"plainmon", 60)], [_mon(&"intimidate")])
	var told := _told(battle.start())
	var own := _own(battle)
	assert_str(own.ability).is_equal("intimidate")
	assert_str(own.pokemon.ability).is_equal("trace")
	assert_int(_foe(battle).stages[&"attack"]).is_equal(-1)
	var from := told.find("ability 0 trace")
	(
		assert_array(told.slice(from, from + 4))
		. is_equal(
			[
				"ability 0 trace",
				"ability 0 intimidate",
				"wg.battle.traced.wild",
				"ability 0 intimidate",
			]
		)
	)


func test_trace_names_the_foe_and_the_ability_by_the_foe_s_side() -> void:
	var battle := _made([_mon()], [_mon(&"trace")], &"trainer")
	_own(battle).ability = &"intimidate"
	var events := battle.start()
	var traced := _said(events, "wg.battle.traced")
	assert_object(traced).is_not_null()
	assert_dict(traced.values).is_equal({"pokemon": _own(battle).name(), "ability": "Intimidate"})
	assert_object(traced.battler).is_same(_own(battle))
	var foe_side := _made([_mon(&"trace")], [_mon(&"intimidate")], &"trainer")
	assert_object(_said(foe_side.start(), "wg.battle.traced.foe")).is_not_null()


func test_trace_copies_nothing_from_a_foe_without_an_ability_or_with_one_it_can_t() -> void:
	for ability: StringName in [&"", &"trace", &"battle_bond", &"wonder_guard"]:
		var battle := _made([_mon(&"trace")], [_mon(ability)])
		var told := _told(battle.start())
		assert_str(_own(battle).ability).is_equal("trace")
		assert_array(told).not_contains(["ability 0 trace"])


func test_trace_with_nothing_to_copy_does_not_try_again() -> void:
	var battle := _made([_mon(&"trace", [&"splash"])], [_mon(&"", [&"splash"])])
	battle.start()
	_foe(battle).ability = &"intimidate"
	var told := _turn(battle)
	assert_str(_own(battle).ability).is_equal("trace")
	assert_array(told).not_contains(["ability 0 trace"])


func test_trace_draws_one_foe_among_several_and_none_with_one() -> void:
	var battle := _battle([_mon()], [_mon(&"intimidate"), _mon(&"run_away")], &"trainer")
	var own := _own(battle)
	own.ability = &"trace"
	var state := battle.random.state
	BattleField.ability_of(battle, own).on_switch_event(battle, own, own)
	assert_str(own.ability).is_equal("intimidate")
	assert_int(battle.random.state).is_equal(state)
	own.ability = &"trace"
	battle.sides[1][1].position = 1
	var seen: Dictionary[StringName, bool] = {}
	for draw in 20:
		own.ability = &"trace"
		BattleField.ability_of(battle, own).on_switch_event(battle, own, own)
		seen[own.ability] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([&"intimidate", &"run_away"])
	assert_int(battle.random.state).is_not_equal(state)


func test_trace_acts_only_as_its_holder_comes_in() -> void:
	var battle := _battle([_mon(&"trace")], [_mon(&"intimidate")])
	var own := _own(battle)
	own.ability = &"trace"
	BattleField.ability_of(battle, own).on_switch_event(battle, _foe(battle), _foe(battle))
	assert_str(own.ability).is_equal("trace")


func test_a_traced_ability_is_given_back_as_it_leaves_and_never_reaches_its_pokemon() -> void:
	var traced := _mon(&"trace")
	var battle := _made([traced, _mon()], [_mon(&"run_away")])
	battle.start()
	var own := _own(battle)
	assert_str(own.ability).is_equal("run_away")
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_str(own.ability).is_equal("trace")
	own.write_back()
	assert_str(traced.ability).is_equal("trace")


func test_a_traced_regenerator_heals_as_it_leaves() -> void:
	var battle := _made([_mon(&"trace"), _mon()], [_mon(&"regenerator")])
	battle.start()
	var own := _own(battle)
	own.hp = 10
	_turn(battle, WgBattleChoice.switch_to(1))
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(10 + own.max_hp / 3)
	assert_str(own.ability).is_equal("trace")


# --- The move played ---------------------------------------------------------


func test_the_effects_of_the_user_and_its_target_change_the_type_of_a_copy() -> void:
	var battle := _battle(
		[_mon(&"", [&"tackle"], &"plainmon", 60)], [_mon(&"", [&"splash"], &"spookmon")]
	)
	var own_typing := Typing.new()
	_own(battle).add_effect(own_typing)
	var foe_typing := Typing.new()
	foe_typing.change = &"fire"
	_foe(battle).add_effect(foe_typing)
	var hp := _foe(battle).hp
	_turn(battle)
	assert_int(_foe(battle).hp).is_less(hp)
	assert_array(own_typing.told.slice(0, 2)).is_equal(
		["type 0 1 tackle normal", "accuracy 0 1 tackle fire"]
	)
	assert_array(foe_typing.told.slice(0, 2)).is_equal(
		["type 0 1 tackle normal", "accuracy 0 1 tackle fire"]
	)
	assert_str(_world.moves.find(&"tackle").type).is_equal("normal")
	var remembered: WgMove = _own(battle).last_used()["move"]
	assert_str(remembered.type).is_equal("normal")


func test_weather_ball_is_played_with_the_weather_s_type_and_the_move_left_alone() -> void:
	var battle := _battle([_mon(&"", [&"weather_ball"])], [_mon()])
	battle.weather = Weather.new(&"rain", -1)
	var typing := Typing.new()
	_own(battle).add_effect(typing)
	_turn(battle)
	assert_str(typing.told[0]).is_equal("type 0 1 weather_ball water")
	assert_str(_world.moves.find(&"weather_ball").type).is_equal("normal")
	assert_int(_world.moves.find(&"weather_ball").power).is_equal(50)


func test_a_move_that_finds_no_target_is_not_played() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon()])
	var typing := Typing.new()
	_own(battle).add_effect(typing)
	_foe(battle).hp = 0
	battle.use_move(_own(battle), _world.moves.find(&"tackle"), -1, 1, 0)
	assert_array(typing.told).is_empty()


# --- Liquid Voice --------------------------------------------------------------


func test_liquid_voice_makes_its_holder_s_sound_moves_water() -> void:
	var battle := _battle(
		[_mon(&"liquid_voice", [&"hyper_voice"], &"spookmon")],
		[_mon(&"", [&"hyper_voice"], &"spookmon")]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	var foe_hp := foe.hp
	var own_hp := own.hp
	var told := _turn(battle)
	assert_int(foe.hp).is_less(foe_hp)
	assert_int(own.hp).is_equal(own_hp)
	assert_array(told).contains(["wg.battle.no_effect"])


func test_the_rain_strengthens_a_sound_move_liquid_voice_makes_water() -> void:
	var lost: Array[int] = []
	for rain: bool in [false, true]:
		var battle := _battle(
			[_mon(&"liquid_voice", [&"hyper_voice"])], [_mon(&"", [&"splash"], &"plainmon", 100)]
		)
		if rain:
			battle.weather = Weather.new(&"rain", 5)
		var hp := _foe(battle).hp
		_turn(battle)
		lost.append(hp - _foe(battle).hp)
	assert_int(lost[0]).is_greater(0)
	assert_int(lost[1]).is_between(floori(lost[0] * 1.45), ceili(lost[0] * 1.55))


func test_liquid_voice_leaves_other_moves_alone() -> void:
	var battle := _battle(
		[_mon(&"liquid_voice", [&"tackle"])], [_mon(&"", [&"splash"], &"spookmon")]
	)
	var hp := _foe(battle).hp
	_turn(battle)
	assert_int(_foe(battle).hp).is_equal(hp)


# --- Protean -------------------------------------------------------------------


func test_protean_takes_the_move_s_type_alone_its_banner_then_its_words() -> void:
	_world.types.find(&"water").name = "Water"
	var battle := _battle([_mon(&"protean", [&"water_gun"], &"bushmon")], [_mon(&"", [&"splash"])])
	var own := _own(battle)
	var events := _events_of_turn(battle)
	var told := _told(events)
	assert_array(own.types).is_equal([&"water"])
	var from := told.find("ability 0 protean")
	assert_int(from).is_greater(told.find("wg.battle.used"))
	assert_array(told.slice(from, from + 2)).is_equal(["ability 0 protean", "wg.battle.protean"])
	assert_dict(_said(events, "wg.battle.protean").values).is_equal(
		{"pokemon": own.name(), "type": "Water"}
	)
	told = _told(_events_of_turn(battle))
	assert_array(told).not_contains(["ability 0 protean"])
	assert_array(told).not_contains(["wg.battle.protean"])


func test_protean_takes_the_move_s_type_alone_from_two_the_first_of_them() -> void:
	var battle := _battle([_mon(&"protean", [&"water_gun"], &"reedmon")], [_mon(&"", [&"splash"])])
	var told := _turn(battle)
	assert_array(_own(battle).types).is_equal([&"water"])
	assert_array(told).contains(["wg.battle.protean"])


func test_protean_takes_the_type_played_and_drops_a_type_added() -> void:
	var battle := _battle([_mon(&"protean", [&"weather_ball"])], [_mon(&"", [&"splash"])])
	battle.weather = Weather.new(&"rain", -1)
	var own := _own(battle)
	own.add_type(&"ghost")
	_turn(battle)
	assert_array(own.types).is_equal([&"water"])
	assert_str(own.added_type).is_equal("")
	own.add_type(&"grass")
	assert_array(own.types).is_equal([&"water", &"grass"])


func test_protean_takes_the_called_move_s_type_not_mirror_move_s() -> void:
	var battle := _made([_mon(&"protean", [&"mirror_move"])], [_mon(&"", [&"lick"])])
	battle.start()
	_foe(battle).stages[&"speed"] = 1
	var events := _events_of_turn(battle)
	assert_array(_own(battle).types).is_equal([&"ghost"])
	var proteans := _told(events).filter(
		func(key: String) -> bool: return key == "wg.battle.protean"
	)
	assert_int(proteans.size()).is_equal(1)


func test_protean_leaves_a_typeless_move_and_others_moves() -> void:
	var battle := _battle([_mon(&"protean", [&"tackle"])], [_mon(&"", [&"water_gun"])])
	var own := _own(battle)
	own.moves[0].pp = 0
	var told := _turn(battle)
	assert_array(own.types).is_equal([&"normal"])
	assert_array(told).not_contains(["ability 0 protean"])


func test_protean_s_type_is_its_form_s_again_once_it_left() -> void:
	var battle := _battle(
		[_mon(&"protean", [&"water_gun"], &"bushmon"), _mon()], [_mon(&"", [&"splash"])]
	)
	var own := _own(battle)
	_turn(battle)
	assert_array(own.types).is_equal([&"water"])
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_array(own.types).is_equal([&"grass", &"water"])


# --- Battle Bond ---------------------------------------------------------------


## A trainer's battle: a Schoolmon with Battle Bond knowing Tackle against
## two Plainmon, the first knocked out by a blow.
func _bond_battle(species := &"schoolmon") -> WgBattle:
	var battle := _battle(
		[_mon(&"battle_bond", [&"tackle"], species)],
		[_mon(&"", [&"splash"]), _mon(&"", [&"splash"])],
		&"trainer"
	)
	_foe(battle).hp = 1
	return battle


func test_battle_bond_takes_form_1_once_its_move_knocked_a_foe_out() -> void:
	var battle := _bond_battle()
	var own := _own(battle)
	var told := _turn(battle)
	assert_int(own.form).is_equal(1)
	assert_array(own.types).is_equal([&"ice"])
	assert_int(own.pokemon.form).is_equal(0)
	var from := told.find("ability 0 battle_bond")
	assert_int(from).is_greater(told.find("wg.battle.fainted.foe"))
	assert_array(told.slice(from, from + 2)).is_equal(["ability 0 battle_bond", "form 0"])


func test_battle_bond_in_form_1_shows_nothing_on_another_knock_out() -> void:
	var battle := _bond_battle()
	var own := _own(battle)
	_turn(battle)
	battle.events.clear()
	var bond := BattleField.ability_of(battle, own) as BattleBond
	_foe(battle).hp = 0
	bond.on_post_damage_death(battle, _foe(battle), 10, own, null)
	assert_array(battle.events).is_empty()
	assert_int(own.form).is_equal(1)


func test_battle_bond_does_nothing_on_the_blow_that_ends_the_battle() -> void:
	var battle := _battle(
		[_mon(&"battle_bond", [&"tackle"], &"schoolmon")], [_mon(&"", [&"splash"])]
	)
	_foe(battle).hp = 1
	var told := _turn(battle)
	assert_int(_own(battle).form).is_equal(0)
	assert_array(told).not_contains(["ability 0 battle_bond"])


func test_battle_bond_needs_its_species_to_have_a_form_1() -> void:
	var battle := _bond_battle(&"plainmon")
	_turn(battle)
	assert_int(_own(battle).form).is_equal(0)
	assert_array(_own(battle).types).is_equal([&"normal"])


func test_battle_bond_keeps_its_form_as_it_leaves_standing() -> void:
	var battle := _battle(
		[_mon(&"battle_bond", [&"tackle"], &"schoolmon"), _mon()],
		[_mon(&"", [&"splash"]), _mon(&"", [&"splash"])],
		&"trainer"
	)
	var own := _own(battle)
	_foe(battle).hp = 1
	_turn(battle)
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_int(own.form).is_equal(1)
	assert_array(own.types).is_equal([&"ice"])


func test_battle_bond_knocked_out_in_form_1_is_back_in_form_0_for_good() -> void:
	var battle := _bond_battle()
	var own := _own(battle)
	_turn(battle)
	var bond := BattleField.ability_of(battle, own) as BattleBond
	own.hp = 0
	bond.on_post_damage_death(battle, own, 10, _foe(battle), null)
	assert_int(own.form).is_equal(0)
	assert_array(own.types).is_equal([&"water"])
	own.hp = own.max_hp
	_foe(battle).hp = 0
	bond.on_post_damage_death(battle, _foe(battle), 10, own, null)
	assert_int(own.form).is_equal(0)


func test_battle_bond_knocked_out_otherwise_is_back_in_form_0_once_replaced() -> void:
	var battle := _bond_battle()
	var own := _own(battle)
	_turn(battle)
	var bond := BattleField.ability_of(battle, own) as BattleBond
	bond.on_switch_event(battle, own, _foe(battle))
	assert_int(own.form).is_equal(1)
	own.hp = 0
	bond.on_switch_event(battle, own, own)
	bond.on_switch_event(battle, _foe(battle), _foe(battle))
	assert_int(own.form).is_equal(1)
	assert_bool(bond.spent).is_false()
	bond.on_switch_event(battle, own, _foe(battle))
	assert_int(own.form).is_equal(0)
	assert_bool(bond.spent).is_true()


func test_battle_bond_does_nothing_knocked_out_itself_by_its_blow() -> void:
	var battle := _battle(
		[_mon(&"battle_bond", [&"tackle"], &"schoolmon"), _mon()],
		[_mon(&"", [&"splash"]), _mon(&"", [&"splash"])],
		&"trainer"
	)
	var own := _own(battle)
	var bond := BattleField.ability_of(battle, own) as BattleBond
	own.hp = 0
	_foe(battle).hp = 0
	bond.on_post_damage_death(battle, _foe(battle), 10, own, null)
	assert_int(own.form).is_equal(0)
	assert_bool(bond.spent).is_false()


func test_battle_bond_does_nothing_for_another_s_knock_out() -> void:
	var battle := _bond_battle()
	var own := _own(battle)
	var bond := BattleField.ability_of(battle, own) as BattleBond
	_foe(battle).hp = 0
	bond.on_post_damage_death(battle, _foe(battle), 10, _foe(battle), null)
	assert_int(own.form).is_equal(0)


## The events of one more turn (the player's first move).
func _events_of_turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events
