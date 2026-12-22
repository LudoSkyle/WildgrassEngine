extends GdUnitTestSuite

# The moves of Generations 8 and 9 striking many blows, or drawing two added
# effects: Triple Dive, Population Bomb, Scale Shot, Double Iron Bash, Water
# Shuriken, Triple Arrows (`newer_procedures.gd`).

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")

var _newer: Newer


func before_test() -> void:
	_newer = Newer.new(self)


func after_test() -> void:
	_newer.free_all()


func _minimized(battler: WgBattler) -> void:
	var minimize := WgBattleEffect.new()
	minimize.name = &"minimize"
	battler.add_effect(minimize)


# --- Three blows --------------------------------------------------------------


func test_a_three_hits_move_always_strikes_three_times_its_effectiveness_said_once() -> void:
	_newer.move(&"3hits", &"water", 20)
	var battle := _newer.duel([&"3hits"], &"flamon")
	battle.config.multi_hit_counts.assign([5])
	var events := Newer.turn(battle)
	assert_array(Newer.lost(events, battle.sides[1][0])).has_size(3)
	assert_dict(Newer.values(events, "wg.battle.hit_times")).is_equal({"count": 3, "plural": true})
	assert_int(World.keys(events).count("wg.battle.super_effective.wild")).is_equal(1)


# --- Population Bomb ----------------------------------------------------------


func test_population_bomb_strikes_ten_times_with_the_same_power() -> void:
	_newer.move(&"population_bomb", &"normal", 10, {"accuracy": 0})
	var battle := _newer.duel([&"population_bomb"])
	var events := Newer.turn(battle)
	var lost := Newer.lost(events, battle.sides[1][0])
	assert_array(lost).has_size(10)
	assert_int(lost.max()).is_equal(lost.min())
	assert_dict(Newer.values(events, "wg.battle.hit_times")).is_equal({"count": 10, "plural": true})


func test_population_bomb_draws_its_accuracy_before_each_blow_and_a_miss_ends_it() -> void:
	var bomb := _newer.move(&"population_bomb", &"normal", 10, {"accuracy": 50})
	var counts := {}
	for seed in 40:
		var battle := _newer.duel([&"population_bomb"])
		battle.accuracy_random.seed = seed
		var foe: WgBattler = battle.sides[1][0]
		var events := Newer.play(battle, bomb, [foe])
		var blows := Newer.lost(events, foe).size()
		counts[blows] = true
		assert_array(World.keys(events)).contains(["wg.battle.avoided.wild"])
		foe.hp = foe.max_hp
	assert_bool(counts.has(0) and counts.has(1) and counts.has(2)).is_true()
	assert_bool(counts.has(10)).is_false()


func test_population_bomb_with_skill_link_draws_its_accuracy_once() -> void:
	var bomb := _newer.move(&"population_bomb", &"normal", 10)
	for item: StringName in [&"", &"loaded_dice"]:
		var more := {"ability": &"skill_link", "held_item": item}
		var battle := _newer.duel([&"population_bomb"], &"plainmon", &"plainmon", more)
		bomb.accuracy = 1
		# Its accuracy drawn once, before: its blows ask no more.
		var foe: WgBattler = battle.sides[1][0]
		Newer.procedure(battle, bomb).deal_damage(battle, battle.sides[0][0], bomb, [foe])
		assert_int(battle.blows.size()).is_equal(10)


func test_population_bomb_with_the_loaded_dice_strikes_4_to_10_times_with_no_more_accuracy(
) -> void:
	var bomb := _newer.move(&"population_bomb", &"normal", 10)
	var counts := {}
	var battle := _newer.duel(
		[&"population_bomb"], &"plainmon", &"plainmon", {"held_item": &"loaded_dice"}
	)
	bomb.accuracy = 1
	var foe: WgBattler = battle.sides[1][0]
	for _use in 120:
		battle.blows.clear()
		foe.hp = foe.max_hp
		Newer.procedure(battle, bomb).deal_damage(battle, battle.sides[0][0], bomb, [foe])
		counts[battle.blows.size()] = true
	var drawn := counts.keys()
	drawn.sort()
	assert_array(drawn).is_equal([4, 5, 6, 7, 8, 9, 10])


