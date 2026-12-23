extends GdUnitTestSuite

# Moves as the main games play them where the reference plays them its own
# way (feature 33): Toxic, First Impression, Dark Void, Hyperspace Fury,
# Sheer Cold, Twineedle, Mind Blown, Struggle, Heal Pulse, Smack Down,
# Thousand Arrows, the powder moves.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


## An effect keeping every move off its holder (Protect's kind).
class Shield:
	extends WgBattleEffect

	func on_move_prevention_target(
		_battle: WgBattle, _user: WgBattler, target: WgBattler, _move: WgMove
	) -> bool:
		return target == holder


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit.
func _battle(own: Array, foe: Array, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## The player's move `slot` used; the turn's events.
func _use(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## The procedure of the move `id`.
func _procedure(battle: WgBattle, id: StringName) -> WgMoveProcedure:
	return battle.procedures.procedure_for(_world.moves.find(id))


## The chance in 100 the move `id` of `user` reaches `target`.
func _chance(battle: WgBattle, id: StringName, user: WgBattler, target: WgBattler) -> float:
	return _procedure(battle, id).chance_of_hit(battle, user, target, _world.moves.find(id))


## The player's Pokémon's HP lost using its move `slot` once.
func _cost(battle: WgBattle, slot := 0) -> int:
	var own: WgBattler = battle.sides[0][0]
	var before := own.hp
	_use(battle, slot)
	return before - own.hp


func test_toxic_from_a_poison_type_cannot_miss() -> void:
	var battle := _battle(
		[_world.make(&"toximon", [&"toxic"]), _world.make(&"plainmon", [&"toxic"])],
		[_world.make(&"plainmon", [&"splash"])]
	)
	var poison: WgBattler = battle.sides[0][0]
	var plain: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_chance(battle, &"toxic", poison, foe)).is_equal(-1.0)
	assert_float(_chance(battle, &"toxic", plain, foe)).is_equal(90.0)
	assert_float(_chance(battle, &"will_o_wisp", poison, foe)).is_equal(85.0)


func test_first_impression_works_on_its_user_s_first_turn_out_only() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"first_impression", &"tackle"])],
		[_world.make(&"plainmon", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	var keys := World.keys(_use(battle))
	assert_array(keys).not_contains(["wg.battle.failed"])
	assert_int(foe.hp).is_less(foe.max_hp)
	var hp := foe.hp
	keys = World.keys(_use(battle))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(hp)
	keys = World.keys(_use(battle, 1))
	assert_array(keys).not_contains(["wg.battle.failed"])
	assert_int(foe.hp).is_less(hp)


func test_a_move_of_one_species_fails_from_another() -> void:
	(
		assert_dict(WgBattleConfig.new().one_species_moves)
		. is_equal(
			{
				"dark_void": "darkrai",
				"hyperspace_fury": "hoopa/1",
				"techno_blast": "genesect",
				"aura_wheel": "morpeko",
			}
		)
	)
	var found := {}
	_world.moves.find(&"hypnosis").accuracy = 0
	for user: StringName in [&"plainmon", &"flamon"]:
		for id: StringName in [&"dark_void", &"hypnosis"]:
			var battle := _battle(
				[_world.make(user, [id])], [_world.make(&"plainmon", [&"splash"])]
			)
			battle.config.one_species_moves.assign({"dark_void": "flamon"})
			var keys := World.keys(_use(battle))
			found["%s %s" % [user, id]] = [keys.has("wg.battle.failed"), battle.sides[1][0].status]
	for form in 2:
		var battle := _battle(
			[_world.make(&"schoolmon", [&"hyperspace_fury"])],
			[_world.make(&"plainmon", [&"splash"], 100)]
		)
		battle.config.one_species_moves.assign({"hyperspace_fury": "schoolmon/1"})
		battle.sides[0][0].form = form
		var keys := World.keys(_use(battle))
		var foe: WgBattler = battle.sides[1][0]
		found["form %d" % form] = [keys.has("wg.battle.failed"), foe.hp < foe.max_hp]
	(
		assert_dict(found)
		. is_equal(
			{
				"plainmon dark_void": [true, &""],
				"plainmon hypnosis": [false, &"sleep"],
				"flamon dark_void": [false, &"sleep"],
				"flamon hypnosis": [false, &"sleep"],
				"form 0": [true, false],
				"form 1": [false, true],
			}
		)
	)


func test_sheer_cold_is_10_less_likely_from_a_user_not_of_the_ice_type() -> void:
	var battle := _battle(
		[_world.make(&"icemon", [&"sheer_cold"]), _world.make(&"plainmon", [&"sheer_cold"])],
		[_world.make(&"plainmon", [&"splash"])]
	)
	var ice: WgBattler = battle.sides[0][0]
	var plain: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	assert_float(_chance(battle, &"sheer_cold", ice, foe)).is_equal(30.0)
	assert_float(_chance(battle, &"sheer_cold", plain, foe)).is_equal(20.0)
	assert_float(_chance(battle, &"guillotine", plain, foe)).is_equal(30.0)


func test_twineedle_draws_its_added_effect_after_each_blow() -> void:
	var lowered := {}
	for id: StringName in [&"twineedle", &"double_kick"]:
		var move := _world.moves.find(id)
		move.statuses.clear()
		move.stat_changes.assign([{"stat": &"speed", "stages": -1}])
		move.effect_chance = 100
		var battle := _battle(
			[_world.make(&"plainmon", [id])], [_world.make(&"plainmon", [&"splash"], 100)]
		)
		_use(battle)
		lowered[id] = battle.sides[1][0].stages[&"speed"]
	assert_dict(lowered).is_equal({&"twineedle": -2, &"double_kick": -1})


func test_twineedle_s_poison_can_come_after_its_first_blow() -> void:
	_world.moves.find(&"twineedle").effect_chance = 100
	var battle := _battle(
		[_world.make(&"plainmon", [&"twineedle"])], [_world.make(&"plainmon", [&"splash"], 100)]
	)
	var said := World.said(_use(battle))
	var poisoned := said.find("status plainmon")
	assert_int(poisoned).is_greater(said.find("hp plainmon"))
	assert_int(poisoned).is_less(said.rfind("hp plainmon"))


func test_mind_blown_costs_half_its_user_s_max_hp_hit_or_kept_off() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"mind_blown"])], [_world.make(&"plainmon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	@warning_ignore("integer_division")
	var half := (own.max_hp + 1) / 2
	var keys := World.keys(_use(battle))
	assert_int(own.max_hp - own.hp).is_equal(half)
	assert_array(keys).not_contains(["wg.battle.recoil"])
	own.hp = own.max_hp
	(battle.sides[1][0] as WgBattler).add_effect(Shield.new())
	assert_int(_cost(battle)).is_equal(half)
	battle = _battle(
		[_world.make(&"plainmon", [&"mind_blown"])],
		[_world.make(&"plainmon", [&"splash"], 100, {"ability": &"damp"})]
	)
	assert_int(_cost(battle)).is_equal(0)
	battle = _battle(
		[_world.make(&"plainmon", [&"mind_blown"], 50, {"ability": &"magic_guard"})],
		[_world.make(&"plainmon", [&"splash"], 100)]
	)
	assert_int(_cost(battle)).is_equal(0)


func test_a_recoil_move_but_mind_blown_still_costs_a_part_of_its_damage() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"double_edge"])], [_world.make(&"plainmon", [&"splash"], 100)]
	)
	var foe: WgBattler = battle.sides[1][0]
	var cost := _cost(battle)
	assert_int(cost).is_equal(maxi(floori((foe.max_hp - foe.hp) / 3.0), 1))
	battle.sides[0][0].hp = battle.sides[0][0].max_hp
	foe.add_effect(Shield.new())
	assert_int(_cost(battle)).is_equal(0)


