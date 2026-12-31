extends GdUnitTestSuite

# The rules by generation (feature 54): what each gives the configs, what
# wins over them, and that none given changes nothing.

const World := preload("res://tests/support/walking_world.gd")
const Generation := preload("res://tests/support/generation.gd")
const Generations := preload("res://addons/wildgrass/core/config/generations.gd")

## Each field, then its value in generations 4 to 9.
const BATTLE := {
	"critical_factor": [2.0, 2.0, 1.5, 1.5, 1.5, 1.5],
	"paralysis_speed": [0.25, 0.25, 0.25, 0.5, 0.5, 0.5],
	"burn_fraction": [8, 8, 8, 16, 16, 16],
	"sleep_min": [2, 2, 2, 2, 2, 2],
	"sleep_max": [5, 4, 4, 4, 4, 4],
	"confusion_chance": [50, 50, 50, 33, 33, 33],
	"bind_part": [16, 16, 8, 8, 8, 8],
	"binding_band_part": [6, 8, 6, 6, 6, 6],
	"grip_claw_turns": [5, 7, 7, 7, 7, 7],
	"terrain_boost": [1.5, 1.5, 1.5, 1.5, 1.3, 1.3],
	"kings_shield_attack": [-2, -2, -2, -2, -1, -1],
	"ev_item_bonus": [4, 4, 4, 8, 8, 8],
}
const RULES := {
	"shiny_rate": [8192, 8192, 4096, 4096, 4096, 4096],
	"scaled_experience": [false, true, false, true, true, true],
	"trainer_experience": [1.5, 1.5, 1.5, 1.0, 1.0, 1.0],
	"caught_experience": [false, false, true, true, true, true],
	"friendship_experience": [1.0, 1.0, 1.2, 1.2, 1.2, 1.2],
	"evolution_experience": [1.0, 1.0, 1.2, 1.2, 1.2, 1.2],
	"destiny_knot_values": [0, 0, 5, 5, 5, 5],
	"everstone_chance": [50, 100, 100, 100, 100, 100],
	"hidden_ability_with_ditto": [true, false, true, true, true, true],
	"electric_paralysis_immunity": [false, false, true, true, true, true],
	"grass_powder_immunity": [false, false, true, true, true, true],
	"ghosts_escape": [false, false, true, true, true, true],
	"ability_weather_ends": [false, false, true, true, true, true],
	"gem_factor": [1.3, 1.5, 1.3, 1.3, 1.3, 1.3],
	"soul_dew_stats": [true, true, true, false, false, false],
	"flavor_berry_part": [8, 8, 8, 2, 3, 3],
	"flavor_berry_at": [0.5, 0.5, 0.5, 0.25, 0.25, 0.25],
	"snow_warning_snow": [false, false, false, false, false, true],
	"protean_once": [false, false, false, false, false, true],
	"battle_bond_stats": [false, false, false, false, false, true],
	"entry_stage_each_time": [false, false, false, false, true, false],
	"transistor_factor": [1.3, 1.3, 1.3, 1.3, 1.5, 1.3],
	"disguise_hurts": [true, true, true, false, true, true],
	"moody_accuracy": [true, true, true, true, false, false],
	"intimidate_kept_out": [false, false, false, false, true, true],
	"rattled_by_intimidate": [false, false, false, false, true, true],
	"gale_wings_full_hp": [true, true, false, true, true, true],
	"prankster_dark_immunity": [false, false, false, true, true, true],
	"parental_bond_factor": [0.25, 0.25, 0.5, 0.25, 0.25, 0.25],
	"net_ball_rate": [3.0, 3.0, 3.0, 3.5, 3.5, 3.5],
	"repeat_ball_rate": [3.0, 3.0, 3.0, 3.5, 3.5, 3.5],
	"dusk_ball_rate": [3.5, 3.5, 3.5, 3.0, 3.0, 3.0],
	"lure_ball_rate": [3.0, 3.0, 3.0, 5.0, 3.0, 3.0],
	"quick_ball_rate": [4.0, 5.0, 5.0, 5.0, 5.0, 5.0],
	"dream_ball_rate": [4.0, 1.0, 1.0, 1.0, 4.0, 4.0],
	"experience_sharing":
	[
		WgRulesConfig.Sharing.SPLIT,
		WgRulesConfig.Sharing.SPLIT,
		WgRulesConfig.Sharing.WITH_ITEM,
		WgRulesConfig.Sharing.WITH_ITEM,
		WgRulesConfig.Sharing.ALWAYS,
		WgRulesConfig.Sharing.ALWAYS,
	],
	"egg_ball":
	[
		WgRulesConfig.EggBall.POKE_BALL,
		WgRulesConfig.EggBall.POKE_BALL,
		WgRulesConfig.EggBall.MOTHER,
		WgRulesConfig.EggBall.EITHER,
		WgRulesConfig.EggBall.EITHER,
		WgRulesConfig.EggBall.EITHER,
	],
}

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _config(name: StringName) -> WgConfig:
	return _world.config.get_config(name)


func _rules() -> WgRulesConfig:
	return _config(&"rules") as WgRulesConfig


func _battle() -> WgBattleConfig:
	return _config(&"battle") as WgBattleConfig


