## A world for battles' tests (feature 33): a few types, species and moves,
## every stat at 120 on level 50 (base 100, IVs 31, no EV, a neutral
## nature), and battles made from them.
extends "res://tests/support/walking_world.gd"

## Each type -> what it hits harder or softer.
const TYPES := {
	&"normal": {&"ghost": 0.0, &"rock": 0.5},
	&"fire": {&"grass": 2.0, &"water": 0.5, &"fire": 0.5, &"ice": 2.0},
	&"water": {&"fire": 2.0, &"grass": 0.5, &"water": 0.5},
	&"grass": {&"water": 2.0, &"fire": 0.5, &"grass": 0.5},
	&"electric": {&"water": 2.0, &"ground": 0.0, &"electric": 0.5},
	&"ground": {&"electric": 2.0, &"grass": 0.5, &"flying": 0.0},
	&"ghost": {&"normal": 0.0, &"ghost": 2.0},
	&"poison": {&"grass": 2.0, &"poison": 0.5, &"steel": 0.0},
	&"steel": {},
	&"ice": {&"grass": 2.0},
	&"rock": {},
	&"flying": {},
	&"fighting": {&"ghost": 0.0},
	&"psychic": {},
	&"dragon": {},
	&"bug": {},
}
## Species -> its types; every base stat 100.
const SPECIES := {
	&"plainmon": [&"normal"],
	&"flamon": [&"fire"],
	&"aquamon": [&"water"],
	&"leafmon": [&"grass"],
	&"sparkmon": [&"electric"],
	&"mudmon": [&"ground"],
	&"spookmon": [&"ghost"],
	&"toximon": [&"poison"],
	&"ironmon": [&"steel"],
	&"icemon": [&"ice"],
	&"bushmon": [&"grass", &"water"],
	&"reedmon": [&"water", &"grass"],
	&"birdmon": [&"flying"],
	&"crowmon": [&"normal", &"flying"],
	&"shademon": [&"ghost", &"rock"],
}


