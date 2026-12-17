extends GdUnitTestSuite

# Moves of their own damage (feature 33, step 5): fixed, by level, by HP,
# one-hit KO, variable power, the stats they read, what they do when they
# fail; a move's history and why it failed.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const TypeChange := preload("res://addons/wildgrass/battle/effects/type_change.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


## An effect keeping every move off its holder (Protect's kind).
class Shield:
	extends WgBattleEffect

	func on_move_prevention_target(
		_battle: WgBattle, _user: WgBattler, target: WgBattler, _move: WgMove
	) -> bool:
		return target == holder


## An effect turning every move of its holder to Fire.
class Firing:
	extends WgBattleEffect

	func on_move_type_change(
		_battle: WgBattle,
		_user: WgBattler,
		_targets: Array[WgBattler],
		_move: WgMove,
		_type: StringName
	) -> StringName:
		return &"fire"


## A procedure keeping why it failed.
class Recorder:
	extends WgMoveProcedure

	var reason := &"none"

	func on_failure(
		_battle: WgBattle,
		_user: WgBattler,
		_move: WgMove,
		_targets: Array[WgBattler],
		why: StringName
	) -> void:
		reason = why


## A procedure keeping each link of its chain called, with its targets'
## party indexes: `stop_at` answers false; the added effect works on the
## targets of `working`.
class Chain:
	extends WgMoveProcedure

	var called: Array[String] = []
	var stop_at := ""
	var working: Array[WgBattler] = []

	func deal_damage(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
	) -> bool:
		return _link("damage", targets)

	func effect_working(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
	) -> bool:
		return _link("working", targets) and targets[0] in working

	func deal_status(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
	) -> bool:
		return _link("status", targets)

	func deal_stats(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
	) -> bool:
		return _link("stats", targets)

	func deal_effect(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
	) -> bool:
		return _link("effect", targets)

	func _link(link: String, targets: Array[WgBattler]) -> bool:
		called.append(
			"%s %s" % [link, targets.map(func(one: WgBattler) -> int: return one.party_index)]
		)
		return link != stop_at


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the foe only splashing about.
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


## The HP `battler` lost in `events`, each blow's.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append(event.from - event.to)
	return found


## The procedure of the move `id`.
func _procedure(battle: WgBattle, id: StringName) -> WgMoveProcedure:
	return battle.procedures.procedure_for(_world.moves.find(id))


## The power of the move `id` from the player's Pokémon on the foe.
func _power(battle: WgBattle, id: StringName) -> int:
	return _procedure(battle, id).power_of(
		battle, battle.sides[0][0], battle.sides[1][0], _world.moves.find(id)
	)


## A battle of `move` from a plainmon of `level` on a plainmon of `foe_level`.
func _plain(move: StringName, level := 50, foe_level := 50) -> WgBattle:
	return _battle(
		[_world.make(&"plainmon", [move], level)],
		[_world.make(&"plainmon", [&"splash"], foe_level)]
	)


func _minimized(battler: WgBattler) -> void:
	var minimize := WgBattleEffect.new()
	minimize.name = &"minimize"
	battler.add_effect(minimize)


func test_a_move_s_use_is_remembered_with_whether_it_reached_its_target() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle", &"guillotine"])],
		[_world.make(&"plainmon", [&"splash"], 60)]
	)
	var own: WgBattler = battle.sides[0][0]
	_use(battle)
	_use(battle, 1)
	assert_int(own.history.size()).is_equal(2)
	assert_str(String(own.last_used()["move"].id)).is_equal("guillotine")
	assert_bool(own.last_used()["success"]).is_false()
	assert_str(String(own.last_used(true)["move"].id)).is_equal("tackle")
	assert_int(own.last_used(true)["turn"]).is_less(own.last_used()["turn"])


