extends GdUnitTestSuite

# The abilities of step 6e (feature 33) that change numbers: stats (Huge
# Power, Toxic Boost, Grass Pelt, Sand Rush), weight (Heavy Metal), power
# (Tough Claws, Stakeout, Heatproof, Multiscale, Adaptability), accuracy
# (Compound Eyes, Snow Cloak), the end of turn (Ice Body, Moody), contact
# (Long Reach).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100; `weather` on (none if empty).
func _battle(own: Array, foe: Array, weather := &"") -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	if not weather.is_empty():
		battle.weather = Weather.new(weather, 5)
	return battle


## The messages' keys and the banners ("ability plainmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
	return found


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## `user`'s `id` on `target`, then the same with `user`'s ability gone.
func _with_and_without(
	battle: WgBattle, holder: WgBattler, user: WgBattler, target: WgBattler, id: StringName
) -> Array[int]:
	var move := _move(battle, id)
	var kept := holder.ability
	var with := BattleFormulas.damage(battle, user, target, move, false)
	holder.ability = &""
	var without := BattleFormulas.damage(battle, user, target, move, false)
	holder.ability = kept
	return [with, without]


# --- Stats ----------------------------------------------------------------------------


func test_huge_power_and_toxic_boost_raise_the_attack() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"huge_power"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var power := _ability(battle, own)
	assert_float(power.stat_modifier(&"attack")).is_equal(2.0)
	assert_float(power.stat_modifier(&"special_attack")).is_equal(1.0)
	own.ability = &"toxic_boost"
	var boost := _ability(battle, own)
	assert_float(boost.stat_modifier(&"attack")).is_equal(1.0)
	for status: StringName in [&"poison", &"toxic"]:
		own.status = status
		assert_float(boost.stat_modifier(&"attack")).is_equal(1.5)
		assert_float(boost.stat_modifier(&"defense")).is_equal(1.0)
	own.status = &"burn"
	assert_float(boost.stat_modifier(&"attack")).is_equal(1.0)


func test_grass_pelt_hardens_its_defense_on_grassy_terrain() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"tackle"])], [_mon(&"birdmon", {"ability": &"grass_pelt"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var pelt := _ability(battle, foe)
	var tackle := _move(battle, &"tackle")
	assert_float(pelt.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.0)
	battle.terrain = Terrain.new(&"grassy_terrain", 5, battle)
	# Flying, not grounded: still.
	assert_float(pelt.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.5)
	assert_float(pelt.defense_multiplier(own, foe, tackle, &"special_defense")).is_equal(1.0)
	assert_float(pelt.defense_multiplier(foe, own, tackle, &"defense")).is_equal(1.0)
	var both := _with_and_without(battle, foe, own, foe, &"tackle")
	assert_int(both[0]).is_less(both[1])
	battle.terrain.kill()
	assert_float(pelt.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.0)
	battle.terrain = Terrain.new(&"misty_terrain", 5, battle)
	assert_float(pelt.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.0)
	battle.terrain = Terrain.new(&"grassy_terrain", 5, battle)
	own.ability = &"mold_breaker"
	assert_float(pelt.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.0)
	# Huge Power, of the same script: not its Defense.
	own.ability = &""
	foe.ability = &"huge_power"
	var power := _ability(battle, foe)
	assert_float(power.defense_multiplier(own, foe, tackle, &"defense")).is_equal(1.0)


func test_sand_rush_doubles_its_speed_in_a_sandstorm() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"sand_rush"})], [_mon()], &"sandstorm")
	var own: WgBattler = battle.sides[0][0]
	var rush := _ability(battle, own)
	assert_float(rush.stat_modifier(&"speed")).is_equal(2.0)
	battle.weather = Weather.new(&"rain", 5)
	assert_float(rush.stat_modifier(&"speed")).is_equal(1.0)