func test_population_bomb_stops_once_its_target_faints_its_effectiveness_said() -> void:
	_newer.move(&"population_bomb", &"water", 10, {"accuracy": 0})
	var battle := _newer.duel([&"population_bomb"], &"flamon")
	(battle.sides[1][0] as WgBattler).hp = 1
	var events := Newer.turn(battle)
	assert_dict(Newer.values(events, "wg.battle.hit_times")).is_equal({"count": 1, "plural": false})
	assert_array(World.keys(events)).contains(["wg.battle.super_effective.wild"])


# --- Scale Shot ---------------------------------------------------------------


func test_scale_shot_changes_its_user_s_stages_once_after_its_blows() -> void:
	var changes := [{"stat": &"speed", "stages": 1}, {"stat": &"defense", "stages": -1}]
	_newer.move(&"scale_shot", &"dragon", 10, {"stat_changes": changes})
	var battle := _newer.duel([&"scale_shot"])
	battle.config.multi_hit_counts.assign([4])
	var events := Newer.turn(battle)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(Newer.lost(events, foe)).has_size(4)
	assert_int(own.stages[&"speed"]).is_equal(1)
	assert_int(own.stages[&"defense"]).is_equal(-1)
	assert_int(foe.stages.get(&"speed", 0)).is_equal(0)
	assert_int(foe.stages.get(&"defense", 0)).is_equal(0)


# --- Double Iron Bash ---------------------------------------------------------


func test_double_iron_bash_strikes_twice_and_doubles_and_never_misses_a_minimized_target() -> void:
	var bash := _newer.move(&"double_iron_bash", &"steel", 60)
	var battle := _newer.duel([&"double_iron_bash"])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(Newer.lost(Newer.play(battle, bash, [foe]), foe)).has_size(2)
	assert_int(Newer.power(battle, bash)).is_equal(60)
	assert_float(Newer.odds(battle, bash)).is_equal(100.0)
	_minimized(foe)
	assert_int(Newer.power(battle, bash)).is_equal(120)
	assert_float(Newer.odds(battle, bash)).is_equal(-1.0)


# --- Water Shuriken -----------------------------------------------------------


func test_water_shuriken_strikes_as_a_multi_hit_move_but_from_its_form() -> void:
	var star := _newer.move(&"water_shuriken", &"water", 15)
	var battle := _newer.duel([&"water_shuriken"])
	battle.config.multi_hit_counts.assign([5])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_int(Newer.power(battle, star)).is_equal(15)
	assert_array(Newer.lost(Newer.play(battle, star, [foe]), foe)).has_size(5)
	battle.config.form_moves["water_shuriken"] = {"plainmon/1": {"power": 20, "blows": 3}}
	assert_int(Newer.power(battle, star)).is_equal(15)
	own.form = 1
	assert_int(Newer.power(battle, star)).is_equal(20)
	assert_array(Newer.lost(Newer.play(battle, star, [foe]), foe)).has_size(3)
	# The species alone: any form not named.
	battle.config.form_moves["water_shuriken"] = {"plainmon": {"power": 30}}
	assert_int(Newer.power(battle, star)).is_equal(30)
	assert_array(Newer.lost(Newer.play(battle, star, [foe]), foe)).has_size(5)


func test_the_config_gives_water_shuriken_its_form_s_blows() -> void:
	assert_dict(WgBattleConfig.new().form_moves["water_shuriken"]).is_equal(
		{"greninja/1": {"power": 20, "blows": 3}}
	)


# --- Triple Arrows ------------------------------------------------------------