func test_each_generation_gives_its_values() -> void:
	for generation: int in range(4, 10):
		Generation.follow(_world, generation)
		for field: String in BATTLE:
			(
				assert_that(_battle().get(field))
				. override_failure_message("%s, %d" % [field, generation])
				. is_equal(BATTLE[field][generation - 4])
			)
		for field: String in RULES:
			(
				assert_that(_rules().get(field))
				. override_failure_message("%s, %d" % [field, generation])
				. is_equal(RULES[field][generation - 4])
			)
		assert_int((_config(&"party") as WgPartyConfig).poison_steps).is_equal(
			4 if generation == 4 else 0
		)
		assert_int((_config(&"encounters") as WgEncountersConfig).shiny_rate).is_equal(
			8192 if generation < 6 else 4096
		)
		assert_int((_config(&"encounters") as WgEncountersConfig).radar_shiny_from).is_equal(
			8200 if generation < 6 else 8100
		)
	assert_array(_world.logged).is_empty()


func test_each_generation_gives_its_lists() -> void:
	var engine := WgBattleConfig.new()
	var old_rates := [0, 6250, 12500, 25000, 33333, 50000]
	var rates := {4: old_rates, 5: old_rates, 6: [0, 6250, 12500, 50000, 100000]}
	for generation: int in range(4, 10):
		Generation.follow(_world, generation)
		var given := _battle()
		assert_array(given.critical_rates).is_equal(
			rates.get(generation, [0, 4167, 12500, 50000, 100000])
		)
		var fourth := generation == 4
		assert_array(given.multi_hit_counts).is_equal(
			[2, 2, 2, 3, 3, 3, 4, 5] if fourth else engine.multi_hit_counts
		)
		assert_array(given.bind_turns).is_equal([2, 3, 4, 5] if fourth else [4, 5])
		assert_array(given.critical_capture_counts).is_equal(
			[] if fourth else engine.critical_capture_counts
		)
		assert_array(given.critical_capture_factors).is_equal(
			[] if fourth else engine.critical_capture_factors
		)
		var statuses := engine.catch_status_rates.duplicate()
		if fourth:
			statuses["sleep"] = 2.0
			statuses["freeze"] = 2.0
		assert_dict(given.catch_status_rates).is_equal(statuses)


func test_no_generation_changes_nothing() -> void:
	for name: StringName in Generations.VALUES:
		var read := _config(name)
		var made: WgConfig = (read.get_script() as GDScript).new()
		for field: String in Generations.VALUES[name]:
			assert_that(read.get(field)).override_failure_message("%s.%s" % [name, field]).is_equal(
				made.get(field)
			)
	assert_int(_rules().generation).is_equal(0)


func test_a_source_wins_over_the_generation_the_game_s_file_over_both() -> void:
	_world.sandbox.write_json("config/battle.json", {"burn_fraction": 4})
	_world.config.add_source(
		&"battle", func() -> Dictionary: return {"burn_fraction": 5, "confusion_chance": 10}
	)
	Generation.follow(_world, 5, {"shiny_rate": 100})
	assert_array([_battle().burn_fraction, _battle().confusion_chance]).is_equal([4, 10])
	assert_float(_battle().critical_factor).is_equal(2.0)
	assert_array([_rules().shiny_rate, _rules().scaled_experience]).is_equal([100, true])


func test_a_field_kept_stays_the_engine_s_an_unknown_one_told() -> void:
	Generation.follow(
		_world, 5, {"keep": ["battle.critical_factor", "rules.shiny_rate", "battle.burn"]}
	)
	assert_array([_battle().critical_factor, _rules().shiny_rate]).is_equal([1.5, 4096])
	assert_int(_battle().confusion_chance).is_equal(50)
	assert_array(_world.logged).is_equal(
		["WARN rules.json: keep: no generation changes 'battle.burn'"]
	)


func test_a_resource_names_the_generation_too() -> void:
	var own := WgRulesConfig.new()
	own.generation = 4
	own.everstone_chance = 70
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "config")
	ResourceSaver.save(own, _world.sandbox.root + "config/rules.tres")
	_world.config._loaded.clear()
	assert_array([_rules().generation, _rules().everstone_chance]).is_equal([4, 70])
	assert_int(_rules().shiny_rate).is_equal(8192)
	assert_int(_battle().sleep_max).is_equal(5)


func test_another_generation_is_told_once_and_taken_as_none() -> void:
	for wrong: int in [-1, 3, 10]:
		_world.logged.clear()
		Generation.follow(_world, wrong)
		assert_int(_rules().generation).is_equal(0)
		assert_float(_battle().critical_factor).is_equal(1.5)
		assert_array(_world.logged).is_equal(
			["WARN rules.json: generation must be 4 to 9, or 0, got %d; using 0" % wrong]
		)


func test_a_rule_out_of_its_bounds_is_told_and_put_back() -> void:
	var rules := WgRulesConfig.new()
	var wrong := {"shiny_rate": 0, "destiny_knot_values": 7, "flavor_berry_part": 0}
	assert_int(rules.load_data(wrong, "rules.json").size()).is_equal(3)
	assert_array([rules.shiny_rate, rules.destiny_knot_values]).is_equal([4096, 5])
	assert_int(rules.flavor_berry_part).is_equal(3)
	assert_int(rules.load_data({"heavy_ball_weights": [0]}, "rules.json").size()).is_equal(1)
	assert_array(rules.heavy_ball_weights).is_equal([0.0, 204.8, 307.2, 409.6])
	assert_array(rules.heavy_ball_added).is_equal([-20, 20, 30, 40])
	assert_int(rules.load_data({"destiny_knot_values": -1}, "rules.json").size()).is_equal(1)
	assert_int(rules.destiny_knot_values).is_equal(5)