func _init(parent: Node, map_config := {}) -> void:
	super(parent, map_config)
	for type_id: StringName in TYPES:
		var type := WgType.new()
		type.id = type_id
		type.name = String(type_id)
		type.damage.assign(TYPES[type_id])
		types.register(type)
	for species_id: StringName in SPECIES:
		var species_made := WgSpecies.new()
		species_made.id = species_id
		species_made.name = String(species_id).capitalize()
		var form := WgSpeciesForm.new()
		form.types.assign(SPECIES[species_id])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100
		form.female_rate = -1.0
		species_made.forms.append(form)
		species.register(species_made)
	# Two forms, as Wishiwashi's (Schooling, step 6d''): a school stronger,
	# heavier, of another type.
	var school := WgSpecies.new()
	school.id = &"schoolmon"
	school.name = "Schoolmon"
	for form_id in 2:
		var shape := WgSpeciesForm.new()
		shape.form = form_id
		shape.types.assign([&"water"] if form_id == 0 else [&"ice"])
		for stat in WgPokemon.STATS:
			shape.base_stats[stat] = 50
		if form_id == 1:
			shape.base_stats[&"attack"] = 200
			shape.base_stats[&"defense"] = 200
		shape.weight = 0.3 if form_id == 0 else 78.6
		shape.female_rate = -1.0
		school.forms.append(shape)
	species.register(school)
	var nature := WgNature.new()
	nature.id = &"hardy"
	natures.register(nature)
	_move(&"tackle", &"normal", WgMove.Category.PHYSICAL, 40)
	_move(&"slash", &"normal", WgMove.Category.PHYSICAL, 40, {"critical_rate": 2})
	_move(&"quick_attack", &"normal", WgMove.Category.PHYSICAL, 40, {"priority": 1})
	_move(
		&"ember",
		&"fire",
		WgMove.Category.SPECIAL,
		40,
		{"effect_chance": 10, "statuses": [{"status": &"burn", "chance": 100}]}
	)
	_move(&"water_gun", &"water", WgMove.Category.SPECIAL, 40)
	_move(&"thunder_shock", &"electric", WgMove.Category.SPECIAL, 40)
	_move(
		&"mud_slap",
		&"ground",
		WgMove.Category.SPECIAL,
		20,
		{"effect_chance": 100, "stat_changes": [{"stat": &"accuracy", "stages": -1}]}
	)
	_move(
		&"bite",
		&"normal",
		WgMove.Category.PHYSICAL,
		60,
		{"effect_chance": 30, "statuses": [{"status": &"flinch", "chance": 100}]}
	)
	_move(
		&"tri_attack",
		&"normal",
		WgMove.Category.SPECIAL,
		80,
		{
			"effect": &"tri_attack",
			"effect_chance": 20,
			"statuses":
			[
				{"status": &"burn", "chance": 33},
				{"status": &"freeze", "chance": 33},
				{"status": &"paralysis", "chance": 34}
			]
		}
	)
	_move(
		&"power_up_punch",
		&"normal",
		WgMove.Category.PHYSICAL,
		40,
		{"effect": &"self_stat", "stat_changes": [{"stat": &"attack", "stages": 1}]}
	)
	_move(
		&"growl",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{"effect": &"stat", "stat_changes": [{"stat": &"attack", "stages": -1}]}
	)
	_move(
		&"swords_dance",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{
			"effect": &"stat",
			"accuracy": 0,
			"target": &"user",
			"stat_changes": [{"stat": &"attack", "stages": 2}]
		}
	)
	_move(
		&"thunder_wave",
		&"electric",
		WgMove.Category.STATUS,
		0,
		{"effect": &"status", "accuracy": 90, "statuses": [{"status": &"paralysis", "chance": 100}]}
	)
	_move(
		&"poison_powder",
		&"poison",
		WgMove.Category.STATUS,
		0,
		{
			"effect": &"status",
			"accuracy": 75,
			"flags": [&"powder"],
			"statuses": [{"status": &"poison", "chance": 100}]
		}
	)
	_move(
		&"toxic",
		&"poison",
		WgMove.Category.STATUS,
		0,
		{"effect": &"status", "accuracy": 90, "statuses": [{"status": &"toxic", "chance": 100}]}
	)
	_move(
		&"will_o_wisp",
		&"fire",
		WgMove.Category.STATUS,
		0,
		{"effect": &"status", "accuracy": 85, "statuses": [{"status": &"burn", "chance": 100}]}
	)
	_move(
		&"hypnosis",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{"effect": &"status", "accuracy": 60, "statuses": [{"status": &"sleep", "chance": 100}]}
	)
	_move(
		&"confuse_ray",
		&"ghost",
		WgMove.Category.STATUS,
		0,
		{"effect": &"status", "statuses": [{"status": &"confusion", "chance": 100}]}
	)
	_move(
		&"ice_beam",
		&"ice",
		WgMove.Category.SPECIAL,
		90,
		{"effect_chance": 10, "statuses": [{"status": &"freeze", "chance": 100}]}
	)
	_move(&"freeze_dry", &"ice", WgMove.Category.SPECIAL, 70)
	_move(&"flame_wheel", &"fire", WgMove.Category.PHYSICAL, 60, {"flags": [&"thaws"]})
	_move(
		&"rest_up",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{
			"effect": &"self_status",
			"accuracy": 0,
			"target": &"user",
			"statuses": [{"status": &"sleep", "chance": 100}]
		}
	)
	_move(
		&"yawn",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{"effect": &"yawn", "accuracy": 0, "flags": [&"protectable", &"reflectable"]}
	)
	_move(
		&"rest",
		&"psychic",
		WgMove.Category.STATUS,
		0,
		{"effect": &"rest", "accuracy": 0, "target": &"user", "flags": [&"heal"]}
	)
	_move(
		&"splash",
		&"water",
		WgMove.Category.STATUS,
		0,
		{"effect": &"splash", "accuracy": 0, "target": &"user"}
	)
	_move(&"zap_cannon", &"electric", WgMove.Category.SPECIAL, 40, {"effect": &"zap"})
	_move(&"snore", &"normal", WgMove.Category.SPECIAL, 50, {"effect": &"snore"})
	_move(&"double_slap", &"normal", WgMove.Category.PHYSICAL, 15, {"effect": &"multi_hit"})
	_move(&"bullet_seed", &"grass", WgMove.Category.PHYSICAL, 25, {"effect": &"multi_hit"})
	_move(&"double_kick", &"normal", WgMove.Category.PHYSICAL, 30, {"effect": &"2hits"})
	_move(&"double_edge", &"normal", WgMove.Category.PHYSICAL, 120, {"effect": &"recoil"})
	_main_games_moves()
	_move(&"ram_charge", &"normal", WgMove.Category.PHYSICAL, 90, {"effect": &"recoil"})
	var drain := {"effect": &"absorb", "flags": [&"heal"]}
	_move(&"giga_drain", &"grass", WgMove.Category.SPECIAL, 75, drain)
	_move(&"draining_kiss", &"normal", WgMove.Category.SPECIAL, 50, drain)
	_move(
		&"dream_eater",
		&"psychic",
		WgMove.Category.SPECIAL,
		100,
		drain.merged({"effect": &"dream_eater"}, true)
	)
	_move(&"facade", &"normal", WgMove.Category.PHYSICAL, 40, {"effect": &"facade"})
	_power_doubled_moves()
	_power_from_moves()
	_blows_taken_moves()
	_history_moves()
	_in_a_row_moves()
	_drawn_moves()
	_item_type_moves()
	_stat_and_type_quirk_moves()
	_gated_moves()
	_sure_effect_moves()
	_place_moves()
	_held_item_moves()
	_forced_row_moves()
	_order_moves()
	_procedure_moves()
	_hindrance_moves()
	_side_moves()
	_weather_moves()
	_switch_moves()
	_ability_moves()


