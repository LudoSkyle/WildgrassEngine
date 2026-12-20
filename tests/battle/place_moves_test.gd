extends GdUnitTestSuite

# Moves of a sure effect by the target or the place (design 41, batch 12):
# Pollen Puff, Sparkling Aria, Plasma Fists, Secret Power; the battle's
# place.

const World := preload("res://tests/support/battle_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const SecretPower := preload("res://addons/wildgrass/battle/procedures/secret_power.gd")
const BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit: the player's Pokémon (`own`:
## species, moves, level, more) against a foe (`foe`: the same).
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(
		[_world.make(own[0], own[1], own[2], own[3] if own.size() > 3 else {})],
		[_world.make(foe[0], foe[1], foe[2], foe[3] if foe.size() > 3 else {})]
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A double battle started, no critical hit: two plainmons knowing `known`
## against two plainmons using Splash, all at `level`.
func _double(known: Array, level := 50) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", known, level), _world.make(&"plainmon", known, level)],
		[_world.make(&"plainmon", [&"splash"], level), _world.make(&"plainmon", [&"splash"], level)]
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## A turn, the player's move in slot `slot` chosen: what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return World.said(events)


## `user` uses `id` on `targets` straight through its procedure: what is said.
func _use(battle: WgBattle, user: WgBattler, id: StringName, targets: Array) -> Array[String]:
	var aimed: Array[WgBattler] = []
	aimed.assign(targets)
	var move := _move(id)
	var start := battle.events.size()
	battle.procedures.procedure_for(move).proceed(battle, user, move, aimed)
	return World.said(battle.events.slice(start))


## `battle`'s random seeded so its next draws (× 100) fall each in its
## range, [from, to).
func _draws(battle: WgBattle, ranges: Array) -> void:
	var probe := RandomNumberGenerator.new()
	for seed in 100000:
		probe.seed = seed
		var fits := true
		for range_given: Array in ranges:
			var drawn := probe.randf() * 100.0
			fits = fits and drawn >= range_given[0] and drawn < range_given[1]
		if fits:
			battle.random.seed = seed
			return
	fail("no seed draws %s" % [ranges])


## Secret Power's effect on `targets` with its draw at `drawn` (× 100).
func _secret_effect(battle: WgBattle, targets: Array, drawn := [0.0, 1.0]) -> void:
	var aimed: Array[WgBattler] = []
	aimed.assign(targets)
	_draws(battle, [drawn])
	var move := _move(&"secret_power")
	battle.procedures.procedure_for(move).deal_effect(battle, battle.sides[0][0], move, aimed)


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func test_their_effect_takes_no_draw_whatever_its_chance() -> void:
	var battle := _battle([&"plainmon", [&"secret_power"], 50], [&"plainmon", [&"splash"], 50])
	var one: Array[WgBattler] = [_foe(battle)]
	for id: StringName in [&"pollen_puff", &"sparkling_aria", &"secret_power"]:
		var move := _move(id).duplicate() as WgMove
		move.effect_chance = 1
		var sure := battle.procedures.procedure_for(move)
		for _try in 20:
			assert_bool(sure.effect_working(battle, _own(battle), move, one)).is_true()


func test_each_move_of_the_batch_has_its_procedure() -> void:
	for id: StringName in [&"pollen_puff", &"sparkling_aria", &"plasma_fists", &"secret_power"]:
		assert_bool(_world.battles.has_procedure(id)).is_true()


# --- The battle's place --------------------------------------------------------


func test_the_place_is_the_terrain_s_then_the_setup_s_then_regular_ground() -> void:
	var battle := _battle([&"plainmon", [&"tackle"], 50], [&"plainmon", [&"splash"], 50])
	assert_str(String(battle.current_place())).is_equal("regular_ground")
	battle.setup.place = &"cave"
	assert_str(String(battle.current_place())).is_equal("cave")
	battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
	assert_str(String(battle.current_place())).is_equal("electric_terrain")


func test_the_place_under_the_player_is_its_tile_s_else_none() -> void:
	_world.map({Vector2i(1, 1): T.GRASS, Vector2i(2, 1): T.POND, Vector2i(3, 1): T.GROUND})
	assert_str(String(BattleScenery.map_place(_world.battles))).is_empty()
	var player := _world.walker(Vector2i(1, 1))
	_world.maps.traveller = player
	assert_str(String(BattleScenery.map_place(_world.battles))).is_equal("grass")
	player.place_at(Vector2i(2, 1))
	assert_str(String(BattleScenery.map_place(_world.battles))).is_equal("shallow_water")
	player.place_at(Vector2i(3, 1))
	assert_str(String(BattleScenery.map_place(_world.battles))).is_empty()
	assert_str(String(_world.encounters.place_at(Vector2i(2, 1)))).is_equal("shallow_water")


# --- Pollen Puff ---------------------------------------------------------------


func test_pollen_puff_hurts_a_foe() -> void:
	var battle := _battle([&"plainmon", [&"pollen_puff"], 50], [&"plainmon", [&"splash"], 50])
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_array(said).not_contains(["wg.battle.hp_restored.wild"])


func test_pollen_puff_heals_an_ally_by_half_with_no_blow() -> void:
	var battle := _double([&"pollen_puff"])
	var ally: WgBattler = battle.sides[0][1]
	ally.hp = 10
	var said := _use(battle, _own(battle), &"pollen_puff", [ally])
	@warning_ignore("integer_division")
	assert_int(ally.hp).is_equal(10 + ally.max_hp / 2)
	assert_array(said).contains(["wg.battle.hp_restored"])
	assert_array(battle.blows).is_empty()


func test_pollen_puff_on_an_ally_at_full_hp_says_so() -> void:
	var battle := _double([&"pollen_puff"])
	var ally: WgBattler = battle.sides[0][1]
	var said := _use(battle, _own(battle), &"pollen_puff", [ally])
	assert_int(ally.hp).is_equal(ally.max_hp)
	assert_array(said).contains(["wg.battle.hp_full"])


func test_pollen_puff_does_nothing_to_an_ally_under_heal_block_its_or_its_user_s() -> void:
	for blocked: int in [0, 1]:
		var battle := _double([&"pollen_puff"])
		var ally: WgBattler = battle.sides[0][1]
		ally.hp = 10
		(battle.sides[0][blocked] as WgBattler).add_effect(HealBlock.new())
		var said := _use(battle, _own(battle), &"pollen_puff", [ally])
		assert_int(ally.hp).is_equal(10)
		assert_array(said).not_contains(["wg.battle.heal_prevented"])
		assert_array(said).not_contains(["wg.battle.hp_full"])


func test_pollen_puff_on_a_foe_and_an_ally_hurts_the_one_heals_the_other() -> void:
	var battle := _double([&"pollen_puff"])
	var ally: WgBattler = battle.sides[0][1]
	var foe := _foe(battle)
	ally.hp = 10
	_use(battle, _own(battle), &"pollen_puff", [foe, ally])
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_int(ally.hp).is_greater(10)


# --- Sparkling Aria ------------------------------------------------------------


func test_sparkling_aria_cures_the_burn_of_those_it_hits_foe_and_ally() -> void:
	var battle := _double([&"sparkling_aria"])
	var ally: WgBattler = battle.sides[0][1]
	var foe := _foe(battle)
	var other: WgBattler = battle.sides[1][1]
	ally.status = &"burn"
	foe.status = &"burn"
	other.status = &"paralysis"
	var said := _use(battle, _own(battle), &"sparkling_aria", [ally, foe, other])
	assert_str(String(ally.status)).is_empty()
	assert_str(String(foe.status)).is_empty()
	assert_str(String(other.status)).is_equal("paralysis")
	assert_array(said).contains(["wg.battle.cured.burn", "wg.battle.cured.burn.wild"])


func test_sparkling_aria_cures_through_shield_dust_and_not_one_knocked_out() -> void:
	var battle := _battle(
		[&"plainmon", [&"sparkling_aria"], 50],
		[&"plainmon", [&"splash"], 50, {"ability": &"shield_dust"}]
	)
	var foe := _foe(battle)
	foe.status = &"burn"
	_use(battle, _own(battle), &"sparkling_aria", [foe])
	assert_str(String(foe.status)).is_empty()
	var strong := _battle([&"plainmon", [&"sparkling_aria"], 100], [&"plainmon", [&"splash"], 2])
	var weak := _foe(strong)
	weak.status = &"burn"
	var said := _use(strong, _own(strong), &"sparkling_aria", [weak])
	assert_bool(weak.is_alive()).is_false()
	assert_array(said).not_contains(["wg.battle.cured.burn.wild"])


# --- Plasma Fists --------------------------------------------------------------


func test_plasma_fists_turns_normal_moves_electric_for_the_rest_of_the_turn() -> void:
	var battle := _battle([&"plainmon", [&"plasma_fists"], 50], [&"plainmon", [&"tackle"], 50])
	var own := _own(battle)
	var foe := _foe(battle)
	var tackle := _move(&"tackle")
	var targets: Array[WgBattler] = [own]
	var procedure := battle.procedures.procedure_for(tackle)
	var said := _use(battle, own, &"plasma_fists", [foe])
	assert_array(said).contains(["wg.battle.ion_deluge"])
	var played := BattleField.played(battle, procedure, foe, tackle, targets)
	assert_str(String(played.type)).is_equal("electric")
	assert_str(String(tackle.type)).is_equal("normal")
	# Not a Normal move: as it is.
	var ember := _move(&"ember")
	assert_str(String(BattleField.played(battle, procedure, foe, ember, targets).type)).is_equal(
		"fire"
	)
	# A procedure keeping its type: kept.
	var kept := WgMoveProcedure.new()
	kept.type_kept = true
	assert_str(String(BattleField.played(battle, kept, foe, tackle, targets).type)).is_equal(
		"normal"
	)
	BattleField.count_down(battle)
	assert_array(battle.field_effects).is_empty()
	assert_str(String(BattleField.played(battle, procedure, foe, tackle, targets).type)).is_equal(
		"normal"
	)


func test_plasma_fists_brings_no_second_ion_deluge() -> void:
	var battle := _battle([&"plainmon", [&"plasma_fists"], 50], [&"plainmon", [&"splash"], 50])
	_use(battle, _own(battle), &"plasma_fists", [_foe(battle)])
	var said := _use(battle, _own(battle), &"plasma_fists", [_foe(battle)])
	assert_array(said).not_contains(["wg.battle.ion_deluge"])
	assert_int(battle.field_effects.size()).is_equal(1)


func test_plasma_fists_in_a_turn_played() -> void:
	var battle := _battle([&"plainmon", [&"plasma_fists"], 50], [&"plainmon", [&"splash"], 50])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.ion_deluge"])
	assert_array(battle.field_effects).is_empty()


# --- Secret Power --------------------------------------------------------------


func test_secret_power_s_effect_is_the_place_s() -> void:
	for place: Array in [
		[&"", "status", &"paralysis"],
		[&"building", "status", &"paralysis"],
		[&"grass", "status", &"sleep"],
		[&"cave", "status", &"flinch"],
		[&"snow", "status", &"freeze"],
		[&"volcanic", "status", &"burn"],
		[&"desert", "stage", &"accuracy"],
		[&"water", "stage", &"attack"],
		[&"shallow_water", "stage", &"speed"],
		[&"misty_terrain", "stage", &"special_attack"],
	]:
		var battle := _battle([&"plainmon", [&"secret_power"], 50], [&"plainmon", [&"splash"], 50])
		battle.setup.place = place[0]
		var foe := _foe(battle)
		# Not acted yet this turn: a flinch holds.
		foe.attack_order = 1
		_secret_effect(battle, [foe])
		if place[1] == "stage":
			assert_int(foe.stages[place[2]]).override_failure_message(str(place)).is_equal(-1)
		elif place[2] == &"flinch":
			assert_object(foe.effect(&"flinch")).override_failure_message(str(place)).is_not_null()
		else:
			assert_str(String(foe.status)).override_failure_message(str(place)).is_equal(
				String(place[2])
			)


func test_secret_power_takes_the_terrain_first() -> void:
	var battle := _battle([&"plainmon", [&"secret_power"], 50], [&"plainmon", [&"splash"], 50])
	battle.setup.place = &"grass"
	battle.terrain = Terrain.new(&"psychic_terrain", 5, battle)
	var foe := _foe(battle)
	_secret_effect(battle, [foe])
	assert_int(foe.stages[&"speed"]).is_equal(-1)
	assert_str(String(foe.status)).is_empty()


func test_secret_power_s_effect_is_drawn_at_30_in_100() -> void:
	var battle := _battle([&"plainmon", [&"secret_power"], 50], [&"plainmon", [&"splash"], 50])
	var foe := _foe(battle)
	_secret_effect(battle, [foe], [30.0, 31.0])
	assert_str(String(foe.status)).is_empty()
	_secret_effect(battle, [foe], [29.0, 30.0])
	assert_str(String(foe.status)).is_equal("paralysis")
	assert_float(SecretPower.CHANCE).is_equal(30.0)


func test_secret_power_s_effect_is_drawn_once_for_all_its_targets() -> void:
	var battle := _double([&"secret_power"])
	battle.setup.place = &"desert"
	var foes: Array = battle.sides[1]
	var aimed: Array[WgBattler] = []
	aimed.assign(foes)
	_draws(battle, [[0.0, 30.0], [30.0, 100.0]])
	var move := _move(&"secret_power")
	battle.procedures.procedure_for(move).deal_effect(battle, _own(battle), move, aimed)
	for foe: WgBattler in foes:
		assert_int(foe.stages[&"accuracy"]).is_equal(-1)


func test_secret_power_where_the_place_has_no_effect_keeps_off_unsaid() -> void:
	var battle := _battle([&"plainmon", [&"secret_power"], 50], [&"plainmon", [&"splash"], 50])
	battle.setup.place = &"space"
	var foe := _foe(battle)
	var said := _turn(battle)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_array(said).not_contains(["wg.battle.failed"])
	battle.setup.place = &"cave"
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