func test_a_one_hit_ko_move_cannot_touch_a_higher_level() -> void:
	var battle := _plain(&"guillotine", 50, 51)
	var events := _use(battle)
	assert_array(_lost(events, battle.sides[1][0])).is_empty()
	assert_array(World.keys(events)).contains(["wg.battle.failed_to_affect.wild"])
	assert_array(World.keys(events)).not_contains(["wg.battle.avoided.wild"])


func test_a_one_hit_ko_move_s_chance_grows_with_the_level_gap() -> void:
	var battle := _plain(&"guillotine", 60, 50)
	var procedure := _procedure(battle, &"guillotine")
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var move := _world.moves.find(&"guillotine")
	assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(40.0)
	foe.level = 60
	assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(30.0)
	battle.config.ohko_chance = 50
	assert_float(procedure.chance_of_hit(battle, own, foe, move)).is_equal(50.0)


func test_a_one_hit_ko_takes_all_the_hp_and_says_so_before_the_faint() -> void:
	var battle := _plain(&"guillotine", 100, 30)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp - 1
	var events := _use(battle)
	assert_array(_lost(events, foe)).is_equal([foe.max_hp - 1])
	assert_array(World.keys(events)).contains_exactly(
		["wg.battle.used", "wg.battle.one_hit_ko", "wg.battle.fainted.wild"]
	)


func test_sheer_cold_does_nothing_to_an_ice_type_only() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"sheer_cold"], 100)], [_world.make(&"icemon", [&"splash"], 30)]
	)
	var events := _use(battle)
	assert_array(_lost(events, battle.sides[1][0])).is_empty()
	assert_array(World.keys(events)).contains(["wg.battle.no_effect.wild"])
	battle = _battle(
		[_world.make(&"plainmon", [&"sheer_cold"], 100)], [_world.make(&"flamon", [&"splash"], 30)]
	)
	assert_bool((battle.sides[1][0] as WgBattler).is_alive()).is_true()
	_use(battle)
	assert_bool((battle.sides[1][0] as WgBattler).is_alive()).is_false()


func test_a_fixed_damage_is_its_own_with_no_critical_hit() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"sonic_boom", &"odd_boom"])],
		[_world.make(&"flamon", [&"splash"], 100)]
	)
	battle.config.critical_rates.assign([100000])
	var foe: WgBattler = battle.sides[1][0]
	var events := _use(battle)
	assert_array(_lost(events, foe)).is_equal([20])
	assert_array(World.keys(events)).not_contains(["wg.battle.critical"])
	# A move not in `fixed_damages`: 1, its type's effectiveness not said.
	events = _use(battle, 1)
	assert_array(_lost(events, foe)).is_equal([1])
	assert_array(World.keys(events)).not_contains(
		["wg.battle.not_very_effective.wild", "wg.battle.super_effective.wild"]
	)
	# Dragon Rage's 40, the config's other default.
	assert_dict(WgBattleConfig.new().fixed_damages).is_equal({"sonic_boom": 20, "dragon_rage": 40})


func test_a_fixed_damage_does_nothing_where_its_type_does_nothing() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"sonic_boom"])], [_world.make(&"spookmon", [&"splash"])]
	)
	var events := _use(battle)
	assert_array(_lost(events, battle.sides[1][0])).is_empty()
	assert_array(World.keys(events)).contains(["wg.battle.no_effect.wild"])


func test_a_level_damage_is_its_user_s_level() -> void:
	var battle := _plain(&"seismic_toss", 37, 100)
	assert_array(_lost(_use(battle), battle.sides[1][0])).is_equal([37])


func test_super_fang_takes_half_the_hp_at_least_1() -> void:
	var battle := _plain(&"super_fang", 50, 100)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 101
	assert_array(_lost(_use(battle), foe)).is_equal([50])
	foe.hp = 1
	assert_array(_lost(_use(battle), foe)).is_equal([1])