func test_struggle_costs_a_magic_guard_a_quarter_too() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle", &"double_edge"], 50, {"ability": &"magic_guard"})],
		[_world.make(&"plainmon", [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	assert_int(_cost(battle, 1)).is_equal(0)
	own.moves[0].pp = 0
	own.moves[1].pp = 0
	@warning_ignore("integer_division")
	assert_int(_cost(battle)).is_equal(own.max_hp / 4)


func test_heal_pulse_from_a_mega_launcher_heals_three_quarters() -> void:
	var healed := {}
	for ability: StringName in [&"", &"mega_launcher"]:
		for id: StringName in [&"heal_pulse", &"recover"]:
			var battle := _battle(
				[_world.make(&"plainmon", [id], 50, {"ability": ability})],
				[_world.make(&"plainmon", [&"splash"])]
			)
			var healer: WgBattler = (
				battle.sides[1][0] if id == &"heal_pulse" else battle.sides[0][0]
			)
			healer.hp = 1
			_use(battle)
			healed["%s %s" % [ability, id]] = healer.hp - 1
	var max_hp: int = _world.make(&"plainmon").max_hp()
	@warning_ignore("integer_division")
	(
		assert_dict(healed)
		. is_equal(
			{
				" heal_pulse": max_hp / 2,
				" recover": max_hp / 2,
				"mega_launcher heal_pulse": max_hp * 3 / 4,
				"mega_launcher recover": max_hp / 2,
			}
		)
	)


func test_smack_down_and_thousand_arrows_ground_a_levitate() -> void:
	for id: StringName in [&"smack_down", &"thousand_arrows"]:
		var battle := _battle(
			[_world.make(&"plainmon", [id, &"earthquake"])],
			[_world.make(&"plainmon", [&"splash"], 100, {"ability": &"levitate"})]
		)
		var foe: WgBattler = battle.sides[1][0]
		assert_bool(battle.is_grounded(foe)).is_false()
		_use(battle)
		assert_int(foe.hp).is_less(foe.max_hp)
		assert_bool(battle.is_grounded(foe)).is_true()
		var hp := foe.hp
		_use(battle, 1)
		assert_int(foe.hp).is_less(hp)


func test_earthquake_still_doesn_t_reach_a_levitate() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"earthquake"])],
		[_world.make(&"plainmon", [&"splash"], 100, {"ability": &"levitate"})]
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(_use(battle))).contains(["wg.battle.no_effect.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_bool(battle.is_grounded(foe)).is_false()


func test_a_powder_move_doesn_t_affect_an_overcoat_or_safety_goggles() -> void:
	_world.moves.find(&"hypnosis").accuracy = 0
	var found := {}
	for foe_has: Dictionary in [{}, {"ability": &"overcoat"}, {"held_item": &"safety_goggles"}]:
		for id: StringName in [&"sleep_powder", &"cotton_spore", &"hypnosis"]:
			for user_ability: StringName in [&"", &"mold_breaker"]:
				var battle := _battle(
					[_world.make(&"plainmon", [id], 50, {"ability": user_ability})],
					[_world.make(&"plainmon", [&"splash"], 50, foe_has)]
				)
				var foe: WgBattler = battle.sides[1][0]
				var keys := World.keys(_use(battle))
				var key := "%s %s %s" % [foe_has.values(), id, user_ability]
				found[key] = [
					keys.has("wg.battle.no_effect.wild"),
					foe.status == &"sleep" or foe.stages[&"speed"] == -2
				]
	for key: String in found:
		var kept_off := (
			("sleep_powder" in key or "cotton_spore" in key)
			and ("overcoat" in key or "safety_goggles" in key)
			and not ("overcoat" in key and "mold_breaker" in key)
		)
		assert_array(found[key]).override_failure_message(key).is_equal([kept_off, not kept_off])


func test_howl_raises_its_user_s_allies_attack_too_but_a_soundproof_s() -> void:
	var raised := {}
	for ally_ability: StringName in [&"", &"soundproof"]:
		for id: StringName in [&"howl", &"power_up_punch"]:
			var battle := _world.battle(
				[
					_world.make(&"plainmon", [id]),
					_world.make(&"leafmon", [&"splash"], 50, {"ability": ally_ability})
				],
				[_world.make(&"plainmon", [&"splash"], 100), _world.make(&"flamon", [&"splash"])]
			)
			battle.setup.double = true
			battle.config.critical_rates.assign([0])
			battle.start()
			battle.choose(WgBattleChoice.use(0))
			battle.choose(WgBattleChoice.use(0))
			battle.play_turn()
			raised["%s %s" % [id, ally_ability]] = [
				battle.active(0, 0).stages[&"attack"], battle.active(0, 1).stages[&"attack"]
			]
	(
		assert_dict(raised)
		. is_equal(
			{
				"howl ": [1, 1],
				"howl soundproof": [1, 0],
				"power_up_punch ": [1, 0],
				"power_up_punch soundproof": [1, 0],
			}
		)
	)


func test_sunsteel_strike_ignores_its_target_s_ability() -> void:
	var left := {}
	for id: StringName in [&"sunsteel_strike", &"iron_head"]:
		var battle := _battle(
			[_world.make(&"plainmon", [id], 100)],
			[_world.make(&"plainmon", [&"splash"], 5, {"ability": &"sturdy"})]
		)
		_use(battle)
		left[id] = battle.sides[1][0].hp
		assert_object(battle.mold_breaking_user).is_null()
	assert_dict(left).is_equal({&"sunsteel_strike": 0, &"iron_head": 1})