## How many times in 400 Triple Arrows makes its target flinch, lowers its
## Defense, and does both, from a user of `more`.
func _arrows(more := {}) -> Array[int]:
	var arrows := (
		_newer
		. move(
			&"triple_arrows",
			&"fighting",
			1,
			{
				"statuses": [{"status": &"flinch", "chance": 100}],
				"stat_changes": [{"stat": &"defense", "stages": -1}],
			}
		)
	)
	var battle := _newer.duel([&"triple_arrows"], &"plainmon", &"plainmon", more)
	var foe: WgBattler = battle.sides[1][0]
	# Still to act this turn: a flinch counts.
	foe.attack_order = 1
	var found: Array[int] = [0, 0, 0]
	for _use in 400:
		foe.hp = foe.max_hp
		foe.stages[&"defense"] = 0
		Newer.play(battle, arrows, [foe])
		var flinched := foe.effect(&"flinch") != null
		var lowered: bool = foe.stages[&"defense"] == -1
		found[0] += int(flinched)
		found[1] += int(lowered)
		found[2] += int(flinched and lowered)
		foe.effects = foe.effects.filter(
			func(effect: WgBattleEffect) -> bool: return effect.name != &"flinch"
		)
	return found


func test_triple_arrows_draws_its_flinch_and_its_stage_apart() -> void:
	var found := _arrows()
	assert_int(found[0]).is_between(90, 150)
	assert_int(found[1]).is_between(165, 235)
	assert_int(found[2]).is_between(35, 90)


func test_triple_arrows_counts_serene_grace_on_both() -> void:
	var found := _arrows({"ability": &"serene_grace"})
	assert_int(found[0]).is_between(205, 275)
	assert_int(found[1]).is_equal(400)


func test_triple_arrows_draws_for_each_target_apart() -> void:
	var arrows := _newer.move(
		&"triple_arrows", &"fighting", 1, {"stat_changes": [{"stat": &"defense", "stages": -1}]}
	)
	var battle := _newer.battle(
		[_newer.world.make(&"plainmon", [&"triple_arrows"]), _newer.world.make(&"plainmon")],
		[_newer.world.make(&"plainmon"), _newer.world.make(&"plainmon")],
		true
	)
	var alone := 0
	for _use in 60:
		for foe: WgBattler in battle.sides[1]:
			foe.stages[&"defense"] = 0
			foe.hp = foe.max_hp
		Newer.play(battle, arrows, battle.sides[1])
		alone += int(battle.sides[1][0].stages[&"defense"] != battle.sides[1][1].stages[&"defense"])
	assert_int(alone).is_between(15, 45)


# --- The AI -------------------------------------------------------------------


func test_the_ai_weighs_the_blows_each_may_land() -> void:
	var hits := {
		&"3hits": [3.0, 3.0, 3.0],
		&"double_iron_bash": [2.0, 2.0, 2.0],
		&"population_bomb": [6.0, 7.0, 10.0],
		&"scale_shot": [3.1, 4.5, 5.0],
		&"water_shuriken": [3.1, 4.5, 5.0],
	}
	var users := [{}, {"held_item": &"loaded_dice"}, {"ability": &"skill_link"}]
	for id: StringName in hits:
		var used := _newer.move(id, &"normal", 20)
		for index in users.size():
			var battle := _newer.duel([id], &"plainmon", &"plainmon", users[index])
			(
				assert_float(Newer.weight(battle, used, 3))
				. override_failure_message("%s %d" % [id, index])
				. is_equal_approx(Newer.blows_weight(battle, used, hits[id][index], 20), 0.000001)
			)
			assert_dict(battle.procedures.ai_weighing_of(id, 2)).is_empty()


func test_the_ai_weighs_water_shuriken_s_blows_from_its_form() -> void:
	var star := _newer.move(&"water_shuriken", &"water", 15)
	var battle := _newer.duel([&"water_shuriken"])
	battle.config.form_moves["water_shuriken"] = {"plainmon": {"power": 20, "blows": 3}}
	assert_float(Newer.weight(battle, star, 3)).is_equal_approx(
		Newer.blows_weight(battle, star, 3.0, 20), 0.000001
	)
