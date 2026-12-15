extends GdUnitTestSuite

# Whole battles (feature 33): their start, their end, what they keep, a
# fainted Pokémon replaced, moves' procedures and stages, the words of a wild
# one and a trainer's.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


func test_a_battle_starts_with_the_foe_then_the_player_s_first_able_pokemon() -> void:
	var fainted := _world.make(&"aquamon")
	fainted.hp = 0
	var battle := _battle([fainted, _world.make(&"plainmon")], [_world.make(&"flamon")])
	var events := battle.start()
	assert_array(World.said(events)).is_equal(
		["send_out flamon", "wg.wild.appeared", "send_out plainmon", "wg.battle.go"]
	)
	assert_str(events[1].values["name"]).is_equal("Flamon")
	assert_str(events[3].values["pokemon"]).is_equal("Plainmon")
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	assert_dict(battle.needs()).is_equal({"kind": &"choice", "battler": battle.sides[0][1]})


func test_won_once_the_foe_faints_what_the_battle_did_kept() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 100)
	var foe := _world.make(&"flamon", [&"tackle"], 5)
	var battle := _battle([own], [foe])
	battle.start()
	var events := _turn(battle)
	assert_array(World.said(events)).contains(["faint flamon", "wg.battle.fainted.wild"])
	assert_str(battle.result).is_equal("won")
	assert_str(battle.needs()["kind"]).is_equal("none")
	assert_int(own.moves[0].pp).is_equal(9)
	# Nothing more once over.
	assert_array(_turn(battle)).is_empty()


func test_the_party_keeps_its_hp_status_and_pp_and_a_fainted_one_none() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	var second := _world.make(&"aquamon", [&"tackle"], 100)
	var battle := _battle([own, second], [_world.make(&"flamon", [&"tackle"], 99)])
	battle.start()
	BattleStatuses.give_status(battle, battle.sides[0][0], &"poison")
	_turn(battle)
	assert_int(battle.sides[0][0].hp).is_equal(0)
	assert_dict(battle.needs()).is_equal({"kind": &"replace", "position": 0})
	# Its party's Pokémon changes at the end only.
	assert_int(own.hp).is_equal(own.max_hp())
	# The player chooses who replaces it: none else meanwhile.
	assert_array(battle.choose(WgBattleChoice.use(0))).is_empty()
	assert_array(battle.replace(0)).is_empty()
	assert_array(World.said(battle.replace(1))).is_equal(["send_out aquamon", "wg.battle.go"])
	assert_array(battle.replace(0)).is_empty()
	BattleStatuses.give_status(battle, battle.sides[0][1], &"burn")
	battle.sides[0][1].hp -= 7
	battle.choose(WgBattleChoice.run())
	assert_str(battle.result).is_equal("fled")
	assert_array([own.hp, own.status]).is_equal([0, &""])
	assert_array([second.hp, second.status]).is_equal([second.max_hp() - 7, &"burn"])
	assert_int(second.moves[0].pp).is_equal(10)


func test_lost_once_none_can_fight() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	var battle := _battle([own], [_world.make(&"flamon", [&"tackle"], 100)])
	battle.start()
	_turn(battle)
	assert_str(battle.result).is_equal("lost")
	assert_int(own.hp).is_equal(0)


func test_a_fainted_foe_is_replaced_by_its_next_at_the_end_of_turn() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)]
	)
	battle.start()
	var said := World.said(_turn(battle))
	(
		assert_array(said.slice(said.find("faint flamon")))
		. is_equal(
			# The move went through once its foe fell: the screen's bars go.
			[
				"faint flamon",
				"wg.battle.fainted.wild",
				"moved plainmon",
				"send_out aquamon",
				"wg.wild.appeared",
			]
		)
	)
	assert_bool(battle.is_over()).is_false()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	_turn(battle)
	assert_str(battle.result).is_equal("won")


