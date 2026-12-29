extends GdUnitTestSuite

# Experience (feature 33, step 3): the reference's formula and its three
# ways of sharing, EVs, friendship, levels gained in battle and their
# events, and the words said.

const World := preload("res://tests/support/battle_world.gd")
const BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")

var _world: World
var _asked: Array = []


func before_test() -> void:
	_asked.clear()
	_world = World.new(self)
	# The foe gives 100 experience per level, 2 attack and 1 speed EV.
	var form := _form(&"flamon")
	form.base_experience = 100
	form.effort.assign({&"attack": 2, &"speed": 1})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _form(species: StringName) -> WgSpeciesForm:
	return _world.species.find(species).forms[0]


## A wild battle started against a level-10 Flamon, its random factor
## 100 %, no critical hit.
func _battle(own: Array, kind := &"wild", foe_moves: Array = [&"splash"]) -> WgBattle:
	var battle := _world.battle(own, [_world.make(&"flamon", foe_moves, 10)], 1, kind)
	battle.config.critical_rates.assign([0])
	return battle


## Each share of the foe's experience: `[species, amount, boosted]`.
func _shares(battle: WgBattle) -> Array:
	return BattleExperience.experience_shares(battle, battle.sides[1][0]).map(
		func(share: Array) -> Array: return [share[0].pokemon.species, share[1], share[2]]
	)


## The foe at 1 HP, knocked out by the first's Tackle: the turn's events.
func _knock_out(battle: WgBattle) -> Array[WgBattleEvent]:
	if battle.active(0) == null:
		battle.start()
	battle.sides[1][0].hp = 1
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	assert_str(battle.result).is_equal("won")
	return events


## `pokemon`'s EVs above 0.
static func _evs(pokemon: WgPokemon) -> Dictionary:
	var found := {}
	for stat: StringName in pokemon.evs:
		if pokemon.evs[stat] > 0:
			found[stat] = pokemon.evs[stat]
	return found


## The events after the foe fainted, a message's key and its values.
static func _after_faint(events: Array[WgBattleEvent]) -> Array:
	var found := []
	var fainted := false
	for event in events:
		if event.kind == &"faint":
			fainted = true
		elif fainted:
			match event.kind:
				&"message":
					found.append([event.key, event.values])
				&"experience", &"level":
					found.append([event.kind, event.battler.pokemon.species, event.from, event.to])
				&"learn":
					found.append([event.kind, event.battler.pokemon.species, event.what])
	return found


func test_a_wild_foe_gives_base_times_level_over_7_to_who_fought_over_14_to_the_others() -> void:
	var battle := _battle([_world.make(&"plainmon"), _world.make(&"aquamon")])
	battle.start()
	# 100 × 10 = 1000: 1000 / 7, 1000 / 14.
	assert_array(_shares(battle)).is_equal([[&"plainmon", 142, false], [&"aquamon", 71, false]])


func test_a_trainer_s_foe_gives_half_more() -> void:
	var battle := _battle([_world.make(&"plainmon"), _world.make(&"aquamon")], &"trainer")
	battle.start()
	assert_array(_shares(battle)).is_equal([[&"plainmon", 214, false], [&"aquamon", 107, false]])


func test_each_multiplier_the_lucky_egg_and_not_caught_boosted() -> void:
	var lucky := _world.make(&"aquamon")
	lucky.held_item = &"lucky_egg"
	var traded := _world.make(&"leafmon")
	traded.caught_by_player = false
	var fond := _world.make(&"mudmon")
	fond.friendship = 201
	var not_fond := _world.make(&"icemon")
	not_fond.friendship = 200
	var evolving := _world.make(&"toximon")
	var own := _world.make(&"plainmon")
	assert_bool(own.caught_by_player).is_true()
	var battle := _battle([own, lucky, traded, fond, not_fond, evolving])
	battle.setup.evolves = func(pokemon: WgPokemon) -> bool: return pokemon == evolving
	battle.start()
	assert_array(_shares(battle)).is_equal(
		[
			[&"plainmon", 142, false],
			[&"aquamon", 107, true],
			[&"leafmon", 107, true],
			[&"mudmon", 85, false],
			[&"icemon", 71, false],
			[&"toximon", 85, false]
		]
	)


