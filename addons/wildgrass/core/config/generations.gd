## The main games' rules by generation (feature 54): config, field, then its
## value from a generation on, up to the next one listed. A generation's last
## main games decide. A generation before the first listed keeps the engine's
## own value, as one whose sources disagree does. Values are written as in a
## config's JSON file.
extends RefCounted

const FIRST := 4
const LAST := 9

const VALUES: Dictionary[StringName, Dictionary] = {
	&"battle":
	{
		"critical_rates":
		{
			4: [0, 6250, 12500, 25000, 33333, 50000],
			6: [0, 6250, 12500, 50000, 100000],
			7: [0, 4167, 12500, 50000, 100000],
		},
		"critical_factor": {4: 2.0, 6: 1.5},
		"paralysis_speed": {4: 0.25, 7: 0.5},
		"burn_fraction": {4: 8, 7: 16},
		"sleep_min": {4: 2},
		"sleep_max": {4: 5, 5: 4},
		"confusion_chance": {4: 50, 7: 33},
		"multi_hit_counts":
		{
			4: [2, 2, 2, 3, 3, 3, 4, 5],
			5: [2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5],
		},
		"bind_part": {4: 16, 6: 8},
		"binding_band_part": {5: 8, 6: 6},
		"bind_turns": {4: [2, 3, 4, 5], 5: [4, 5]},
		"grip_claw_turns": {4: 5, 5: 7},
		"terrain_boost": {4: 1.5, 8: 1.3},
		"kings_shield_attack": {4: -2, 8: -1},
		"catch_status_rates":
		{
			4:
			{
				"sleep": 2.0,
				"freeze": 2.0,
				"poison": 1.5,
				"toxic": 1.5,
				"burn": 1.5,
				"paralysis": 1.5
			},
			5:
			{
				"sleep": 2.5,
				"freeze": 2.5,
				"poison": 1.5,
				"toxic": 1.5,
				"burn": 1.5,
				"paralysis": 1.5
			},
		},
		"critical_capture_counts": {4: [], 5: [31, 151, 301, 451, 601]},
		"critical_capture_factors": {4: [], 5: [0.5, 1.0, 1.5, 2.0, 2.5]},
		"ev_item_bonus": {4: 4, 7: 8},
	},
	&"party": {"poison_steps": {4: 4, 5: 0}},
	&"encounters":
	{
		"shiny_rate": {4: 8192, 6: 4096},
		"radar_rates":
		{
			4: [28.0, 48.0, 68.0, 88.0],
			6: [23.0, 43.0, 63.0, 83.0],
			8: [53.0, 63.0, 73.0, 83.0],
		},
		# The eighth's own table is not known whole: the sixth's stands for it,
		# as good at a chain of 40, less generous before.
		"radar_shiny_from": {4: 8200, 6: 8100},
	},
	&"rules":
	{
		"shiny_rate": {4: 8192, 6: 4096},
		"scaled_experience": {4: false, 5: true, 6: false, 7: true},
		"trainer_experience": {4: 1.5, 7: 1.0},
		"experience_sharing": {4: "split", 6: "with_item", 8: "always"},
		"caught_experience": {4: false, 6: true},
		"friendship_experience": {4: 1.0, 6: 1.2},
		"evolution_experience": {4: 1.0, 6: 1.2},
		"destiny_knot_values": {4: 0, 6: 5},
		"everstone_chance": {4: 50, 5: 100},
		"hidden_ability_with_ditto": {5: false, 6: true},
		"egg_ball": {4: "poke_ball", 6: "mother", 7: "either"},
		"electric_paralysis_immunity": {4: false, 6: true},
		"grass_powder_immunity": {4: false, 6: true},
		"ghosts_escape": {4: false, 6: true},
		"ability_weather_ends": {4: false, 6: true},
		"gem_factor": {5: 1.5, 6: 1.3},
		"soul_dew_stats": {4: true, 7: false},
		"flavor_berry_part": {4: 8, 7: 2, 8: 3},
		"flavor_berry_at": {4: 0.5, 7: 0.25},
		"snow_warning_snow": {4: false, 9: true},
		"protean_once": {4: false, 9: true},
		"battle_bond_stats": {4: false, 9: true},
		"entry_stage_each_time": {8: true, 9: false},
		"transistor_factor": {8: 1.5, 9: 1.3},
		"disguise_hurts": {7: false, 8: true},
		"moody_accuracy": {4: true, 8: false},
		"intimidate_kept_out": {4: false, 8: true},
		"rattled_by_intimidate": {4: false, 8: true},
		"gale_wings_full_hp": {6: false, 7: true},
		"prankster_dark_immunity": {4: false, 7: true},
		"parental_bond_factor": {6: 0.5, 7: 0.25},
		"net_ball_rate": {4: 3.0, 7: 3.5},
		"repeat_ball_rate": {4: 3.0, 7: 3.5},
		"dusk_ball_rate": {4: 3.5, 7: 3.0},
		"lure_ball_rate": {4: 3.0, 7: 5.0, 8: 3.0},
		"quick_ball_rate": {4: 4.0, 5: 5.0},
		"dream_ball_rate": {5: 1.0, 8: 4.0},
		"timer_ball_step": {4: 0.1, 5: 1229.0 / 4096.0},
		"heavy_ball_weights": {4: [0.0, 204.8, 307.2, 409.6], 7: [0.0, 100.0, 200.0, 300.0]},
		"heavy_ball_added": {4: [-20, 20, 30, 40], 7: [-20, 0, 20, 30]},
	},
}


## Whether the table has `path`, a config's field (`battle.critical_factor`).
static func has(path: String) -> bool:
	var fields: Dictionary = VALUES.get(StringName(path.get_slice(".", 0)), {})
	return path.get_slice_count(".") == 2 and fields.has(path.get_slice(".", 1))


## The fields `generation` gives the config `config_name`, but those named in
## `keep` (`battle.critical_factor`).
static func fields_of(
	config_name: StringName, generation: int, keep: Array[String] = []
) -> Dictionary:
	var found := {}
	var fields: Dictionary = VALUES.get(config_name, {})
	for field: String in fields:
		if "%s.%s" % [config_name, field] in keep:
			continue
		var by_generation: Dictionary = fields[field]
		for from: int in by_generation:
			if from <= generation:
				found[field] = by_generation[from]
	return found