func test_a_move_that_cannot_touch_its_target_has_no_effect() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"spookmon", [&"swords_dance"])]
	)
	battle.start()
	var said := World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_int(battle.sides[1][0].hp).is_equal(battle.sides[1][0].max_hp)


func test_a_missed_move_is_avoided() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"flamon", [&"swords_dance"])]
	)
	battle.start()
	_world.moves.find(&"tackle").accuracy = 1
	var said := World.said(_turn(battle))
	assert_array(said).contains(["wg.battle.avoided.wild"])
	# Only a move gone through takes the screen's bars away: Swords Dance's.
	assert_array(said).contains(["moved flamon"])
	assert_array(said).not_contains(["moved plainmon"])


func test_the_words_of_a_hit() -> void:
	var battle := _battle(
		[_world.make(&"aquamon", [&"water_gun", &"tackle", &"ember"])],
		[_world.make(&"flamon", [&"swords_dance"])]
	)
	battle.start()
	battle.config.critical_rates.assign([100000])
	var events := _turn(battle)
	assert_array(World.said(events)).contains(
		["hp flamon", "wg.battle.critical", "wg.battle.super_effective.wild"]
	)
	var hits := [_hp(events)]
	battle.config.critical_rates.assign([24, 8, 2, 1])
	var hp := _hp(_turn(battle, WgBattleChoice.use(1)))
	assert_int(hp.from - hp.to).is_greater(0)
	assert_object(hp.battler).is_same(battle.sides[1][0])
	hits.append(hp)
	hits.append(_hp(_turn(battle, WgBattleChoice.use(2))))
	# The screen sounds the hit by its kind.
	(
		assert_array(hits.map(func(event: WgBattleEvent) -> StringName: return event.what))
		. is_equal([&"very_effective", &"effective", &"not_very_effective"])
	)


func test_stat_moves_on_the_target_or_the_user_with_their_words() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"growl", &"swords_dance", &"power_up_punch"])],
		[_world.make(&"flamon", [&"tackle"])]
	)
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"speed"] = 1
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.stat.attack.fell.wild"])
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	assert_array(World.keys(_turn(battle, WgBattleChoice.use(1)))).contains(
		["wg.battle.stat.attack.rose_sharply"]
	)
	assert_array(World.keys(_turn(battle, WgBattleChoice.use(2)))).contains(
		["wg.battle.stat.attack.rose"]
	)
	own.stages[&"attack"] = 5
	assert_array(World.keys(_turn(battle, WgBattleChoice.use(1)))).contains(
		["wg.battle.stat.attack.rose"]
	)
	assert_int(own.stages[&"attack"]).is_equal(6)
	assert_array(World.keys(_turn(battle, WgBattleChoice.use(1)))).contains(
		["wg.battle.stat.attack.max"]
	)
	foe.stages[&"attack"] = -6
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.stat.attack.min.wild"])


func test_a_trainer_s_pokemon_has_its_own_words() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5)],
		&"trainer"
	)
	battle.start()
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.used", "wg.battle.fainted.foe"])


func test_a_procedure_the_engine_has_not_yet_hits_or_fails_logged_once() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"odd_dance", &"zap_cannon"])],
		[_world.make(&"plainmon", [&"growl"])]
	)
	battle.start()
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.used", "wg.battle.failed"])
	_turn(battle)
	_turn(battle, WgBattleChoice.use(1))
	assert_int(foe.hp).is_less(foe.max_hp)
	var warned := _world.logged.filter(
		func(line: String) -> bool: return line.contains("no move procedure")
	)
	assert_array(warned).has_size(2)
	assert_str(warned[0]).contains("'odd'").contains("it fails")
	assert_str(warned[1]).contains("'zap'").contains("it hits as basic")


func test_a_game_s_procedure_wins_over_the_engine_s() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"splash"])], [_world.make(&"plainmon", [&"growl"])]
	)
	_world.battles.register_procedure(
		&"splash", load("res://addons/wildgrass/battle/procedures/failing.gd")
	)
	battle.start()
	_turn(battle)
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("no move procedure")
			)
		)
		. is_empty()
	)


