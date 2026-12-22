extends GdUnitTestSuite

# The moves of Generations 8 and 9 reading the terrain: Psyblade, Terrain
# Pulse, Expanding Force, Rising Voltage, Misty Explosion, Grassy Glide
# (`newer_procedures.gd`). Flying types are out of a terrain's reach.

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Protect := preload("res://addons/wildgrass/battle/effects/protect.gd")

const TERRAINS: Array[StringName] = [
	&"electric_terrain", &"grassy_terrain", &"misty_terrain", &"psychic_terrain"
]

var _newer: Newer


func before_test() -> void:
	_newer = Newer.new(self)


func after_test() -> void:
	_newer.free_all()


func _terrain(battle: WgBattle, terrain: StringName) -> void:
	battle.terrain = Terrain.new(terrain, 5, battle) if not terrain.is_empty() else null


## Two against two, the player's first of `species` knowing `known`.
func _double(known: Array, species := &"plainmon") -> WgBattle:
	var make := _newer.world.make
	return _newer.battle(
		[make.call(species, known), make.call(&"plainmon", [&"splash"])],
		[make.call(&"plainmon", [&"splash"], 100), make.call(&"plainmon", [&"splash"], 100)],
		true
	)


func test_psyblade_has_half_more_power_on_an_electric_terrain_its_user_grounded_or_not() -> void:
	var blade := _newer.move(&"psyblade", &"psychic", 81, {"effect": &"terrain_boosting"})
	for species: StringName in [&"plainmon", &"birdmon"]:
		var battle := _newer.duel([&"psyblade"], &"plainmon", species)
		assert_int(Newer.power(battle, blade)).is_equal(81)
		for terrain in TERRAINS:
			_terrain(battle, terrain)
			var expected := 121 if terrain == &"electric_terrain" else 81
			assert_int(Newer.power(battle, blade)).is_equal(expected)


func test_another_terrain_boosting_move_keeps_its_power() -> void:
	var other := _newer.move(&"terrain_boosting", &"psychic", 80)
	var battle := _newer.duel([&"terrain_boosting"])
	assert_int(Newer.power(battle, other)).is_equal(80)
	_terrain(battle, &"electric_terrain")
	assert_int(Newer.power(battle, other)).is_equal(80)


func test_terrain_pulse_takes_the_terrain_s_type_and_doubles_from_a_grounded_user() -> void:
	var pulse := _newer.move(&"terrain_pulse", &"normal", 50)
	var types := [&"electric", &"grass", &"fairy", &"psychic"]
	for species: StringName in [&"plainmon", &"birdmon"]:
		var battle := _newer.duel([&"terrain_pulse"], &"plainmon", species)
		var own: WgBattler = battle.sides[0][0]
		var procedure := Newer.procedure(battle, pulse)
		assert_str(String(procedure.played_move(battle, own, pulse).type)).is_equal("normal")
		assert_int(Newer.power(battle, pulse)).is_equal(50)
		for index in TERRAINS.size():
			_terrain(battle, TERRAINS[index])
			var played := procedure.played_move(battle, own, pulse)
			assert_str(String(played.type)).is_equal(String(types[index]))
			assert_int(Newer.power(battle, played)).is_equal(100 if species == &"plainmon" else 50)
	assert_str(String(pulse.type)).is_equal("normal")


func test_expanding_force_strikes_one_foe_with_its_power_off_a_psychic_terrain() -> void:
	var force := _newer.move(&"expanding_force", &"psychic", 80)
	for case: Array in [
		[&"", &"plainmon"], [&"misty_terrain", &"plainmon"], [&"psychic_terrain", &"birdmon"]
	]:
		var battle := _double([&"expanding_force"], case[1])
		_terrain(battle, case[0])
		assert_int(Newer.power(battle, force)).is_equal(80)
		battle.use_move(battle.sides[0][0], force, 0, 1, 1)
		assert_int(_hurt(battle.sides[1])).is_equal(1)


func test_expanding_force_strikes_every_foe_half_harder_on_a_psychic_terrain() -> void:
	var force := _newer.move(&"expanding_force", &"psychic", 80)
	var battle := _double([&"expanding_force"])
	_terrain(battle, &"psychic_terrain")
	assert_int(Newer.power(battle, force)).is_equal(120)
	var alone := Newer.damage(battle, force)
	var foes: Array = battle.sides[1]
	battle.use_move(battle.sides[0][0], force, 0, 1, 1)
	assert_int(_hurt(foes)).is_equal(2)
	assert_int(_hurt(battle.sides[0])).is_equal(0)
	# Several struck: the spread's factor on each.
	assert_float(float(foes[0].max_hp - foes[0].hp)).is_between(alone * 0.7, alone * 0.8)
	assert_str(String(force.target)).is_equal("adjacent_pokemon")


