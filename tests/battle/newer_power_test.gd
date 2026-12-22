extends GdUnitTestSuite

# The moves of Generations 8 and 9 whose power, damage or accuracy follows
# the battle: Steel Beam, Hard Press, Grav Apple, Infernal Parade, Bitter
# Malice, Collision Course, the genies' storms, Psyshock's other name
# (`newer_procedures.gd`).

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")
const Gravity := preload("res://addons/wildgrass/battle/effects/gravity.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _newer: Newer


func before_test() -> void:
	_newer = Newer.new(self)


func after_test() -> void:
	_newer.free_all()


# --- Steel Beam ---------------------------------------------------------------


func test_steel_beam_costs_half_its_user_s_max_hp_hit_or_missed() -> void:
	var beam := _newer.move(&"steel_beam", &"steel", 140)
	for accuracy: int in [0, 1]:
		beam.accuracy = accuracy
		var battle := _newer.duel([&"steel_beam"])
		battle.accuracy_random.seed = 3
		var own: WgBattler = battle.sides[0][0]
		var events := Newer.turn(battle)
		assert_int(Newer.lost(events, battle.sides[1][0]).size()).is_equal(1 - accuracy)
		@warning_ignore("integer_division")
		assert_array(Newer.lost(events, own)).is_equal([(own.max_hp + 1) / 2])


func test_steel_beam_spares_a_magic_guard_and_no_damp_stops_it() -> void:
	_newer.move(&"steel_beam", &"steel", 140, {"accuracy": 0})
	var battle := _newer.duel(
		[&"steel_beam"], &"plainmon", &"plainmon", {"ability": &"magic_guard"}, {"ability": &"damp"}
	)
	var events := Newer.turn(battle)
	assert_array(Newer.lost(events, battle.sides[1][0])).has_size(1)
	assert_array(Newer.lost(events, battle.sides[0][0])).is_empty()


# --- Power --------------------------------------------------------------------


func test_hard_press_has_100_power_at_full_hp_and_1_at_least() -> void:
	var press := _newer.move(&"hard_press", &"steel", 1)
	var battle := _newer.duel([&"hard_press"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(Newer.power(battle, press)).is_equal(100)
	foe.max_hp = 200
	foe.hp = 101
	assert_int(Newer.power(battle, press)).is_equal(50)
	foe.hp = 1
	assert_int(Newer.power(battle, press)).is_equal(1)


func test_grav_apple_has_half_more_power_under_gravity() -> void:
	var apple := _newer.move(&"grav_apple", &"grass", 85)
	var battle := _newer.duel([&"grav_apple"])
	assert_int(Newer.power(battle, apple)).is_equal(85)
	battle.field_effects.append(Gravity.new())
	assert_int(Newer.power(battle, apple)).is_equal(127)


func test_infernal_parade_doubles_on_a_status_and_bitter_malice_does_not() -> void:
	var parade := _newer.move(&"infernal_parade", &"ghost", 60)
	var malice := _newer.move(
		&"bitter_malice", &"ghost", 75, {"stat_changes": [{"stat": &"attack", "stages": -1}]}
	)
	var battle := _newer.duel([&"bitter_malice"], &"aquamon")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.status = &"burn"
	assert_int(Newer.power(battle, parade)).is_equal(60)
	foe.status = &"burn"
	assert_int(Newer.power(battle, parade)).is_equal(120)
	assert_int(Newer.power(battle, malice)).is_equal(75)
	Newer.play(battle, malice, [foe])
	assert_int(foe.stages[&"attack"]).is_equal(-1)


# --- Damage and accuracy ------------------------------------------------------


func test_a_super_duper_effective_move_hits_a_third_harder_only_when_super_effective() -> void:
	var course := _newer.move(&"super_duper_effective", &"water", 40)
	var plain := _newer.move(&"plain_water", &"water", 40, {"effect": &"basic"})
	for case: Array in [[&"flamon", true], [&"plainmon", false], [&"aquamon", false]]:
		var battle := _newer.duel([&"super_duper_effective"], case[0])
		var usual := Newer.damage(battle, plain)
		var expected := floori(usual * 5461.0 / 4096.0) if case[1] else usual
		assert_int(Newer.damage(battle, course)).is_equal(expected)


func test_a_genie_s_storm_never_misses_in_rain_and_keeps_its_accuracy_in_the_sun() -> void:
	var storm := _newer.move(&"genies_storm", &"flying", 100, {"accuracy": 80})
	var battle := _newer.duel([&"genies_storm"])
	assert_float(Newer.odds(battle, storm)).is_equal(80.0)
	battle.weather = Weather.new(&"rain", 5)
	assert_float(Newer.odds(battle, storm)).is_equal(-1.0)
	battle.weather = Weather.new(&"sunny", 5)
	assert_float(Newer.odds(battle, storm)).is_equal(80.0)


func test_a_genie_s_storm_may_miss_in_a_rain_no_one_feels() -> void:
	var storm := _newer.move(&"genies_storm", &"flying", 100, {"accuracy": 80})
	var battle := _newer.duel(
		[&"genies_storm"], &"plainmon", &"plainmon", {}, {"ability": &"cloud_nine"}
	)
	battle.weather = Weather.new(&"rain", 5)
	assert_float(Newer.odds(battle, storm)).is_equal(80.0)


func test_custom_stats_based_is_psyshock_s_other_name() -> void:
	var blade := _newer.move(
		&"custom_stats_based", &"psychic", 80, {"category": WgMove.Category.SPECIAL}
	)
	var battle := _newer.duel([&"custom_stats_based"])
	var foe: WgBattler = battle.sides[1][0]
	var usual := Newer.damage(battle, blade)
	foe.set_basis(&"special_defense", foe.basis(&"special_defense") * 2)
	assert_int(Newer.damage(battle, blade)).is_equal(usual)
	foe.set_basis(&"defense", foe.basis(&"defense") * 2)
	assert_int(Newer.damage(battle, blade)).is_less(usual)
