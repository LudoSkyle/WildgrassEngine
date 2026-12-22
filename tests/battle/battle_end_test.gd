extends GdUnitTestSuite

# The battle review's lot 8: what the end of a battle does (Natural Cure,
# Burmy's cloak) and a move with no PP left as it acts.

const World := preload("res://tests/support/battle_world.gd")
const BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")

const RESULTS: Array[StringName] = [&"won", &"fled", &"caught", &"foe_fled", &"lost"]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Burmy, its three cloaks as the reference's forms.
	var burmy := WgSpecies.new()
	burmy.id = &"burmy"
	burmy.name = "Burmy"
	for form_id in 3:
		var form := WgSpeciesForm.new()
		form.form = form_id
		form.types.assign([&"normal"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 50
		form.female_rate = -1.0
		burmy.forms.append(form)
	_world.species.register(burmy)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", species := &"plainmon", known: Array = [&"tackle"]) -> WgPokemon:
	# Form 0: Burmy made with none would wear the cloak of no place, Sandy.
	return _world.make(species, known, 50, {"ability": ability, "form": 0})


## A wild battle started.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	return battle


func test_natural_cure_cures_the_player_s_own_as_a_battle_ends_but_in_a_defeat() -> void:
	for how in RESULTS:
		var on_field := _mon(&"natural_cure")
		var benched := _mon(&"natural_cure")
		var other := _mon()
		var battle := _battle([on_field, benched, other], [_mon()])
		for battler: WgBattler in battle.sides[0]:
			battler.status = &"poison"
		BattleEnd.finish(battle, how)
		var cured := how != &"lost"
		var message := "%s" % how
		assert_bool(on_field.status.is_empty()).override_failure_message(message).is_equal(cured)
		assert_bool(benched.status.is_empty()).override_failure_message(message).is_equal(cured)
		assert_str(other.status).override_failure_message(message).is_equal(&"poison")


func test_natural_cure_at_the_end_is_unsaid_and_unseen() -> void:
	var holder := _mon(&"natural_cure")
	var battle := _battle([holder], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.status = &"burn"
	own.status_count = 2
	var burn: WgBattleEffect = WgBattle.STATUS_EFFECTS[&"burn"].new(battle, own)
	own.status_effect = burn
	battle.events.clear()
	BattleEnd.finish(battle, &"won")
	assert_str(own.status).is_empty()
	assert_int(own.status_count).is_zero()
	assert_object(own.status_effect).is_null()
	assert_bool(burn.is_dead()).is_true()
	var shown := func(event: WgBattleEvent) -> bool: return event.kind == &"status"
	assert_bool(battle.events.any(shown)).is_false()
	assert_array(World.keys(battle.events)).not_contains(["wg.battle.cured.burn"])


func test_natural_cure_at_the_end_leaves_the_ally_s_and_the_foe_s() -> void:
	var ally := _mon(&"natural_cure")
	var foe := _mon(&"natural_cure")
	var battle := _battle([_mon(), ally], [foe])
	(battle.sides[0][1] as WgBattler).trainer_index = 1
	(battle.sides[0][1] as WgBattler).status = &"poison"
	(battle.sides[1][0] as WgBattler).status = &"poison"
	BattleEnd.finish(battle, &"won")
	assert_str((battle.sides[0][1] as WgBattler).status).is_equal(&"poison")
	assert_str((battle.sides[1][0] as WgBattler).status).is_equal(&"poison")


func test_burmy_takes_the_cloak_of_where_it_fought_whatever_the_result() -> void:
	# place, outside: the cloak.
	var cases := [
		[&"grass", false, 0],
		[&"grass", true, 0],
		[&"", true, 0],
		[&"", false, 2],
		[&"cave", false, 1],
		[&"water", true, 1],
		[&"desert", true, 1],
	]
	for case: Array in cases:
		for how in RESULTS:
			var fought := _mon(&"", &"burmy")
			var benched := _mon(&"", &"burmy")
			benched.form = 1 if case[2] != 1 else 0
			var battle := _battle([fought, benched], [_mon()])
			battle.setup.place = case[0]
			battle.setup.outside = case[1]
			BattleEnd.finish(battle, how)
			var message := "%s %s" % [case, how]
			assert_int(fought.form).override_failure_message(message).is_equal(case[2])
			assert_int(benched.form).override_failure_message(message).is_equal(case[2])


func test_burmy_s_cloak_leaves_the_ally_s_the_foe_s_and_other_species() -> void:
	var ally := _mon(&"", &"burmy")
	var foe := _mon(&"", &"burmy")
	var school := _mon(&"", &"schoolmon")
	var battle := _battle([_mon(), ally, school], [foe])
	(battle.sides[0][1] as WgBattler).trainer_index = 1
	battle.setup.place = &"cave"
	BattleEnd.finish(battle, &"won")
	assert_int(ally.form).is_zero()
	assert_int(foe.form).is_zero()
	assert_int(school.form).is_zero()


func test_play_reads_whether_the_map_is_outside() -> void:
	var map := WgMap.new()
	_world.maps.current = map
	var setup := WgBattleSetup.wild([_mon()], [_mon()])
	for outside: bool in [true, false]:
		map.outside = outside
		BattleScenery.fill(_world.battles, setup)
		assert_bool(setup.outside).is_equal(outside)
	_world.maps.current = null
	map.free()


func test_a_move_with_no_pp_left_as_it_acts_fails_unused() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.choose(WgBattleChoice.use(0))
	own.moves[0].pp = 0
	var said := World.keys(battle.play_turn())
	assert_array(said).contains(["wg.battle.no_pp"])
	assert_array(said).not_contains(["wg.battle.used"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(own.moves[0].pp).is_zero()
	assert_int(own.history.size()).is_equal(1)
	assert_bool(own.history[0]["success"]).is_false()


func test_a_move_with_pp_left_as_it_acts_is_used() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.use(0))
	own.moves[0].pp = 1
	var said := World.keys(battle.play_turn())
	assert_array(said).not_contains(["wg.battle.no_pp"])
	assert_array(said).contains(["wg.battle.used"])
	assert_int(own.moves[0].pp).is_zero()


func test_a_jump_kick_with_no_pp_left_fails_without_crashing() -> void:
	var battle := _battle(
		[_mon(&"", &"plainmon", [&"jump_kick"])], [_mon(&"", &"plainmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.use(0))
	own.moves[0].pp = 0
	var said := World.keys(battle.play_turn())
	assert_array(said).contains(["wg.battle.no_pp"])
	assert_array(said).not_contains(["wg.battle.crashed"])
	assert_int(own.hp).is_equal(own.max_hp)


func test_echoed_voice_with_no_pp_left_still_echoes() -> void:
	var battle := _battle(
		[_mon(&"", &"plainmon", [&"echoed_voice"])], [_mon(&"", &"plainmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.use(0))
	own.moves[0].pp = 0
	battle.play_turn()
	var echoes := func(effect: WgBattleEffect) -> bool: return effect.name == &"echoed_voice"
	assert_bool(battle.field_effects.any(echoes)).is_true()