## Moves of step 5's damage procedures, each of its procedure.
func _procedure_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	for made: Array in [
		[&"stomp", &"normal", physical, 65, &"stomp"],
		[&"full_crit", &"normal", physical, 60, &"full_crit"],
		[&"sacred_sword", &"normal", physical, 90, &"sacred_sword"],
		[&"psyshock", &"normal", special, 80, &"psyshock"],
		[&"false_swipe", &"normal", physical, 40, &"false_swipe"],
		[&"sonic_boom", &"normal", special, 0, &"fixed_damage"],
		[&"odd_boom", &"fire", special, 0, &"fixed_damage"],
		[&"seismic_toss", &"normal", physical, 0, &"hp_eq_level"],
		[&"super_fang", &"normal", physical, 0, &"super_fang"],
		[&"guillotine", &"normal", physical, 0, &"ohko"],
		[&"sheer_cold", &"ice", special, 0, &"ohko"],
		[&"flail", &"normal", physical, 0, &"flail"],
		[&"eruption", &"fire", special, 150, &"eruption"],
		[&"wring_out", &"normal", special, 0, &"wring_out"],
		[&"low_kick", &"normal", physical, 0, &"low_kick"],
		[&"heavy_slam", &"normal", physical, 0, &"heavy_slam"],
		[&"stored_power", &"normal", special, 20, &"stored_power"],
		[&"hidden_power", &"normal", special, 60, &"hidden_power"],
		[&"punishment", &"normal", physical, 0, &"stored_power"],
		[&"jump_kick", &"normal", physical, 100, &"jump_kick"],
		[&"explosion", &"normal", physical, 250, &"explosion"],
		[&"fly", &"normal", physical, 90, &"2turns"],
		[&"dig", &"normal", physical, 80, &"2turns"],
		[&"bounce", &"flying", physical, 85, &"2turns"],
		[&"dive", &"water", physical, 80, &"2turns"],
		[&"gust", &"flying", special, 40, &""],
		[&"twister", &"dragon", special, 40, &""],
		[&"surf", &"water", special, 90, &""],
		[&"skull_bash", &"normal", physical, 130, &"2turns"],
		[&"earthquake", &"ground", physical, 100, &""],
		[&"hyper_beam", &"normal", special, 150, &"reload"],
		[&"outrage", &"normal", physical, 120, &"outrage"],
		[&"thrash", &"normal", physical, 120, &"thrash"],
		[&"future_sight", &"normal", special, 120, &"future_sight"],
	]:
		_move(made[0], made[1], made[2], made[3], {"effect": made[4]})
	_move(
		&"fire_fang",
		&"fire",
		physical,
		65,
		{
			"effect": &"a_fang",
			"effect_chance": 100,
			"statuses": [{"status": &"burn", "chance": 100}]
		}
	)