func test_false_swipe_leaves_1_hp_even_at_1() -> void:
	var battle := _plain(&"false_swipe", 100, 50)
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 2
	assert_array(_lost(_use(battle), foe)).is_equal([1])
	assert_array(_lost(_use(battle), foe)).is_equal([0])
	assert_int(foe.hp).is_equal(1)


func test_a_full_crit_move_always_lands_a_critical_hit() -> void:
	var battle := _plain(&"full_crit", 50, 100)
	assert_array(World.keys(_use(battle))).contains(["wg.battle.critical"])


func test_sacred_sword_ignores_the_target_s_defense_and_evasion_stages() -> void:
	var plain := _plain(&"sacred_sword", 50, 100)
	var dealt := _lost(_use(plain), plain.sides[1][0])
	var raised := _plain(&"sacred_sword", 50, 100)
	raised.sides[1][0].stages[&"defense"] = 6
	raised.sides[1][0].stages[&"evasion"] = 6
	assert_array(_lost(_use(raised), raised.sides[1][0])).is_equal(dealt)
	# Its user's accuracy still counts.
	raised.sides[0][0].stages[&"accuracy"] = -3
	(
		assert_float(
			_procedure(raised, &"sacred_sword").chance_of_hit(
				raised, raised.sides[0][0], raised.sides[1][0], _world.moves.find(&"sacred_sword")
			)
		)
		. is_equal(50.0)
	)


func test_psyshock_hits_the_defense_with_the_special_attack() -> void:
	var plain := _plain(&"psyshock", 50, 100)
	var dealt: int = _lost(_use(plain), plain.sides[1][0])[0]
	var special := _plain(&"psyshock", 50, 100)
	special.sides[1][0].stages[&"special_defense"] = 6
	special.sides[0][0].stages[&"attack"] = -6
	assert_array(_lost(_use(special), special.sides[1][0])).is_equal([dealt])
	var guarded := _plain(&"psyshock", 50, 100)
	guarded.sides[1][0].stages[&"defense"] = 2
	assert_int(_lost(_use(guarded), guarded.sides[1][0])[0]).is_less(dealt)


func test_psyshock_and_sacred_sword_count_the_target_s_types_as_its_effects_say() -> void:
	for move_id: StringName in [&"psyshock", &"sacred_sword"]:
		var battle := _battle(
			[_world.make(&"plainmon", [move_id], 50)], [_world.make(&"shademon", [&"splash"], 50)]
		)
		battle.config.random_min = 100
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var move := _world.moves.find(move_id)
		var procedure := _procedure(battle, move_id)
		# Identified: its Ghost type hit ×1, its Rock type ×0.5.
		var by: Array[StringName] = [&"normal"]
		foe.add_effect(TypeChange.new(&"foresight", &"ghost", by))
		var neutral := BattleFormulas.damage(
			battle,
			own,
			foe,
			move,
			false,
			-1,
			&"defense" if move_id == &"psyshock" else &"",
			true,
			[1.0] as Array[float]
		)
		assert_int(procedure.damage_of(battle, own, foe, move, false)).is_equal(
			floori(neutral * 0.5)
		)


func test_stomp_hits_a_minimized_target_twice_as_hard_and_surely() -> void:
	var battle := _plain(&"stomp")
	assert_int(_power(battle, &"stomp")).is_equal(65)
	_minimized(battle.sides[1][0])
	assert_int(_power(battle, &"stomp")).is_equal(130)
	_world.moves.find(&"stomp").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	assert_array(_lost(_use(battle), battle.sides[1][0])).has_size(1)


func test_flail_s_power_grows_as_its_user_s_hp_falls() -> void:
	var battle := _plain(&"flail")
	var own: WgBattler = battle.sides[0][0]
	own.max_hp = 100
	var powers := []
	for hp: int in [71, 69, 68, 36, 35, 21, 20, 11, 10, 5, 4, 1]:
		own.hp = hp
		powers.append(_power(battle, &"flail"))
	# By 48ths: 33 and more, 17, 10, 5, 2.
	assert_array(powers).is_equal([20, 20, 40, 40, 80, 80, 100, 100, 150, 150, 200, 200])