func test_the_multipliers_add_up() -> void:
	var own := _world.make(&"plainmon")
	own.held_item = &"lucky_egg"
	own.caught_by_player = false
	own.friendship = 255
	var battle := _battle([own])
	battle.setup.evolves = func(_pokemon: WgPokemon) -> bool: return true
	battle.start()
	# 1000 × 1.5 × 1.5 × 1.2 × 1.2 = 3240; / 7.
	assert_array(_shares(battle)).is_equal([[&"plainmon", 462, true]])


func test_without_the_exp_share_in_the_bag_its_holders_halve_the_others_shares() -> void:
	var holder := _world.make(&"aquamon")
	holder.held_item = &"exp_share"
	var battle := _battle([_world.make(&"plainmon"), holder, _world.make(&"leafmon")])
	battle.start()
	# One holder: who fought 1000 / (7 × 2), the others 1000 / (14 × 2).
	assert_array(_shares(battle)).is_equal(
		[[&"plainmon", 71, false], [&"aquamon", 35, false], [&"leafmon", 35, false]]
	)
	# Who fought and holds it has both.
	var both := _world.make(&"plainmon")
	both.held_item = &"exp_share"
	battle = _battle([both, _world.make(&"leafmon")])
	battle.start()
	assert_array(_shares(battle)).is_equal([[&"plainmon", 106, false], [&"leafmon", 35, false]])


func test_those_that_fought_this_turn_share_their_part() -> void:
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"aquamon"), _world.make(&"leafmon")]
	)
	battle.start()
	# Aquamon fought this turn, then went back.
	battle.sides[0][1].last_battle_turn = battle.turn
	assert_array(_shares(battle)).is_equal(
		[[&"plainmon", 71, false], [&"aquamon", 71, false], [&"leafmon", 71, false]]
	)


func test_with_the_exp_share_in_the_bag_whole_to_who_fought_half_to_the_others() -> void:
	var holder := _world.make(&"aquamon")
	holder.held_item = &"exp_share"
	var battle := _battle([_world.make(&"plainmon"), holder, _world.make(&"leafmon")])
	battle.setup.exp_share = true
	battle.start()
	assert_array(_shares(battle)).is_equal(
		[[&"plainmon", 142, false], [&"aquamon", 71, false], [&"leafmon", 71, false]]
	)


func test_scaled_by_the_levels_over_5_and_10() -> void:
	var battle := _battle([_world.make(&"plainmon"), _world.make(&"aquamon")])
	battle.setup.scaled_experience = true
	battle.start()
	# 1000 × ((2 × 10 + 10) / (10 + 50 + 10)) ^ 2.5 = 120.
	assert_array(_shares(battle)).is_equal([[&"plainmon", 24, false], [&"aquamon", 12, false]])


func test_hard_only_those_that_met_the_foe_or_hold_the_exp_share() -> void:
	var holder := _world.make(&"mudmon")
	holder.held_item = &"exp_share"
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"aquamon"), _world.make(&"leafmon"), holder]
	)
	battle.setup.hard_experience = true
	battle.start()
	assert_array(battle.sides[0][0].met).is_equal([battle.sides[1][0]])
	(battle.sides[0][1] as WgBattler).met.append(battle.sides[1][0])
	assert_array(_shares(battle)).is_equal(
		[[&"plainmon", 71, false], [&"aquamon", 35, false], [&"mudmon", 35, false]]
	)
	# With the Exp. Share in the bag, all of them.
	battle.setup.exp_share = true
	(
		assert_array(_shares(battle).map(func(share: Array) -> StringName: return share[0]))
		. is_equal([&"plainmon", &"aquamon", &"leafmon", &"mudmon"])
	)


func test_none_to_the_fainted_eggs_and_those_at_the_level_limit() -> void:
	var fainted := _world.make(&"aquamon")
	fainted.hp = 0
	var egg := _world.make(&"leafmon")
	egg.steps_left = 100
	var limit := _world.make(&"mudmon", [&"tackle"], 100)
	var battle := _battle([_world.make(&"plainmon"), fainted, egg, limit])
	battle.start()
	assert_array(_shares(battle)).is_equal([[&"plainmon", 142, false]])
	# EVs even at the level limit.
	_knock_out(battle)
	assert_dict(_evs(limit)).is_equal({&"attack": 2, &"speed": 1})
	assert_dict(_evs(fainted)).is_empty()
	assert_dict(_evs(egg)).is_empty()