func test_expanding_force_spares_a_protected_foe_and_is_whole_on_the_one_left() -> void:
	var force := _newer.move(&"expanding_force", &"psychic", 80)
	var battle := _double([&"expanding_force"])
	_terrain(battle, &"psychic_terrain")
	var foes: Array = battle.sides[1]
	var shield := Protect.new(&"protect")
	shield.holder = foes[0]
	shield.holder.add_effect(shield)
	battle.use_move(battle.sides[0][0], force, 0, 1, 0)
	assert_int(foes[0].hp).is_equal(foes[0].max_hp)
	assert_int(foes[1].hp).is_less(foes[1].max_hp)
	# One foe on the field: no spread.
	battle = _double([&"expanding_force"])
	_terrain(battle, &"psychic_terrain")
	foes = battle.sides[1]
	var alone := Newer.damage(battle, force)
	foes[1].hp = 0
	battle.use_move(battle.sides[0][0], force, 0, 1, 0)
	assert_int(foes[0].max_hp - foes[0].hp).is_equal(alone)


## How many of `battlers` lost HP.
static func _hurt(battlers: Array) -> int:
	return battlers.filter(func(one: WgBattler) -> bool: return one.hp < one.max_hp).size()


func test_rising_voltage_doubles_on_a_target_an_electric_terrain_reaches() -> void:
	var voltage := _newer.move(&"rising_voltage", &"electric", 70)
	for case: Array in [
		[&"", &"plainmon", 70],
		[&"electric_terrain", &"plainmon", 140],
		[&"electric_terrain", &"birdmon", 70],
		[&"grassy_terrain", &"plainmon", 70],
	]:
		# Its user flying: the target alone counts.
		var battle := _newer.duel([&"rising_voltage"], case[1], &"birdmon")
		_terrain(battle, case[0])
		assert_int(Newer.power(battle, voltage)).is_equal(case[2])


func test_misty_explosion_has_half_more_power_on_a_misty_terrain_and_faints_its_user() -> void:
	var blast := _newer.move(&"misty_explosion", &"normal", 101)
	var battle := _newer.duel([&"misty_explosion"], &"plainmon", &"birdmon")
	assert_int(Newer.power(battle, blast)).is_equal(101)
	_terrain(battle, &"grassy_terrain")
	assert_int(Newer.power(battle, blast)).is_equal(101)
	_terrain(battle, &"misty_terrain")
	assert_int(Newer.power(battle, blast)).is_equal(151)
	Newer.play(battle, blast, [battle.sides[1][0]])
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_false()


func test_damp_stops_misty_explosion_and_parental_bond_strikes_it_once() -> void:
	var blast := _newer.move(&"misty_explosion", &"normal", 40)
	var battle := _newer.duel(
		[&"misty_explosion"], &"plainmon", &"plainmon", {}, {"ability": &"damp"}
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(Newer.play(battle, blast, [foe]))).is_equal(["wg.battle.failed"])
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_true()
	battle = _newer.duel(
		[&"misty_explosion"], &"plainmon", &"plainmon", {"ability": &"parental_bond"}
	)
	foe = battle.sides[1][0]
	var events := Newer.play(battle, blast, [foe])
	assert_array(Newer.lost(events, foe)).has_size(1)
	# No second blow planned, so none said missing.
	assert_array(World.keys(events)).not_contains(["wg.battle.hit_times"])


func test_grassy_glide_goes_first_on_a_grassy_terrain_from_a_grounded_user() -> void:
	var glide := _newer.move(&"grassy_glide", &"grass", 55)
	var plain := _newer.move(&"plain_grass", &"grass", 55, {"effect": &"basic"})
	for case: Array in [
		[&"", &"plainmon", 0],
		[&"grassy_terrain", &"plainmon", 1],
		[&"grassy_terrain", &"birdmon", 0],
		[&"misty_terrain", &"plainmon", 0],
	]:
		var battle := _newer.duel([&"grassy_glide"], &"plainmon", case[1])
		_terrain(battle, case[0])
		var own: WgBattler = battle.sides[0][0]
		assert_int(BattleField.priority_of(battle, own, glide)).is_equal(case[2])
		assert_int(BattleField.priority_of(battle, own, plain)).is_equal(0)


func test_a_slower_grassy_glide_strikes_before_a_faster_foe() -> void:
	_newer.move(&"grassy_glide", &"grass", 55)
	for terrain: StringName in [&"", &"grassy_terrain"]:
		var battle := _newer.duel([&"grassy_glide"])
		_terrain(battle, terrain)
		var own: WgBattler = battle.sides[0][0]
		own.set_basis(&"speed", 1)
		var first := ""
		for event in Newer.turn(battle):
			if event.kind == &"message" and event.key.begins_with("wg.battle.used"):
				first = event.key
				break
		assert_bool(first == "wg.battle.used").is_equal(terrain == &"grassy_terrain")