func test_eruption_s_power_follows_its_user_s_hp_at_least_1() -> void:
	var battle := _battle(
		[_world.make(&"flamon", [&"eruption"])], [_world.make(&"plainmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	own.max_hp = 200
	own.hp = 200
	assert_int(_power(battle, &"eruption")).is_equal(150)
	own.hp = 99
	assert_int(_power(battle, &"eruption")).is_equal(74)
	own.hp = 1
	assert_int(_power(battle, &"eruption")).is_equal(1)


func test_wring_out_s_power_follows_its_target_s_hp_at_least_1() -> void:
	var battle := _plain(&"wring_out")
	var foe: WgBattler = battle.sides[1][0]
	foe.max_hp = 200
	foe.hp = 200
	assert_int(_power(battle, &"wring_out")).is_equal(120)
	foe.hp = 99
	assert_int(_power(battle, &"wring_out")).is_equal(59)
	foe.hp = 1
	assert_int(_power(battle, &"wring_out")).is_equal(1)


func test_low_kick_s_power_grows_with_its_target_s_weight() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"low_kick"])], [_world.make(&"flamon", [&"splash"])]
	)
	var form: WgSpeciesForm = _world.species.find(&"flamon").forms[0]
	var powers := []
	for weight: float in [9.9, 10.0, 24.9, 25.0, 50.0, 100.0, 199.9, 200.0]:
		form.weight = weight
		powers.append(_power(battle, &"low_kick"))
	assert_array(powers).is_equal([20, 40, 40, 60, 80, 100, 100, 120])


func test_heavy_slam_s_power_grows_as_its_target_is_lighter() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"heavy_slam"])], [_world.make(&"flamon", [&"splash"])]
	)
	_world.species.find(&"plainmon").forms[0].weight = 100.0
	var form: WgSpeciesForm = _world.species.find(&"flamon").forms[0]
	var powers := []
	for weight: float in [50.1, 50.0, 33.4, 33.3, 25.1, 25.0, 20.1, 20.0]:
		form.weight = weight
		powers.append(_power(battle, &"heavy_slam"))
	assert_array(powers).is_equal([40, 60, 60, 80, 80, 100, 100, 120])
	_minimized(battle.sides[1][0])
	assert_int(_power(battle, &"heavy_slam")).is_equal(240)


func test_stored_power_counts_its_user_s_raised_stages() -> void:
	var battle := _plain(&"stored_power")
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"attack"] = 2
	own.stages[&"defense"] = -1
	own.stages[&"speed"] = 1
	battle.sides[1][0].stages[&"attack"] = 6
	assert_int(_power(battle, &"stored_power")).is_equal(80)


## The six IVs: 31 for those of `odd`, 30 for the others.
static func _ivs(odd: Array) -> Dictionary:
	var ivs := {}
	for stat in WgPokemon.STATS:
		ivs[stat] = 31 if stat in odd else 30
	return ivs


## A battle of Hidden Power from a plainmon of `ivs` on a `foe`.
func _hidden_power(ivs: Dictionary, foe := &"plainmon") -> WgBattle:
	return _battle(
		[_world.make(&"plainmon", [&"hidden_power"], 50, {"ivs": ivs})],
		[_world.make(foe, [&"splash"])]
	)


func test_hidden_power_takes_the_type_its_user_s_ivs_make_its_power_its_own() -> void:
	# Each IV's lowest bit, HP first: none odd, 0, Fighting; Speed's
	# alone, 8, Flying; Special Attack's alone, 16, Ground; all, Dark.
	for case: Array in [
		[[], &"fighting"],
		[[&"speed"], &"flying"],
		[[&"special_attack"], &"ground"],
		[WgPokemon.STATS, &"dark"],
	]:
		var battle := _hidden_power(_ivs(case[0]))
		var move := _world.moves.find(&"hidden_power")
		var played := _procedure(battle, &"hidden_power").played_move(
			battle, battle.sides[0][0], move
		)
		assert_array([played.type, played.power]).is_equal([case[1], 60])
	assert_str(_world.moves.find(&"hidden_power").type).is_equal("normal")


