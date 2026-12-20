extends GdUnitTestSuite

# Defeatist, Rivalry, Slow Start, Wonder Skin and Merciless (design 41,
# batch 41): silent factors, no banner.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"], gender := -1) -> WgPokemon:
	var made := _world.make(&"plainmon", moves, 50, {"ability": ability})
	if gender >= 0:
		made.gender = gender as WgPokemon.Gender
	return made


## A wild battle started, no critical hit, the damage's random factor at
## 100, the player's Pokémon faster; the start's events gone.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events


# --- Defeatist and Rivalry -------------------------------------------------------------


func test_defeatist_halves_its_moves_below_half_its_max_hp() -> void:
	var battle := _battle([_mon(&"defeatist")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var defeatist := _ability(battle, own)
	var tackle := _world.moves.find(&"tackle")
	@warning_ignore("integer_division")
	own.hp = own.max_hp / 2
	assert_float(defeatist.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)
	own.hp -= 1
	assert_float(defeatist.base_power_multiplier(own, foe, tackle, 40)).is_equal(0.5)
	assert_float(defeatist.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)


func test_rivalry_strengthens_on_its_gender_and_weakens_on_the_other() -> void:
	var male := WgPokemon.Gender.MALE
	var female := WgPokemon.Gender.FEMALE
	var none := WgPokemon.Gender.NONE
	for case: Array in [
		[male, male, 1.25],
		[female, female, 1.25],
		[male, female, 0.75],
		[female, male, 0.75],
		[none, male, 1.0],
		[male, none, 1.0],
	]:
		var battle := _battle(
			[_mon(&"rivalry", [&"splash"], case[0])], [_mon(&"", [&"splash"], case[1])]
		)
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var rivalry := _ability(battle, own)
		var tackle := _world.moves.find(&"tackle")
		assert_float(rivalry.base_power_multiplier(own, foe, tackle, 40)).is_equal(case[2])
		assert_float(rivalry.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)


# --- Slow Start ------------------------------------------------------------------------


func test_slow_start_halves_attack_and_speed_for_its_first_4_turns() -> void:
	var battle := _battle([_mon(&"slow_start")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var start := _ability(battle, own)
	var halved: Array[bool] = []
	for _turn_index in 6:
		halved.append(start.stat_modifier(&"attack") == 0.5)
		assert_float(start.stat_modifier(&"speed")).is_equal(start.stat_modifier(&"attack"))
		assert_float(start.stat_modifier(&"defense")).is_equal(1.0)
		_turn(battle)
	# Before the first turn, turns 1 to 4 halved; turn 5 on, not.
	assert_array(halved).is_equal([true, true, true, true, true, false])


func test_slow_start_starts_again_as_its_holder_comes_back() -> void:
	var battle := _battle([_mon(&"slow_start"), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	for _turn_index in 5:
		_turn(battle)
	assert_float(_ability(battle, own).stat_modifier(&"attack")).is_equal(1.0)
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_bool(own.on_field()).is_false()
	battle.choose(WgBattleChoice.switch_to(battle.sides[0].find(own)))
	battle.play_turn()
	assert_bool(own.on_field()).is_true()
	assert_float(_ability(battle, own).stat_modifier(&"attack")).is_equal(0.5)


func test_a_slow_start_holder_hits_softer() -> void:
	var lost: Array[int] = []
	for ability: StringName in [&"slow_start", &""]:
		var battle := _battle([_mon(ability, [&"slash"])], [_mon()])
		var foe: WgBattler = battle.sides[1][0]
		var hp := foe.hp
		_turn(battle)
		lost.append(hp - foe.hp)
	assert_int(lost[0]).is_between(floori(lost[1] * 0.4), ceili(lost[1] * 0.6))


# --- Wonder Skin and Merciless ---------------------------------------------------------


func test_wonder_skin_halves_a_status_move_s_chance_on_its_holder() -> void:
	var battle := _battle([_mon()], [_mon(&"wonder_skin")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var wave := _world.moves.find(&"thunder_wave")
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, wave)).is_equal(45.0)
	assert_float(BattleFormulas.chance_of_hit(battle, foe, own, wave)).is_equal(90.0)
	var slash := _world.moves.find(&"slash")
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, slash)).is_equal(
		float(slash.accuracy)
	)
	own.ability = &"mold_breaker"
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, wave)).is_equal(90.0)


func test_merciless_always_lands_a_critical_hit_on_a_poisoned_target() -> void:
	var battle := _battle([_mon(&"merciless")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _world.moves.find(&"tackle")
	assert_bool(BattleFormulas.is_critical(battle, own, foe, tackle)).is_false()
	for status: StringName in [&"poison", &"toxic"]:
		foe.status = status
		assert_bool(BattleFormulas.is_critical(battle, own, foe, tackle)).is_true()
	foe.status = &"burn"
	assert_bool(BattleFormulas.is_critical(battle, own, foe, tackle)).is_false()
	own.status = &"poison"
	foe.status = &""
	assert_bool(BattleFormulas.is_critical(battle, foe, own, tackle)).is_false()


func test_each_row_is_its_own_ability_s_alone() -> void:
	var battle := _battle([_mon(&"defeatist")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var defeatist := _ability(battle, own)
	foe.status = &"poison"
	assert_float(defeatist.stat_modifier(&"attack")).is_equal(1.0)
	assert_bool(defeatist.forces_critical_hit(own, foe, _world.moves.find(&"tackle"))).is_false()
	(
		assert_float(
			defeatist.chance_of_hit_multiplier(foe, own, _world.moves.find(&"thunder_wave"))
		)
		. is_equal(1.0)
	)