func test_one_line_each_its_experience_then_each_level_reached_its_moves_to_learn() -> void:
	_form(&"plainmon").moves.assign(
		[
			{"how": &"level", "level": 6, "move": &"growl"},
			{"how": &"level", "level": 6, "move": &"tackle"},
			{"how": &"level", "level": 7, "move": &"bite"}
		]
	)
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	var friendship := own.friendship
	var bench := _world.make(&"aquamon", [&"tackle"], 5)
	var battle := _battle([own, bench])
	var events := _knock_out(battle)
	# Fast growth: 100 at level 5, 172 at 6, 274 at 7.
	(
		assert_array(_after_faint(events))
		. is_equal(
			[
				["wg.battle.fainted.wild", {"pokemon": "Flamon"}],
				["wg.battle.gained", {"pokemon": "Plainmon", "exp": 142, "plural": true}],
				["experience", &"plainmon", 100, 172],
				["level", &"plainmon", 5, 6],
				["learn", &"plainmon", &"growl"],
				["experience", &"plainmon", 172, 242],
				["wg.battle.gained", {"pokemon": "Aquamon", "exp": 71, "plural": true}],
				["experience", &"aquamon", 100, 171],
			]
		)
	)
	assert_array([own.level, own.experience, bench.level, bench.experience]).is_equal(
		[6, 242, 5, 171]
	)
	assert_int(own.friendship).is_equal(friendship + 5)
	assert_array(battle.leveled).is_equal([own])
	# The battler on the field grew too, its moves kept.
	var fighter: WgBattler = battle.sides[0][0]
	assert_array([fighter.level, fighter.max_hp]).is_equal([6, own.max_hp()])
	(
		assert_array(fighter.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle"])
	)


func test_a_foe_gives_once_while_the_battle_goes_on() -> void:
	var own := _world.make(&"plainmon")
	var experience := own.experience
	var battle := _world.battle(
		[own], [_world.make(&"flamon", [&"splash"], 10), _world.make(&"flamon", [&"splash"], 10)]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[1][0].hp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	# The second foe came: the turn's end checked the first again.
	assert_str(battle.result).is_empty()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	assert_int(own.experience - experience).is_equal(142)


func test_a_foe_fainting_loses_no_friendship() -> void:
	var battle := _battle([_world.make(&"plainmon")])
	var foe: WgPokemon = battle.sides[1][0].pokemon
	foe.friendship = 100
	_knock_out(battle)
	assert_int(foe.friendship).is_equal(100)


func test_the_level_events_hold_the_stats_before_and_after() -> void:
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	var before := own.grown_stats()
	var events := _knock_out(_battle([own]))
	var is_level := func(event: WgBattleEvent) -> bool: return event.kind == &"level"
	var level: WgBattleEvent = events.filter(is_level)[0]
	assert_array(level.values["before"]).is_equal(before)
	assert_array(level.values["after"]).is_equal(own.grown_stats())


func test_each_level_event_holds_its_hp_at_that_level() -> void:
	_form(&"flamon").base_experience = 1000
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	own.hp -= 3
	var events := _knock_out(_battle([own]))
	var is_level := func(event: WgBattleEvent) -> bool: return event.kind == &"level"
	var levels := events.filter(is_level)
	assert_int(levels.size()).is_greater(1)
	# Each level's own HP, the 3 lost still lost: not the last level's.
	for level: WgBattleEvent in levels:
		assert_int(level.values["hp"]).is_equal(int(level.values["after"][0]) - 3)


func test_one_point_said_as_one() -> void:
	_form(&"flamon").base_experience = 7
	var battle := _world.battle(
		[_world.make(&"plainmon")], [_world.make(&"flamon", [&"splash"], 1)]
	)
	var events := _knock_out(battle)
	(
		assert_array(
			_after_faint(events).filter(
				func(event: Array) -> bool: return event[0] == "wg.battle.gained"
			)
		)
		. is_equal([["wg.battle.gained", {"pokemon": "Plainmon", "exp": 1, "plural": false}]])
	)


func test_with_the_exp_share_in_the_bag_one_shared_line_for_those_that_did_not_fight() -> void:
	var own := _world.make(&"plainmon")
	own.held_item = &"lucky_egg"
	var battle := _battle([own, _world.make(&"aquamon"), _world.make(&"leafmon")])
	battle.setup.exp_share = true
	var events := _after_faint(_knock_out(battle))
	# 1000 × 1.5 / 7 to who fought; 1000 / 14 to each other.
	(
		assert_array(events.filter(func(event: Array) -> bool: return event[0] is String))
		. is_equal(
			[
				["wg.battle.fainted.wild", {"pokemon": "Flamon"}],
				["wg.battle.gained.boosted", {"pokemon": "Plainmon", "exp": 214, "plural": true}],
				["wg.battle.gained.shared", {}]
			]
		)
	)
	(
		assert_array(
			(
				events
				. filter(func(event: Array) -> bool: return event[0] == "experience")
				. map(func(event: Array) -> Array: return [event[1], event[3] - event[2]])
			)
		)
		. is_equal([[&"plainmon", 214], [&"aquamon", 71], [&"leafmon", 71]])
	)


func test_nothing_gained_without_experience() -> void:
	var own := _world.make(&"plainmon")
	var experience := own.experience
	var battle := _battle([own])
	battle.setup.experience = false
	assert_array(World.keys(_knock_out(battle))).not_contains(["wg.battle.gained"])
	assert_int(own.experience).is_equal(experience)
	assert_dict(_evs(own)).is_empty()


func test_evs_doubled_by_the_macho_brace_and_the_pokerus_a_power_item_s_bonus_added() -> void:
	var braced := _world.make(&"plainmon")
	braced.held_item = &"macho_brace"
	var sick := _world.make(&"aquamon")
	sick.pokerus = 0x13
	sick.held_item = &"macho_brace"
	var powered := _world.make(&"leafmon")
	powered.held_item = &"power_anklet"
	var plain := _world.make(&"mudmon")
	_knock_out(_battle([braced, sick, powered, plain]))
	assert_dict(_evs(braced)).is_equal({&"attack": 4, &"speed": 2})
	assert_dict(_evs(sick)).is_equal({&"attack": 8, &"speed": 4})
	assert_dict(_evs(powered)).is_equal({&"attack": 2, &"speed": 5})
	assert_dict(_evs(plain)).is_equal({&"attack": 2, &"speed": 1})


func test_evs_capped_each_stat_and_the_total_stat_after_stat() -> void:
	var near := _world.make(&"plainmon")
	near.evs.assign({&"attack": 251, &"speed": 100})
	var full := _world.make(&"aquamon")
	full.evs.assign({&"hp": 252, &"defense": 252, &"special_attack": 5})
	_knock_out(_battle([near, full]))
	assert_dict(_evs(near)).is_equal({&"attack": 252, &"speed": 101})
	# 509: the attack takes the last point, the speed none.
	assert_dict(_evs(full)).is_equal(
		{&"hp": 252, &"defense": 252, &"special_attack": 5, &"attack": 1}
	)


## The friendship of a level-5 Pokémon one level up, from `friendship`.
func _friendship_after_level(friendship: int, ball := &"poke_ball", item := &"") -> int:
	_form(&"flamon").base_experience = 7
	var own := _world.make(&"plainmon", [&"tackle"], 5)
	own.experience = 171
	own.friendship = friendship
	own.ball = ball
	own.held_item = item
	_knock_out(_battle([own]))
	assert_int(own.level).is_equal(6)
	return own.friendship


func test_friendship_per_level_5_4_3_one_more_in_a_luxury_ball_half_more_with_a_soothe_bell(
) -> void:
	(
		assert_array(
			[
				_friendship_after_level(0),
				_friendship_after_level(99),
				_friendship_after_level(100),
				_friendship_after_level(199),
				_friendship_after_level(200),
				_friendship_after_level(254)
			]
		)
		. is_equal([5, 104, 104, 203, 203, 255])
	)
	assert_int(_friendship_after_level(50, &"luxury_ball")).is_equal(56)
	assert_int(_friendship_after_level(150, &"poke_ball", &"soothe_bell")).is_equal(156)
	# The bell first, 4 × 1.5, then the ball's 1.
	assert_int(_friendship_after_level(150, &"luxury_ball", &"soothe_bell")).is_equal(157)
	# Nothing gained, the ball adds nothing.
	var rules := WgBattleConfig.new()
	assert_int(BattleExperience.friendship_gained(rules, 0, &"luxury_ball", &"")).is_equal(0)
	assert_int(BattleExperience.friendship_gained(rules, 3, &"luxury_ball", &"")).is_equal(4)


## The friendship of a level-5 Pokémon knocked out by a foe of `level`.
func _friendship_after_fainting(friendship: int, level: int) -> int:
	var own := _world.make(&"plainmon", [&"splash"], 5)
	own.friendship = friendship
	var battle := _world.battle([own], [_world.make(&"flamon", [&"tackle"], level)])
	battle.start()
	battle.sides[0][0].hp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_str(battle.result).is_equal("lost")
	return own.friendship


func test_fainting_takes_1_friendship_5_or_10_against_a_foe_30_levels_higher() -> void:
	(
		assert_array(
			[
				_friendship_after_fainting(100, 34),
				_friendship_after_fainting(100, 35),
				_friendship_after_fainting(199, 35),
				_friendship_after_fainting(200, 35),
				_friendship_after_fainting(0, 35)
			]
		)
		. is_equal([99, 95, 194, 190, 0])
	)


func test_a_foe_knocked_out_at_the_end_of_the_turn_gives_before_its_trainer_sends_the_next(
) -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"], 30)],
		[_world.make(&"flamon", [&"splash"], 10), _world.make(&"flamon", [&"splash"], 10)],
		1,
		&"trainer"
	)
	battle.setup.offers_switch = false
	battle.start()
	var foe := battle.active(1)
	foe.status = &"poison"
	foe.status_effect = WgBattle.STATUS_EFFECTS[&"poison"].new(battle, foe)
	foe.hp = 1
	var shown := World.said(battle.choose(WgBattleChoice.use(0)))
	shown.append_array(World.said(battle.play_turn()))
	var gained := shown.find("wg.battle.gained")
	assert_int(gained).is_greater(shown.find("faint flamon"))
	assert_int(gained).is_less(shown.rfind("send_out flamon"))


## The `battle_experience` hook: 50 to the first alone, what it was given
## kept in `_asked`.
func _fifty(shares: Array, battle: WgBattle, foe: WgBattler) -> Array:
	_asked.append(
		[shares.map(func(share: Array) -> int: return share[1]), battle.result, foe.pokemon.species]
	)
	return [[shares[0][0], 50, false]]


func test_the_battle_experience_hook_changes_who_gains_what_and_its_words() -> void:
	var own := [_world.make(&"plainmon"), _world.make(&"aquamon")]
	var before: Array = own.map(func(one: WgPokemon) -> int: return one.experience)
	_world.hooks.add(&"battle_experience", &"test", _fifty)
	var events := _knock_out(_battle(own))
	assert_array(_asked).is_equal([[[142, 71], &"", &"flamon"]])
	assert_array([own[0].experience - before[0], own[1].experience - before[1]]).is_equal([50, 0])
	var told := events.filter(
		func(event: WgBattleEvent) -> bool: return event.key.begins_with("wg.battle.gained")
	)
	assert_int(told.size()).is_equal(1)
	assert_int(told[0].values["exp"]).is_equal(50)
	# Its EVs stay the engine's.
	assert_dict(_evs(own[1])).is_equal({&"attack": 2, &"speed": 1})


func test_the_battle_experience_hook_is_asked_for_one_knocked_out_by_its_poison() -> void:
	var own := _world.make(&"plainmon", [&"splash"])
	var before := own.experience
	_world.hooks.add(&"battle_experience", &"test", _fifty)
	var battle := _battle([own])
	battle.start()
	var foe := battle.active(1)
	foe.status = &"poison"
	foe.status_effect = WgBattle.STATUS_EFFECTS[&"poison"].new(battle, foe)
	foe.hp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(own.experience - before).is_equal(50)


func test_the_battle_experience_hook_is_not_asked_without_experience() -> void:
	_world.hooks.add(&"battle_experience", &"test", _fifty)
	var battle := _battle([_world.make(&"plainmon")])
	battle.setup.experience = false
	_knock_out(battle)
	assert_array(_asked).is_empty()