func test_hidden_power_s_type_is_one_no_effect_changes() -> void:
	# Fighting: a Ghost takes nothing, though its user's effect turns its
	# moves to Fire, as Tackle's.
	var fighting := _hidden_power(_ivs([]), &"spookmon")
	(fighting.sides[0][0] as WgBattler).add_effect(Firing.new())
	_use(fighting)
	assert_int(fighting.sides[1][0].hp).is_equal(fighting.sides[1][0].max_hp)
	var tackle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"spookmon", [&"splash"])]
	)
	(tackle.sides[0][0] as WgBattler).add_effect(Firing.new())
	_use(tackle)
	assert_int(tackle.sides[1][0].hp).is_less(tackle.sides[1][0].max_hp)
	# Dark: it hits a Ghost, which its own Normal would not.
	var dark := _hidden_power(_ivs(WgPokemon.STATS), &"spookmon")
	_use(dark)
	assert_int(dark.sides[1][0].hp).is_less(dark.sides[1][0].max_hp)


func test_punishment_counts_its_target_s_raised_stages_up_to_7() -> void:
	var battle := _plain(&"punishment")
	var foe: WgBattler = battle.sides[1][0]
	battle.sides[0][0].stages[&"attack"] = 6
	assert_int(_power(battle, &"punishment")).is_equal(60)
	foe.stages[&"attack"] = 1
	foe.stages[&"defense"] = -2
	assert_int(_power(battle, &"punishment")).is_equal(80)
	foe.stages[&"attack"] = 6
	foe.stages[&"speed"] = 3
	assert_int(_power(battle, &"punishment")).is_equal(200)


func test_a_jump_kick_that_reaches_nothing_crashes_its_user() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"jump_kick"])], [_world.make(&"spookmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var events := _use(battle)
	@warning_ignore("integer_division")
	assert_array(_lost(events, own)).is_equal([own.max_hp / 2])
	var keys := World.keys(events)
	assert_int(keys.find("wg.battle.no_effect.wild")).is_less(keys.find("wg.battle.crashed"))


func test_a_jump_kick_that_misses_crashes_its_user_before_it_faints() -> void:
	var battle := _plain(&"jump_kick")
	_world.moves.find(&"jump_kick").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var keys := World.keys(_use(battle))
	assert_array(keys).contains(["wg.battle.avoided.wild"])
	assert_int(keys.find("wg.battle.crashed")).is_less(keys.find("wg.battle.fainted"))


func test_a_move_kept_off_its_target_does_nothing_and_a_jump_kick_crashes() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"jump_kick"])], [_world.make(&"plainmon", [&"tackle"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"speed"] = 6
	var shield := Shield.new()
	shield.name = &"shield"
	foe.add_effect(shield)
	var events := _use(battle)
	assert_array(_lost(events, foe)).is_empty()
	@warning_ignore("integer_division")
	assert_array(_lost(events, own).slice(0, 1)).is_equal([own.max_hp / 2])
	assert_bool(own.last_used()["success"]).is_false()
	# The foe's own move is not kept off by its shield.
	assert_bool(foe.last_used()["success"]).is_true()


func test_a_jump_kick_kept_from_its_user_does_not_crash() -> void:
	var battle := _plain(&"jump_kick")
	battle.config.paralysis_chance = 100
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"paralysis")
	var events := _use(battle)
	assert_array(_lost(events, own)).is_empty()
	assert_array(World.keys(events)).not_contains(["wg.battle.crashed"])
	assert_bool(own.last_used()["success"]).is_false()


func test_explosion_faints_its_user_after_its_blow() -> void:
	var battle := _plain(&"explosion", 50, 100)
	var own: WgBattler = battle.sides[0][0]
	var events := _use(battle)
	assert_array(_lost(events, battle.sides[1][0])).has_size(1)
	assert_array(_lost(events, own)).is_equal([own.max_hp])


func test_explosion_faints_its_user_even_when_it_misses_or_cannot_touch() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"explosion"])], [_world.make(&"spookmon", [&"splash"])]
	)
	_use(battle)
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_false()
	battle = _plain(&"explosion")
	_world.moves.find(&"explosion").accuracy = 1
	battle.sides[1][0].stages[&"evasion"] = 6
	_use(battle)
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_false()