func test_heavy_metal_doubles_its_weight_but_for_a_mold_breaker() -> void:
	var species: WgSpecies = _world.species.find(&"plainmon")
	species.forms[0].weight = 30.0
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"low_kick"])], [_mon(&"plainmon", {"ability": &"heavy_metal"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(foe.weight()).is_equal_approx(60.0, 0.001)
	assert_float(foe.weight(false)).is_equal_approx(30.0, 0.001)
	assert_float(own.weight()).is_equal_approx(30.0, 0.001)
	var kick := _move(battle, &"low_kick")
	var procedure := battle.procedures.procedure_for(kick)
	assert_int(procedure.power_of(battle, own, foe, kick)).is_equal(80)
	own.ability = &"mold_breaker"
	assert_int(procedure.power_of(battle, own, foe, kick)).is_equal(60)
	# Heavy Slam: the user's own counts, a mold breaker's too.
	var slam := _move(battle, &"heavy_slam")
	var slams := battle.procedures.procedure_for(slam)
	own.ability = &""
	assert_int(slams.power_of(battle, foe, own, slam)).is_equal(60)
	own.ability = &"heavy_metal"
	foe.ability = &""
	assert_int(slams.power_of(battle, own, foe, slam)).is_equal(60)
	own.ability = &""
	assert_int(slams.power_of(battle, own, foe, slam)).is_equal(40)
	# A mold breaker's on a lighter one: the target's weight as if none.
	var light: WgSpecies = _world.species.find(&"aquamon")
	light.forms[0].weight = 15.0
	var other := _battle([_mon()], [_mon(&"aquamon", {"ability": &"heavy_metal"})])
	var user: WgBattler = other.sides[0][0]
	var target: WgBattler = other.sides[1][0]
	assert_int(slams.power_of(other, user, target, slam)).is_equal(40)
	user.ability = &"mold_breaker"
	assert_int(slams.power_of(other, user, target, slam)).is_equal(60)


# --- Power -----------------------------------------------------------------------------


func test_tough_claws_strengthens_its_contact_moves() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"tough_claws"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var claws := _ability(battle, own)
	assert_float(claws.base_power_multiplier(own, foe, _move(battle, &"scratch"), 40)).is_equal(1.3)
	assert_float(claws.base_power_multiplier(own, foe, _move(battle, &"tackle"), 40)).is_equal(1.0)
	assert_float(claws.base_power_multiplier(foe, own, _move(battle, &"scratch"), 40)).is_equal(1.0)
	var both := _with_and_without(battle, own, own, foe, &"scratch")
	assert_int(both[0]).is_greater(both[1])


func test_stakeout_doubles_on_one_that_came_out_this_turn() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"stakeout"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var stakeout := _ability(battle, own)
	var tackle := _move(battle, &"tackle")
	battle.turn = 3
	foe.came_out = 2
	own.came_out = 3
	assert_float(stakeout.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)
	assert_float(stakeout.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)
	foe.came_out = 3
	assert_float(stakeout.base_power_multiplier(own, foe, tackle, 40)).is_equal(2.0)
	assert_float(stakeout.base_power_multiplier(own, own, tackle, 40)).is_equal(1.0)
	assert_float(stakeout.base_power_multiplier(foe, foe, tackle, 40)).is_equal(1.0)


func test_heatproof_halves_fire_and_its_burn() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"heatproof"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var proof := _ability(battle, foe)
	var ember := _move(battle, &"ember")
	assert_float(proof.base_power_multiplier(own, foe, ember, 40)).is_equal(0.5)
	assert_float(proof.base_power_multiplier(own, foe, _move(battle, &"water_gun"), 40)).is_equal(
		1.0
	)
	assert_float(proof.base_power_multiplier(foe, own, ember, 40)).is_equal(1.0)
	own.ability = &"mold_breaker"
	assert_float(proof.base_power_multiplier(own, foe, ember, 40)).is_equal(1.0)
	own.ability = &""
	# The burn: 1/16, at least 1.
	Statuses.give_status(battle, foe, &"burn", own)
	foe.status_effect.on_end_turn_event(battle)
	assert_int(foe.max_hp - foe.hp).is_equal(foe.max_hp / 16)
	Statuses.give_status(battle, own, &"burn", foe)
	own.status_effect.on_end_turn_event(battle)
	assert_int(own.max_hp - own.hp).is_equal(own.max_hp / 8)
	foe.hp = foe.max_hp
	foe.max_hp = 10
	foe.hp = 10
	foe.status_effect.on_end_turn_event(battle)
	assert_int(foe.hp).is_equal(9)


func test_multiscale_halves_a_move_at_full_hp() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"multiscale"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var scale := _ability(battle, foe)
	var tackle := _move(battle, &"tackle")
	assert_float(scale.base_power_multiplier(own, foe, tackle, 40)).is_equal(0.5)
	assert_float(scale.base_power_multiplier(foe, own, tackle, 40)).is_equal(1.0)
	foe.hp -= 1
	assert_float(scale.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)
	foe.hp = foe.max_hp
	own.ability = &"mold_breaker"
	assert_float(scale.base_power_multiplier(own, foe, tackle, 40)).is_equal(1.0)


func test_adaptability_doubles_its_own_type() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"adaptability"})], [_mon(&"aquamon")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var both := _with_and_without(battle, own, own, foe, &"tackle")
	assert_int(both[0]).is_greater(both[1])
	assert_float(float(both[0]) / both[1]).is_equal_approx(2.0 / 1.5, 0.05)
	both = _with_and_without(battle, own, own, foe, &"water_gun")
	assert_int(both[0]).is_equal(both[1])


# --- Accuracy --------------------------------------------------------------------------


func test_compound_eyes_and_snow_cloak_change_the_chance_to_hit() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"compound_eyes"})], [_mon()], &"hail")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var thunder := _move(battle, &"thunder")
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, thunder)).is_equal_approx(
		91.0, 0.01
	)
	assert_float(BattleFormulas.chance_of_hit(battle, foe, own, thunder)).is_equal(70.0)
	foe.ability = &"snow_cloak"
	own.ability = &""
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, thunder)).is_equal_approx(
		56.0, 0.01
	)
	assert_float(BattleFormulas.chance_of_hit(battle, foe, own, thunder)).is_equal(70.0)
	battle.weather = Weather.new(&"sandstorm", 5)
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, thunder)).is_equal(70.0)