func test_the_studio_names_of_the_procedures_lose_their_prefix() -> void:
	assert_object(_world.battles.procedure_for(_world.moves.find(&"power_up_punch"))).is_not_null()
	(
		assert_str(
			(
				_world
				. battles
				. procedure_for(_world.moves.find(&"power_up_punch"))
				. get_script()
				. resource_path
			)
		)
		. ends_with("self_stat.gd")
	)
	(
		assert_str(
			_world.battles.procedure_for(_world.moves.find(&"growl")).get_script().resource_path
		)
		. ends_with("move_procedure.gd")
	)
	(
		assert_str(
			_world.battles.procedure_for(_world.moves.find(&"tackle")).get_script().resource_path
		)
		. ends_with("basic.gd")
	)


func test_the_same_seed_plays_the_same_battle() -> void:
	var played: Array[Array] = []
	for _time in 2:
		var battle := _world.battle(
			[_world.make(&"plainmon", [&"tackle", &"bite"])],
			[_world.make(&"flamon", [&"tackle", &"ember"])],
			7
		)
		var events := battle.start()
		while not battle.is_over() and battle.turn < 30:
			events.append_array(_turn(battle, WgBattleChoice.use(battle.turn % 2)))
		played.append(events.map(func(event: WgBattleEvent) -> String: return str(event)))
	assert_array(played[0]).is_equal(played[1])
	assert_bool(played[0].size() > 10).is_true()


## The key sending the player's Pokémon out against a foe of `foe_hp` HP
## out of 100.
func _go_word(foe_hp: int) -> String:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon", [&"swords_dance"])])
	battle.sides[1][0].max_hp = 100
	battle.sides[1][0].hp = foe_hp
	var said := World.keys(battle.start())
	return said[said.size() - 1].trim_prefix("wg.battle.")


func test_go_s_words_by_the_foe_s_hp_share() -> void:
	var words := [100, 70, 69, 40, 39, 25, 24, 10, 9, 1].map(_go_word)
	assert_array(words).is_equal(
		[
			"go",
			"go",
			"go.in_charge",
			"go.in_charge",
			"go.for_it",
			"go.for_it",
			"go.little_more",
			"go.little_more",
			"go.weak",
			"go.weak"
		]
	)


## The key calling the player's Pokémon back once the foe, of 100 HP, went
## from `from_hp` to `to_hp` since it came out.
func _come_back_word(from_hp: int, to_hp: int) -> String:
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"aquamon")],
		[_world.make(&"flamon", [&"swords_dance"])]
	)
	battle.sides[1][0].max_hp = 100
	battle.sides[1][0].hp = from_hp
	battle.start()
	battle.sides[1][0].hp = to_hp
	var said := World.keys(_turn(battle, WgBattleChoice.switch_to(1)))
	return said[0].trim_prefix("wg.battle.")


func test_come_back_s_words_by_the_foe_s_hp_taken_since_it_came_out() -> void:
	var hps := [
		[100, 100],
		[100, 99],
		[100, 76],
		[100, 75],
		[100, 51],
		[100, 50],
		[100, 31],
		[100, 30],
		[60, 35],
		[60, 60],
	]
	var words := hps.map(func(hp: Array) -> String: return _come_back_word(hp[0], hp[1]))
	assert_array(words).is_equal(
		[
			"come_back.switch",
			"come_back",
			"come_back",
			"come_back.enough",
			"come_back.enough",
			"come_back.ok",
			"come_back.ok",
			"come_back.good_job",
			"come_back.enough",
			"come_back.switch"
		]
	)


## The first `hp` event of `events`.
func _hp(events: Array[WgBattleEvent]) -> WgBattleEvent:
	return events.filter(func(event: WgBattleEvent) -> bool: return event.kind == &"hp")[0]