func test_explosion_with_no_target_left_spares_its_user() -> void:
	var battle := _plain(&"explosion")
	var own: WgBattler = battle.sides[0][0]
	var no_one: Array[WgBattler] = []
	_procedure(battle, &"explosion").on_failure(
		battle, own, _world.moves.find(&"explosion"), no_one, &"no_target"
	)
	assert_bool(own.is_alive()).is_true()


func test_a_failure_is_given_its_reason() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"spookmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _world.moves.find(&"tackle")
	var targets: Array[WgBattler] = [foe]
	var recorder := Recorder.new()
	# Immune before the accuracy is drawn: a move that would miss is not
	# "avoided".
	tackle.accuracy = 1
	foe.stages[&"evasion"] = 6
	battle.events.clear()
	assert_bool(recorder.proceed(battle, own, tackle, targets)).is_false()
	assert_str(String(recorder.reason)).is_equal("immunity")
	var said := " ".join(World.keys(battle.events))
	assert_str(said).contains("wg.battle.no_effect")
	assert_str(said).not_contains("wg.battle.avoided")
	foe.stages[&"evasion"] = 0
	tackle.accuracy = 100
	var shield := Shield.new()
	shield.name = &"shield"
	own.add_effect(shield)
	targets = [own]
	recorder.proceed(battle, foe, _world.moves.find(&"water_gun"), targets)
	assert_str(String(recorder.reason)).is_equal("blocked")
	shield.kill()
	tackle.accuracy = 1
	own.stages[&"evasion"] = 6
	recorder.proceed(battle, foe, tackle, targets)
	assert_str(String(recorder.reason)).is_equal("accuracy")


func test_the_chain_stops_at_a_false_link_its_added_effect_drawn_for_each_target() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"])], [_world.make(&"plainmon", [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var second := WgBattler.of(_world.make(&"plainmon", [&"splash"]), 1, 1)
	var targets: Array[WgBattler] = [battle.sides[1][0], second]
	var tackle := _world.moves.find(&"tackle")
	var chain := Chain.new()
	chain.stop_at = "damage"
	assert_bool(chain.proceed(battle, own, tackle, targets)).is_true()
	assert_array(chain.called).is_equal(["damage [0, 1]"])
	# Working on none: the chain ends there.
	chain.called.clear()
	chain.stop_at = ""
	chain.proceed(battle, own, tackle, targets)
	assert_array(chain.called).is_equal(["damage [0, 1]", "working [0]", "working [1]"])
	# On the second only: the rest on it alone.
	chain.called.clear()
	chain.working = [second]
	chain.proceed(battle, own, tackle, targets)
	assert_array(chain.called.slice(3)).is_equal(["status [1]", "stats [1]", "effect [1]"])
	chain.called.clear()
	chain.stop_at = "status"
	chain.proceed(battle, own, tackle, targets)
	assert_array(chain.called.slice(3)).is_equal(["status [1]"])
	chain.called.clear()
	chain.stop_at = "stats"
	chain.proceed(battle, own, tackle, targets)
	assert_array(chain.called.slice(3)).is_equal(["status [1]", "stats [1]"])