# --- The end of turn -------------------------------------------------------------------


func test_ice_body_heals_in_hail() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"ice_body"})], &"hail")
	var foe: WgBattler = battle.sides[1][0]
	var body := _ability(battle, foe)
	assert_array(_told_by(battle, body.on_end_turn_event.bind(battle))).is_empty()
	foe.hp = 1
	assert_array(_told_by(battle, body.on_end_turn_event.bind(battle))).is_equal(
		["ability plainmon", "wg.battle.hp_restored.wild"]
	)
	assert_int(foe.hp).is_equal(1 + foe.max_hp / 16)
	battle.weather = Weather.new(&"rain", 5)
	assert_array(_told_by(battle, body.on_end_turn_event.bind(battle))).is_empty()


func test_moody_raises_one_stat_by_two_and_lowers_another() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"moody"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var moody := _ability(battle, own)
	var drawn := {}
	for round_number in 20:
		for stat in WgBattler.STAGED:
			own.stages[stat] = 0
		var told := _told_by(battle, moody.on_end_turn_event.bind(battle))
		assert_str(told[0]).is_equal("ability plainmon")
		var risen: Array[StringName] = []
		var fallen: Array[StringName] = []
		for stat in WgBattler.STAGED:
			if own.stages[stat] == 2:
				risen.append(stat)
			elif own.stages[stat] == -1:
				fallen.append(stat)
			else:
				assert_int(own.stages[stat]).is_equal(0)
		assert_int(risen.size()).is_equal(1)
		assert_int(fallen.size()).is_equal(1)
		drawn[risen[0]] = true
	# Drawn: not always the same.
	assert_int(drawn.size()).is_greater(2)
	# All at +6: only a fall; all at -6: only a rise; both: nothing.
	for stat in WgBattler.STAGED:
		own.stages[stat] = 6
	moody.on_end_turn_event(battle)
	var total := 0
	for stat in WgBattler.STAGED:
		total += own.stages[stat]
	assert_int(total).is_equal(6 * 7 - 1)
	for stat in WgBattler.STAGED:
		own.stages[stat] = -6
	moody.on_end_turn_event(battle)
	total = 0
	for stat in WgBattler.STAGED:
		total += own.stages[stat]
	assert_int(total).is_equal(-6 * 7 + 2)
	# Speed alone can rise: it does, another falls.
	for stat in WgBattler.STAGED:
		own.stages[stat] = 6
	own.stages[&"speed"] = 0
	moody.on_end_turn_event(battle)
	assert_int(own.stages[&"speed"]).is_equal(2)
	total = 0
	for stat in WgBattler.STAGED:
		total += own.stages[stat]
	assert_int(total).is_equal(6 * 6 - 1 + 2)
	# Fainted: nothing.
	own.hp = 0
	assert_array(_told_by(battle, moody.on_end_turn_event.bind(battle))).is_empty()


# --- Contact ---------------------------------------------------------------------------


func test_long_reach_makes_no_contact() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"long_reach"})],
		[_mon(&"plainmon", {"ability": &"poison_point"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var scratch := _move(battle, &"scratch")
	assert_bool(BattleField.makes_contact(own, scratch)).is_false()
	assert_bool(BattleField.makes_contact(foe, scratch)).is_true()
	assert_bool(BattleField.makes_contact(foe, _move(battle, &"tackle"))).is_false()
	var point := _ability(battle, foe)
	for round_number in 20:
		point.on_post_damage(battle, foe, 1, own, scratch)
	assert_str(own.status).is_empty()
	# Effect Spore neither.
	foe.ability = &"effect_spore"
	var spore := _ability(battle, foe)
	for round_number in 20:
		spore.on_post_damage(battle, foe, 1, own, scratch)
	assert_str(own.status).is_empty()


func test_long_reach_is_not_hurt_by_spiky_shield() -> void:
	for ability: StringName in [&"long_reach", &""]:
		var battle := _battle(
			[_mon(&"plainmon", {}, [&"spiky_shield"])],
			[_mon(&"plainmon", {"ability": ability}, [&"jab"])]
		)
		var foe: WgBattler = battle.sides[1][0]
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		assert_bool(foe.hp == foe.max_hp).is_equal(ability == &"long_reach")