func _move(
	id: StringName, type: StringName, category: WgMove.Category, power: int, more := {}
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = type
	move.category = category
	move.power = power
	move.accuracy = 100
	move.pp = 10
	for key: String in more:
		# A typed array takes a plain one only by `assign`: `set` would drop it.
		if move.get(key) is Array:
			(move.get(key) as Array).assign(more[key])
		else:
			move.set(key, more[key])
	moves.register(move)


## Moves whose power doubles on a test (design 41, batch 2).
func _power_doubled_moves() -> void:
	var special := WgMove.Category.SPECIAL
	var physical := WgMove.Category.PHYSICAL
	_move(&"brine", &"water", special, 65, {"effect": &"brine"})
	_move(&"venoshock", &"poison", special, 65, {"effect": &"venoshock"})
	_move(&"hex", &"ghost", special, 65, {"effect": &"hex"})
	_move(&"smelling_salts", &"normal", physical, 70, {"effect": &"smelling_salt"})
	_move(&"wake_up_slap", &"fighting", physical, 70, {"effect": &"wakeup_slap"})


## Moves whose power comes from a stat, the friendship or the held item
## (design 41, batch 3).
func _power_from_moves() -> void:
	var special := WgMove.Category.SPECIAL
	var physical := WgMove.Category.PHYSICAL
	_move(&"electro_ball", &"electric", special, 0, {"effect": &"electro_ball"})
	_move(&"gyro_ball", &"steel", physical, 0, {"effect": &"gyro_ball"})
	_move(&"return", &"normal", physical, 0, {"effect": &"return"})
	_move(&"frustration", &"normal", physical, 0, {"effect": &"frustration"})
	_move(&"acrobatics", &"flying", physical, 55, {"effect": &"acrobatics"})


## Moves whose power doubles on the damage taken or the order (design 41,
## batch 4).
func _blows_taken_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	_move(&"assurance", &"dark", physical, 60, {"effect": &"assurance"})
	_move(&"avalanche", &"ice", physical, 60, {"effect": &"avalanche", "priority": -4})
	_move(&"revenge", &"fighting", physical, 60, {"effect": &"revenge", "priority": -4})
	_move(&"payback", &"dark", physical, 50, {"effect": &"payback"})
	_move(&"retaliate", &"normal", physical, 70, {"effect": &"retaliate"})


## The moves that read the move history (design 41, batch 5).
func _history_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	_move(&"stomping_tantrum", &"ground", physical, 75, {"effect": &"stomping_tantrum"})
	_move(&"last_resort", &"normal", physical, 140, {"effect": &"last_resort"})
	_move(&"fusion_flare", &"fire", WgMove.Category.SPECIAL, 100, {"effect": &"fusion_flare"})
	_move(&"fusion_bolt", &"electric", physical, 100, {"effect": &"fusion_bolt"})


## The moves whose power or stage comes from uses in a row (design 41,
## batch 6).
func _in_a_row_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	_move(&"fury_cutter", &"bug", physical, 40, {"effect": &"fury_cutter"})
	_move(&"echoed_voice", &"normal", WgMove.Category.SPECIAL, 40, {"effect": &"echo"})
	_move(&"rage", &"normal", physical, 20, {"effect": &"rage"})


## Damage set by the move, or power known only during the use (design 41,
## batch 7), as Studio's.
func _drawn_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	_move(&"psywave", &"psychic", special, 0, {"effect": &"psywave"})
	_move(&"endeavor", &"normal", physical, 0, {"effect": &"endeavor"})
	_move(&"final_gambit", &"fighting", special, 0, {"effect": &"final_gambit"})
	_move(&"trump_card", &"normal", special, 0, {"effect": &"trump_card", "pp": 5})
	_move(&"magnitude", &"ground", physical, 0, {"effect": &"magnitude"})
	_move(&"triple_kick", &"fighting", physical, 10, {"effect": &"triple_kick", "accuracy": 90})
	_move(&"present", &"normal", physical, 0, {"effect": &"present", "accuracy": 90})


## Moves of the type of the held item or the user (design 41, batch 8), as
## Studio's.
func _item_type_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	_move(&"judgment", &"normal", special, 100, {"effect": &"judgment"})
	_move(&"multi_attack", &"normal", physical, 90, {"effect": &"multi_attack"})
	_move(&"revelation_dance", &"normal", special, 90, {"effect": &"revelation_dance"})
	_move(&"natural_gift", &"normal", physical, 0, {"effect": &"natural_gift"})
	_move(&"techno_blast", &"normal", special, 120, {"effect": &"techno_blast"})


## Moves with the target's or the higher stat, a second type, or an extra
## after the blow (design 41, batch 9), as Studio's.
func _stat_and_type_quirk_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	_move(&"foul_play", &"dark", physical, 95, {"effect": &"foul_play"})
	_move(&"photon_geyser", &"psychic", special, 100, {"effect": &"photon_geyser"})
	_move(&"flying_press", &"fighting", physical, 100, {"effect": &"flying_press", "accuracy": 95})
	_move(&"fell_stinger", &"bug", physical, 50, {"effect": &"fell_stinger"})
	_move(&"flame_burst", &"fire", special, 70, {"effect": &"flame_burst"})
	var asleep := [{"status": &"sleep", "chance": 10}]
	var song := {"effect": &"relic_song", "effect_chance": 10, "statuses": asleep}
	_move(&"relic_song", &"normal", special, 75, song.merged({"flags": [&"sound"]}))


## Moves that fail before their blow on a test (design 41, batch 10), as
## Studio's.
func _gated_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	_move(&"sucker_punch", &"dark", physical, 70, {"effect": &"sucker_punch", "priority": 1})
	var spread := {"effect": &"synchronoise", "target": &"adjacent_all_pokemon"}
	_move(&"synchronoise", &"psychic", special, 120, spread)
	var flinch := [{"status": &"flinch", "chance": 100}]
	var first := {"effect": &"fake_out", "priority": 3, "effect_chance": 100, "statuses": flinch}
	_move(&"fake_out", &"normal", physical, 40, first)
	_move(&"burn_up", &"fire", special, 130, {"effect": &"burn_up"})


## Moves of a sure effect (design 41, batch 11): Feint, Hyperspace Hole,
## Throat Chop, Core Enforcer, Spectral Thief, Knock Off, Incinerate.
func _sure_effect_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	var hit := [&"contact", &"protectable"]
	_move(&"feint", &"normal", physical, 30, {"effect": &"feint", "priority": 2})
	var hole := {"effect": &"hyperspace_hole", "accuracy": 0, "flags": [&"bypasses_substitute"]}
	_move(&"hyperspace_hole", &"psychic", special, 80, hole)
	_move(&"throat_chop", &"dark", physical, 80, {"effect": &"throat_chop", "flags": hit})
	var core := {"effect": &"core_enforcer", "flags": [&"protectable"]}
	_move(&"core_enforcer", &"dragon", special, 100, core)
	var thief := {"effect": &"spectral_thief", "flags": hit + [&"bypasses_substitute"]}
	_move(&"spectral_thief", &"ghost", physical, 90, thief)
	_move(&"knock_off", &"dark", physical, 65, {"effect": &"knock_off", "flags": hit})
	var fire := {"effect": &"incinerate", "target": &"adjacent_all_foe", "flags": [&"protectable"]}
	_move(&"incinerate", &"fire", special, 60, fire)


## Moves of a sure effect by the target or the place (design 41, batch 12):
## Pollen Puff, Sparkling Aria, Plasma Fists, Secret Power.
func _place_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	_move(
		&"pollen_puff", &"bug", special, 90, {"effect": &"pollen_puff", "flags": [&"protectable"]}
	)
	var song := {
		"effect": &"sparkling_aria",
		"target": &"adjacent_all_pokemon",
		"flags": [&"sound", &"bypasses_substitute", &"protectable"]
	}
	_move(&"sparkling_aria", &"water", special, 90, song)
	var fists := {"effect": &"plasma_fists", "flags": [&"protectable", &"punch"]}
	_move(&"plasma_fists", &"electric", physical, 100, fists)
	var secret := {"effect": &"secret_power", "effect_chance": 30, "flags": [&"protectable"]}
	_move(&"secret_power", &"normal", physical, 70, secret)


## Held-item moves (design 41, batch 13): Fling, Bestow, Recycle, Belch.
func _held_item_moves() -> void:
	var status := WgMove.Category.STATUS
	_move(
		&"fling",
		&"dark",
		WgMove.Category.PHYSICAL,
		0,
		{"effect": &"fling", "flags": [&"protectable"]}
	)
	var gift := {"effect": &"bestow", "accuracy": 0, "flags": [&"bypasses_substitute"]}
	_move(&"bestow", &"normal", status, 0, gift)
	_move(
		&"recycle", &"normal", status, 0, {"effect": &"recycle", "accuracy": 0, "target": &"user"}
	)
	var burp := {"effect": &"belch", "flags": [&"protectable"]}
	_move(&"belch", &"poison", WgMove.Category.SPECIAL, 120, burp)


## Forced uses in a row (design 41, batch 14): Rollout, Ice Ball, Uproar,
## Bide, and Defense Curl.
func _forced_row_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var hit := [&"contact", &"protectable"]
	_move(&"rollout", &"rock", physical, 30, {"effect": &"rollout", "flags": hit})
	_move(&"ice_ball", &"ice", physical, 30, {"effect": &"ice_ball", "flags": hit})
	var loud := {
		"effect": &"uproar",
		"target": &"random_foe",
		"flags": [&"protectable", &"sound", &"bypasses_substitute"],
	}
	_move(&"uproar", &"normal", WgMove.Category.SPECIAL, 90, loud)
	var wait := {"effect": &"bide", "accuracy": 0, "priority": 1, "flags": hit}
	_move(&"bide", &"normal", physical, 0, wait)
	var curl := {
		"effect": &"self_stat",
		"accuracy": 0,
		"target": &"user",
		"stat_changes": [{"stat": &"defense", "stages": 1}],
	}
	_move(&"defense_curl", &"normal", WgMove.Category.STATUS, 0, curl)


## Moves changing the turn's order (design 41, batch 15): Pursuit, Round,
## After You, Quash, Instruct.
func _order_moves() -> void:
	var status := WgMove.Category.STATUS
	var hit := {"effect": &"pursuit", "flags": [&"contact", &"protectable"]}
	_move(&"pursuit", &"normal", WgMove.Category.PHYSICAL, 40, hit)
	var song := {"effect": &"round", "flags": [&"protectable", &"sound", &"bypasses_substitute"]}
	_move(&"round", &"normal", WgMove.Category.SPECIAL, 60, song)
	_move(&"after_you", &"normal", status, 0, {"effect": &"after_you", "accuracy": 0})
	_move(&"quash", &"normal", status, 0, {"effect": &"quash", "flags": [&"protectable"]})
	var order := {"effect": &"instruct", "accuracy": 0, "flags": [&"protectable"]}
	_move(&"instruct", &"psychic", status, 0, order)


## A Pokémon of `species_id` at `level`, knowing `known` (each with 10 PP).
func make(species_id: StringName, known: Array = [&"tackle"], level := 50, more := {}) -> WgPokemon:
	var options := {"nature": &"hardy", "ability": &"", "held_item": &"", "moves": known}
	options["ivs"] = {}
	for stat in WgPokemon.STATS:
		options["ivs"][stat] = 31
	options.merge(more, true)
	var made := pokemon.make(species_id, level, options)
	# Only the moves given, none it would learn by level.
	made.moves = made.moves.filter(func(slot: WgMoveSlot) -> bool: return slot.move in known)
	# Shiny only when asked: it sparkles and sounds as it comes in.
	if made.is_shiny() and not more.has("shiny"):
		made.set_shiny(false)
	return made


## A wild battle, seeded, its random factor 100 % unless said.
func battle(own: Array, foe: Array, seed := 1, kind := &"wild") -> WgBattle:
	var setup := WgBattleSetup.wild(own, foe)
	setup.kind = kind
	var made := battles.create(setup)
	made.seed_all(seed)
	made.config.random_min = 100
	return made


## The events as text: a message's key, else its kind and battler (its
## `what` with none: a trainer's picture).
static func said(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.battler == null:
			found.append("%s %s" % [event.kind, event.what])
		else:
			found.append("%s %s" % [event.kind, event.battler.pokemon.species])
	return found


## The messages' keys only.
static func keys(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
	return found


## The moves of step 5c: Protect and its kind, Wrap, Mean Look, Smack
## Down, Foresight, Follow Me, Mirror Move, Disable, Heal Block; a few with
## the flags they stop.
func _hindrance_moves() -> void:
	var status := WgMove.Category.STATUS
	var physical := WgMove.Category.PHYSICAL
	var guard := {"accuracy": 0, "target": &"user", "priority": 4, "effect": &"protect"}
	for id: StringName in [
		&"protect", &"detect", &"endure", &"spiky_shield", &"king_s_shield", &"baneful_bunker"
	]:
		_move(id, &"normal", status, 0, guard)
	var side := {"accuracy": 0, "target": &"all_ally", "priority": 3, "effect": &"protect"}
	_move(&"quick_guard", &"normal", status, 0, side)
	_move(&"wide_guard", &"rock", status, 0, side)
	_move(&"mat_block", &"normal", status, 0, side.merged({"priority": 0}, true))
	var hit := [&"contact", &"protectable", &"mirrorable"]
	_move(&"jab", &"normal", physical, 40, {"flags": hit})
	_move(&"swift_jab", &"normal", physical, 40, {"flags": [&"protectable"], "priority": 1})
	_move(
		&"wave",
		&"water",
		WgMove.Category.SPECIAL,
		40,
		{"flags": hit, "target": &"adjacent_all_foe"}
	)
	_move(
		&"glower",
		&"normal",
		status,
		0,
		{"flags": [&"protectable"], "stat_changes": [{"stat": &"defense", "stages": -1}]}
	)
	_move(&"wrap", &"normal", physical, 15, {"flags": hit, "effect": &"bind"})
	_move(&"whirlpool", &"water", WgMove.Category.SPECIAL, 35, {"effect": &"bind"})
	_move(&"mean_look", &"normal", status, 0, {"accuracy": 0, "effect": &"cantflee"})
	_move(&"anchor_shot", &"normal", physical, 80, {"flags": hit, "effect": &"cantflee"})
	_move(&"smack_down", &"rock", physical, 50, {"flags": hit, "effect": &"smack_down"})
	_move(
		&"sky_drop",
		&"flying",
		physical,
		60,
		{"flags": hit, "effect": &"sky_drop", "target": &"any_other_pokemon"}
	)
	_move(
		&"thousand_arrows",
		&"ground",
		physical,
		90,
		{"effect": &"smack_down", "target": &"adjacent_all_foe"}
	)
	_move(&"foresight", &"normal", status, 0, {"accuracy": 0, "effect": &"foresight"})
	var aim := {"accuracy": 0, "effect": &"lock_on", "flags": [&"protectable"]}
	_move(&"lock_on", &"normal", status, 0, aim)
	_move(&"mind_reader", &"normal", status, 0, aim.merged({"effect": &"mind_reader"}))
	var focus := {"accuracy": 0, "target": &"user", "effect": &"laser_focus"}
	_move(&"laser_focus", &"normal", status, 0, focus)
	_move(&"magnet_rise", &"electric", status, 0, focus.merged({"effect": &"magnet_rise"}, true))
	_move(
		&"curse",
		&"ghost",
		status,
		0,
		{"accuracy": 0, "effect": &"curse", "flags": [&"bypasses_substitute"]}
	)
	_move(&"transform", &"normal", status, 0, {"accuracy": 0, "effect": &"transform"})
	_move(
		&"disable",
		&"normal",
		status,
		0,
		{"effect": &"disable", "flags": [&"protectable", &"bypasses_substitute"]}
	)
	_move(
		&"heal_block",
		&"psychic",
		status,
		0,
		{"effect": &"heal_block", "target": &"adjacent_all_foe", "flags": [&"protectable"]}
	)
	_move(
		&"psychic_noise",
		&"psychic",
		WgMove.Category.SPECIAL,
		75,
		{"effect": &"psychic_noise", "flags": [&"protectable", &"bypasses_substitute"]}
	)
	_move(
		&"leech_seed",
		&"grass",
		status,
		0,
		{"accuracy": 0, "effect": &"leech_seed", "flags": [&"protectable"]}
	)
	_move(&"pay_day", &"normal", physical, 40, {"effect": &"payday"})
	_move(
		&"substitute",
		&"normal",
		status,
		0,
		{"accuracy": 0, "target": &"user", "effect": &"substitute", "flags": [&"snatchable"]}
	)
	_move(&"lick", &"ghost", physical, 30, {"flags": hit})
	_move(
		&"follow_me",
		&"normal",
		status,
		0,
		{"accuracy": 0, "target": &"user", "priority": 2, "effect": &"follow_me"}
	)
	_move(&"mirror_move", &"flying", status, 0, {"accuracy": 0, "effect": &"mirror_move"})
	_move(
		&"copycat",
		&"normal",
		status,
		0,
		{"accuracy": 0, "target": &"user", "effect": &"mirror_move"}
	)


## The moves of step 5d: healing, curing, Haze, Splash, a type added, the
## walls, Brick Break, Mud Sport and Water Sport.
func _side_moves() -> void:
	var status := WgMove.Category.STATUS
	var own := {"accuracy": 0, "target": &"user"}
	for id: StringName in [&"recover", &"soft_boiled"]:
		_move(id, &"normal", status, 0, own.merged({"effect": &"heal", "flags": [&"heal"]}))
	_move(
		&"heal_pulse",
		&"psychic",
		status,
		0,
		{"accuracy": 0, "target": &"any_other_pokemon", "effect": &"heal", "flags": [&"heal"]}
	)
	var party := {"accuracy": 0, "target": &"all_ally", "effect": &"heal_bell"}
	_move(&"heal_bell", &"normal", status, 0, party)
	_move(&"aromatherapy", &"grass", status, 0, party)
	_move(&"refresh", &"normal", status, 0, own.merged({"effect": &"heal_bell"}))
	_move(&"haze", &"ice", status, 0, {"accuracy": 0, "target": &"all_pokemon", "effect": &"haze"})
	_move(&"clear_smog", &"poison", WgMove.Category.SPECIAL, 50, {"accuracy": 0, "effect": &"haze"})
	_move(&"celebrate", &"normal", status, 0, {"accuracy": 0, "effect": &"splash"})
	# A procedure the engine never has.
	_move(&"odd_dance", &"normal", status, 0, {"accuracy": 0, "effect": &"odd", "target": &"user"})
	for id: StringName in [&"trick_or_treat", &"forest_s_curse"]:
		_move(id, &"normal", status, 0, {"accuracy": 100, "effect": &"add_type"})
	var wall := {"accuracy": 0, "target": &"all_ally", "effect": &"reflect"}
	_move(&"reflect", &"psychic", status, 0, wall)
	_move(&"light_screen", &"psychic", status, 0, wall)
	_move(&"aurora_veil", &"ice", status, 0, wall)
	_move(
		&"aqua_ring",
		&"water",
		status,
		0,
		{"accuracy": 0, "target": &"user", "effect": &"aqua_ring"}
	)
	_move(
		&"safeguard",
		&"normal",
		status,
		0,
		{"accuracy": 0, "target": &"all_ally", "effect": &"safe_guard"}
	)
	_move(
		&"perish_song",
		&"normal",
		status,
		0,
		{
			"accuracy": 0,
			"target": &"all_pokemon",
			"effect": &"perish_song",
			"flags": [&"sound", &"bypasses_substitute"]
		}
	)
	_move(
		&"brick_break",
		&"fighting",
		WgMove.Category.PHYSICAL,
		75,
		{"flags": [&"contact", &"protectable"], "effect": &"brick_break"}
	)
	var sport := {"accuracy": 0, "target": &"all_pokemon", "effect": &"thing_sport"}
	_move(&"mud_sport", &"ground", status, 0, sport)
	var room := {"accuracy": 0, "target": &"all_pokemon", "effect": &"magic_room"}
	_move(&"magic_room", &"psychic", status, 0, room)
	var hour := {"accuracy": 0, "target": &"user", "effect": &"happy_hour"}
	_move(&"happy_hour", &"normal", status, 0, hour)
	_move(&"water_sport", &"water", status, 0, sport)


func _weather_moves() -> void:
	var status := WgMove.Category.STATUS
	var field := {"accuracy": 0, "target": &"all_pokemon"}
	for move: Array in [
		[&"rain_dance", &"water"],
		[&"sunny_day", &"fire"],
		[&"sandstorm", &"rock"],
		[&"hail", &"ice"],
		[&"snowscape", &"ice"],
	]:
		_move(move[0], move[1], status, 0, field.merged({"effect": &"weather"}))
	_move(&"chilly_reception", &"ice", status, 0, field.merged({"effect": &"chilly_reception"}))
	for move: Array in [
		[&"electric_terrain", &"electric"],
		[&"grassy_terrain", &"grass"],
		[&"misty_terrain", &"normal"],
		[&"psychic_terrain", &"psychic"],
	]:
		_move(move[0], move[1], status, 0, field.merged({"effect": &"terrain"}))
	var own := {"accuracy": 0, "target": &"user", "effect": &"heal_weather"}
	for move: Array in [
		[&"moonlight", &"normal"], [&"morning_sun", &"normal"], [&"synthesis", &"grass"]
	]:
		_move(move[0], move[1], status, 0, own)
	for move: Array in [
		[&"fire_pledge", &"fire"], [&"grass_pledge", &"grass"], [&"water_pledge", &"water"]
	]:
		_move(move[0], move[1], WgMove.Category.SPECIAL, 80, {"accuracy": 100, "effect": &"pledge"})
	# Those that read the weather (step 6b).
	var special := WgMove.Category.SPECIAL
	_move(&"solar_beam", &"grass", special, 120, {"effect": &"solar_beam"})
	_move(&"solar_blade", &"grass", WgMove.Category.PHYSICAL, 125, {"effect": &"solar_beam"})
	_move(&"thunder", &"electric", special, 110, {"accuracy": 70, "effect": &"thunder"})
	_move(&"hurricane", &"flying", special, 110, {"accuracy": 70, "effect": &"hurricane"})
	_move(&"blizzard", &"ice", special, 110, {"accuracy": 70})
	_move(&"weather_ball", &"normal", special, 50, {"effect": &"weather_ball"})
	# Those a terrain reads.
	var physical := WgMove.Category.PHYSICAL
	_move(&"vine_whip", &"grass", physical, 45)
	_move(&"confusion", &"psychic", special, 50)
	_move(&"dragon_breath", &"dragon", special, 60)
	_move(&"aqua_jet", &"water", physical, 40, {"priority": 1, "flags": [&"protectable"]})
	var growth := [{"stat": &"attack", "stages": 1}, {"stat": &"special_attack", "stages": 1}]
	_move(
		&"growth",
		&"normal",
		status,
		0,
		own.merged({"effect": &"growth", "stat_changes": growth}, true)
	)


func _switch_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var hit := {"flags": [&"contact", &"protectable"], "effect": &"u_turn"}
	_move(&"u_turn", &"normal", physical, 70, hit)
	_move(&"volt_switch", &"electric", WgMove.Category.SPECIAL, 70, {"effect": &"u_turn"})
	var baton := {"accuracy": 0, "target": &"user", "effect": &"baton_pass"}
	_move(&"baton_pass", &"normal", WgMove.Category.STATUS, 0, baton)
	var roar := {"accuracy": 0, "priority": -6, "effect": &"roar"}
	_move(&"roar", &"normal", WgMove.Category.STATUS, 0, roar)
	_move(&"whirlwind", &"normal", WgMove.Category.STATUS, 0, roar)
	var tail := {"priority": -6, "flags": [&"contact", &"protectable"], "effect": &"dragon_tail"}
	_move(&"dragon_tail", &"normal", physical, 60, tail)
	_move(&"circle_throw", &"fighting", physical, 60, tail)
	_move(&"thief", &"normal", physical, 60, {"flags": [&"contact"], "effect": &"thief"})
	_move(&"trick", &"normal", WgMove.Category.STATUS, 0, {"effect": &"trick"})
	var spikes := {
		"accuracy": 0, "target": &"all_foe", "effect": &"spike", "flags": [&"reflectable"]
	}
	_move(&"spikes", &"ground", WgMove.Category.STATUS, 0, spikes)
	var toxic_spikes := spikes.merged({"effect": &"toxic_spike"}, true)
	_move(&"toxic_spikes", &"poison", WgMove.Category.STATUS, 0, toxic_spikes)
	var stealth_rock := spikes.merged({"effect": &"stealth_rock"}, true)
	_move(&"stealth_rock", &"rock", WgMove.Category.STATUS, 0, stealth_rock)
	var sticky_web := spikes.merged({"effect": &"sticky_web"}, true)
	_move(&"sticky_web", &"bug", WgMove.Category.STATUS, 0, sticky_web)
	var spin := {"flags": [&"contact", &"protectable"], "effect": &"rapid_spin"}
	_move(&"rapid_spin", &"normal", physical, 20, spin)
	var defog := {
		"accuracy": 0,
		"flags": [&"protectable", &"reflectable"],
		"effect": &"defog",
		"stat_changes": [{"stat": &"evasion", "stages": -1}],
	}
	_move(&"defog", &"flying", WgMove.Category.STATUS, 0, defog)
	var court := {"accuracy": 0, "target": &"user", "effect": &"court_change"}
	_move(&"court_change", &"normal", WgMove.Category.STATUS, 0, court)
	var tidy := court.merged({"effect": &"tidy_up"}, true)
	tidy["stat_changes"] = [{"stat": &"attack", "stages": 1}, {"stat": &"speed", "stages": 1}]
	_move(&"tidy_up", &"normal", WgMove.Category.STATUS, 0, tidy)
	var gastro := {"flags": [&"protectable", &"reflectable"], "effect": &"gastro_acid"}
	_move(&"gastro_acid", &"poison", WgMove.Category.STATUS, 0, gastro)
	var embargo := {"flags": [&"protectable", &"reflectable"], "effect": &"embargo"}
	_move(&"embargo", &"dark", WgMove.Category.STATUS, 0, embargo)
	_move(&"pluck", &"normal", physical, 60, {"flags": [&"contact"], "effect": &"pluck"})


## Moves the abilities read (step 6c).
func _ability_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	_move(&"mega_punch", &"normal", physical, 80, {"flags": [&"contact", &"punch"]})
	_move(&"bug_bite", &"bug", physical, 60)
	_move(&"iron_head", &"steel", physical, 80)
	_move(&"rock_throw", &"rock", physical, 50)
	# Step 6d.
	var status := WgMove.Category.STATUS
	var lowering := {"effect": &"stat", "stat_changes": [{"stat": &"accuracy", "stages": -1}]}
	_move(&"sand_attack", &"ground", status, 0, lowering)
	_move(&"wing_attack", &"flying", physical, 60, {"flags": [&"contact", &"protectable"]})
	_move(&"soak", &"water", status, 0, {"effect": &"stat"})
	for mental: StringName in [&"captivate", &"encore"]:
		_move(mental, &"normal", status, 0, {"effect": &"stat", "flags": [&"mental"]})
	var loving := [&"mental", &"protectable", &"reflectable", &"bypasses_substitute"]
	_move(&"attract", &"normal", status, 0, {"effect": &"attract", "flags": loving})
	_move(&"taunt", &"dark", status, 0, {"effect": &"taunt", "flags": loving})
	# Step 6d'.
	var touching := {"flags": [&"contact", &"protectable"]}
	_move(&"scratch", &"normal", physical, 40, touching)
	_move(&"crunch", &"dark", physical, 80, touching)
	_move(&"swift", &"normal", WgMove.Category.SPECIAL, 60)
	var flinching := {"effect_chance": 100, "statuses": [{"status": &"flinch", "chance": 100}]}
	_move(&"astonish", &"ghost", physical, 30, flinching)
	# Step 6e''a.
	_move(&"hyper_fang", &"normal", physical, 80, {"flags": [&"contact", &"bite"]})
	# Step 6e'''a: Pickpocket and Magician.
	var at_times := {"effect_chance": 30, "statuses": [{"status": &"flinch", "chance": 100}]}
	_move(&"rough_bite", &"normal", physical, 60, at_times.merged({"flags": [&"contact"]}))
	_move(&"fury_jab", &"normal", physical, 15, {"flags": [&"contact"], "effect": &"multi_hit"})
	var confusing := {"effect_chance": 10, "statuses": [{"status": &"confusion", "chance": 100}]}
	_move(&"psybeam", &"psychic", WgMove.Category.SPECIAL, 65, confusing)
	var dropping := [{"stat": &"defense", "stages": -1}]
	_move(
		&"close_combat",
		&"fighting",
		physical,
		120,
		{"effect": &"self_stat", "effect_chance": 100, "stat_changes": dropping}
	)
	var charming := {"effect_chance": 100, "statuses": [{"status": &"attract", "chance": 100}]}
	_move(&"charm_hit", &"normal", physical, 40, charming)
	var self_burning := {"effect": &"self_status", "statuses": [{"status": &"burn", "chance": 100}]}
	_move(&"flare_strike", &"fire", physical, 40, self_burning)
	# Step 6e'''b: Liquid Voice.
	_move(&"hyper_voice", &"normal", WgMove.Category.SPECIAL, 90, {"flags": [&"sound"]})


## The moves the main games' fixes are tried on.
func _main_games_moves() -> void:
	var physical := WgMove.Category.PHYSICAL
	var status := WgMove.Category.STATUS
	var poison := {"effect_chance": 20, "statuses": [{"status": &"poison", "chance": 100}]}
	_move(&"twineedle", &"bug", physical, 25, poison.merged({"effect": &"2hits"}))
	_move(&"mind_blown", &"fire", WgMove.Category.SPECIAL, 150, {"effect": &"recoil"})
	_move(&"first_impression", &"bug", physical, 90)
	_move(&"sunsteel_strike", &"steel", physical, 100)
	var sleep := {
		"effect": &"status", "accuracy": 0, "statuses": [{"status": &"sleep", "chance": 100}]
	}
	_move(&"dark_void", &"normal", status, 0, sleep)
	_move(
		&"hyperspace_fury",
		&"normal",
		physical,
		100,
		{
			"accuracy": 0,
			"effect": &"self_stat",
			"stat_changes": [{"stat": &"defense", "stages": -1}]
		}
	)
	_move(&"sleep_powder", &"grass", status, 0, sleep.merged({"flags": [&"powder"]}))
	_move(
		&"howl",
		&"normal",
		status,
		0,
		{
			"effect": &"self_stat",
			"accuracy": 0,
			"flags": [&"sound"],
			"stat_changes": [{"stat": &"attack", "stages": 1}]
		}
	)
	_move(
		&"cotton_spore",
		&"grass",
		status,
		0,
		{
			"effect": &"stat",
			"accuracy": 0,
			"flags": [&"powder"],
			"stat_changes": [{"stat": &"speed", "stages": -2}]
		}
	)