func test_healing_a_full_battler_gives_nothing() -> void:
	var battle := _plain(&"tackle")
	var own: WgBattler = battle.sides[0][0]
	var before := battle.events.size()
	assert_int(BattleHealth.heal(battle, own, 20)).is_equal(0)
	assert_int(battle.events.size()).is_equal(before)


## The foe of a fire fang, its user faster: whether it was burnt, flinched.
func _fanged(seed: int, apart: bool) -> Array[bool]:
	var battle := _battle(
		[_world.make(&"plainmon", [&"fire_fang"])],
		[_world.make(&"plainmon", [&"splash"], 100)],
		seed
	)
	battle.config.fang_apart = apart
	battle.sides[0][0].stages[&"speed"] = 6
	var keys := World.keys(_use(battle))
	return [battle.sides[1][0].status == &"burn", keys.has("wg.battle.flinched.wild")]


func test_a_fang_burns_or_makes_flinch_never_both() -> void:
	var seen := {}
	for seed in 12:
		var given := _fanged(seed, false)
		assert_bool(given[0] != given[1]).is_true()
		seen[given] = true
	assert_int(seen.size()).is_equal(2)


func test_a_fang_drawn_apart_may_do_both() -> void:
	assert_array(_fanged(1, true)).is_equal([true, true])


func test_a_fang_drawn_apart_draws_each_on_its_own_chance_only() -> void:
	_world.moves.find(&"fire_fang").effect_chance = 50
	var none := 0
	for seed in 40:
		if _fanged(seed, true) == [false, false]:
			none += 1
	# A quarter of the times on its own draws; past half with one draw more.
	assert_int(none).is_between(4, 16)


func test_wrong_move_numbers_are_reset() -> void:
	var own := WgBattleConfig.new()
	own.multi_hit_counts.assign([2, 0])
	own.recoil_factor = 0.0
	own.drain_factor = -1.0
	own.recoil_factors["double_edge"] = 0.0
	var config := WgBattleConfig.new()
	var problems := config.take_from(own, WgBattleConfig.new())
	assert_int(problems.size()).is_equal(4)
	assert_array(config.multi_hit_counts).is_equal(WgBattleConfig.MAIN_GAMES_MULTI_HIT)
	assert_float(config.recoil_factor).is_equal(4.0)
	assert_float(config.drain_factor).is_equal(2.0)
	assert_bool(config.recoil_factors.has("double_edge")).is_false()
	assert_bool(config.recoil_factors.has("brave_bird")).is_true()
	own = WgBattleConfig.new()
	own.multi_hit_counts.assign([])
	config = WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(1)
	assert_array(config.multi_hit_counts).is_equal(WgBattleConfig.MAIN_GAMES_MULTI_HIT)


func test_freeze_dry_is_super_effective_on_water_whatever_its_type() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"freeze_dry", &"ice_beam"])],
		[_world.make(&"aquamon", [&"splash"]), _world.make(&"reedmon", [&"splash"])]
	)
	var user: WgBattler = battle.sides[0][0]
	var found := {}
	for id: StringName in [&"freeze_dry", &"ice_beam"]:
		var move := _world.moves.find(id)
		for foe: WgBattler in [battle.sides[1][0], battle.sides[1][1], user]:
			var key := "%s %s" % [id, foe.pokemon.species]
			found[key] = _procedure(battle, id).effectiveness_of(battle, user, foe, move)
	(
		assert_dict(found)
		. is_equal(
			{
				"freeze_dry aquamon": 2.0,
				"freeze_dry reedmon": 4.0,
				"freeze_dry plainmon": 1.0,
				"ice_beam aquamon": 1.0,
				"ice_beam reedmon": 2.0,
				"ice_beam plainmon": 1.0,
			}
		)
	)
	var blow := _battle(
		[_world.make(&"plainmon", [&"freeze_dry"])], [_world.make(&"aquamon", [&"splash"])]
	)
	assert_array(World.said(_use(blow))).contains(["wg.battle.super_effective.wild"])
