extends GdUnitTestSuite

# Statuses and the effects of a turn (feature 33): their damage, what stops
# their holder, who cannot have them, and their words.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, the player's Pokémon faster; the moves always hit,
## never a critical hit.
func _battle(own: WgPokemon, foe: WgPokemon, seed := 1) -> WgBattle:
	var battle := _world.battle([own], [foe], seed)
	battle.config.critical_rates.assign([0])
	for move_id: StringName in [
		&"thunder_wave", &"poison_powder", &"toxic", &"will_o_wisp", &"hypnosis"
	]:
		_world.moves.find(move_id).accuracy = 0
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	return battle


## One turn, the player using its move `index`: the keys said.
func _turn(battle: WgBattle, index := 0) -> Array[String]:
	battle.choose(WgBattleChoice.use(index))
	return World.keys(battle.play_turn())


## Two Pokémon that only raise their own attack.
func _quiet(own_species := &"plainmon", foe_species := &"plainmon") -> WgBattle:
	return _battle(
		_world.make(own_species, [&"swords_dance"]), _world.make(foe_species, [&"swords_dance"])
	)


func test_poison_and_burn_take_an_eighth_at_the_end_of_each_turn() -> void:
	# The faster's first, its stages not counted: a level more.
	var battle := _battle(
		_world.make(&"plainmon", [&"swords_dance"], 51), _world.make(&"plainmon", [&"swords_dance"])
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	BattleStatuses.give_status(battle, own, &"burn")
	BattleStatuses.give_status(battle, foe, &"poison")
	var keys := _turn(battle)
	@warning_ignore("integer_division")
	assert_int(own.max_hp - own.hp).is_equal(own.max_hp / 8)
	@warning_ignore("integer_division")
	assert_int(foe.max_hp - foe.hp).is_equal(foe.max_hp / 8)
	# After every move.
	assert_array(keys.slice(-2)).is_equal(
		["wg.battle.hurt_by_burn", "wg.battle.hurt_by_poison.wild"]
	)


func test_toxic_takes_one_more_sixteenth_each_turn_and_starts_again_once_called_back() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"growl"]), _world.make(&"aquamon", [&"growl"])],
		[_world.make(&"plainmon", [&"growl"])]
	)
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"toxic")
	var lost: Array[int] = []
	for _turn_index in 3:
		var before := own.hp
		_turn(battle)
		lost.append(before - own.hp)
	@warning_ignore("integer_division")
	assert_array(lost).is_equal([own.max_hp / 16, own.max_hp * 2 / 16, own.max_hp * 3 / 16])
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	var before := own.hp
	battle.choose(WgBattleChoice.switch_to(0))
	battle.play_turn()
	@warning_ignore("integer_division")
	assert_int(before - own.hp).is_equal(own.max_hp / 16)
	assert_str(own.status).is_equal("toxic")


func test_a_status_can_make_its_holder_faint_and_ends_the_battle() -> void:
	var battle := _quiet()
	var foe: WgBattler = battle.sides[1][0]
	BattleStatuses.give_status(battle, foe, &"poison")
	foe.hp = 3
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.fainted.wild"])
	assert_str(battle.result).is_equal("won")


func test_a_fully_paralysed_pokemon_does_not_act() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	battle.config.paralysis_chance = 100
	BattleStatuses.give_status(battle, own, &"paralysis")
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.fully_paralyzed"])
	assert_array(keys).not_contains(["wg.battle.used"])
	battle.cure(own)
	battle.config.paralysis_chance = 0
	BattleStatuses.give_status(battle, own, &"paralysis")
	assert_array(_turn(battle)).contains(["wg.battle.used"])


func test_sleep_counts_down_at_each_try_and_snore_is_still_used() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"swords_dance", &"snore"]),
		_world.make(&"plainmon", [&"swords_dance"])
	)
	battle.config.sleep_min = 3
	battle.config.sleep_max = 3
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"sleep")
	assert_int(own.status_count).is_equal(3)
	var first := _turn(battle)
	assert_array(first).contains(["wg.battle.fast_asleep"])
	assert_array(first).not_contains(["wg.battle.used"])
	assert_array(_turn(battle, 1)).contains(["wg.battle.fast_asleep", "wg.battle.used"])
	var third := _turn(battle)
	assert_array(third).contains(["wg.battle.woke_up", "wg.battle.used"])
	assert_str(own.status).is_empty()


func test_sleep_lasts_one_to_three_tries() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var counts := {}
	for _try in 200:
		BattleStatuses.give_status(battle, own, &"sleep")
		counts[own.status_count] = true
		battle.cure(own)
	assert_array(counts.keys()).contains_exactly_in_any_order([2, 3, 4])


func test_freeze_stops_until_it_thaws_or_a_thawing_move_is_used() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"swords_dance", &"flame_wheel"]),
		_world.make(&"plainmon", [&"swords_dance"])
	)
	battle.config.thaw_chance = 0
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"freeze")
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.frozen"])
	assert_array(keys).not_contains(["wg.battle.used"])
	assert_array(_turn(battle, 1)).contains(["wg.battle.melted", "wg.battle.used"])
	assert_str(own.status).is_empty()
	battle.config.thaw_chance = 100
	BattleStatuses.give_status(battle, own, &"freeze")
	assert_array(_turn(battle)).contains(["wg.battle.thawed", "wg.battle.used"])


func test_a_fire_blow_or_a_thawing_one_thaws_its_frozen_target() -> void:
	_world.moves.find(&"water_gun").flags.assign([&"thaws"])
	var ember := WgMove.new()
	ember.id = &"ember"
	ember.name = "Ember"
	ember.type = &"fire"
	ember.category = WgMove.Category.SPECIAL
	ember.power = 40
	ember.pp = 25
	_world.moves.register(ember)
	for case: Array in [[&"ember", true], [&"water_gun", true], [&"thunder_shock", false]]:
		var battle := _battle(
			_world.make(&"plainmon", [case[0]], 100), _world.make(&"plainmon", [&"swords_dance"])
		)
		battle.config.thaw_chance = 0
		var foe: WgBattler = battle.sides[1][0]
		BattleStatuses.give_status(battle, foe, &"freeze")
		var keys := _turn(battle)
		assert_bool(foe.status.is_empty()).is_equal(case[1])
		assert_bool(keys.has("wg.battle.thawed.wild")).is_equal(case[1])
		# A blow on another leaves it frozen.
		if case[1]:
			var own: WgBattler = battle.sides[0][0]
			BattleStatuses.give_status(battle, foe, &"freeze")
			var move := battle.moves.find(case[0])
			foe.status_effect.on_post_damage(battle, own, 10, own, move)
			assert_str(foe.status).is_equal("freeze")
	_world.moves.find(&"water_gun").flags.clear()


func test_who_cannot_have_a_status_and_the_words_of_a_status_move() -> void:
	var cases := [
		[&"sparkmon", &"thunder_wave", "wg.battle.cannot.paralysis.wild"],
		[&"mudmon", &"thunder_wave", "wg.battle.cannot.paralysis.wild"],
		[&"flamon", &"will_o_wisp", "wg.battle.cannot.burn.wild"],
		[&"toximon", &"toxic", "wg.battle.cannot.poison.wild"],
		[&"ironmon", &"toxic", "wg.battle.cannot.poison.wild"],
		[&"leafmon", &"poison_powder", "wg.battle.unaffected.wild"],
	]
	for case: Array in cases:
		var battle := _battle(
			_world.make(&"plainmon", [case[1]]), _world.make(case[0], [&"swords_dance"])
		)
		assert_array(_turn(battle)).contains([case[2]])
		assert_str(battle.sides[1][0].status).is_empty()


func test_one_status_at_a_time() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"will_o_wisp", &"thunder_wave"]),
		_world.make(&"plainmon", [&"swords_dance"])
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.status.burn.wild"])
	assert_array(_turn(battle)).contains(["wg.battle.already.burn.wild"])
	assert_array(_turn(battle, 1)).contains(["wg.battle.cannot.paralysis.wild"])
	assert_str(foe.status).is_equal("burn")


func test_a_damaging_move_s_status_kept_out_says_nothing_but_for_sleep() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ember := _world.moves.find(&"ember")
	BattleStatuses.give_status(battle, foe, &"burn")
	battle.play_turn()
	assert_bool(BattleStatuses.give_status(battle, foe, &"burn", own, ember)).is_false()
	assert_bool(BattleStatuses.give_status(battle, foe, &"paralysis", own, ember)).is_false()
	assert_bool(BattleStatuses.give_status(battle, foe, &"sleep", own, ember)).is_false()
	var keys := World.keys(battle.choose(WgBattleChoice.use(0)))
	assert_array(keys).contains(["wg.battle.stays_awake.wild"])
	assert_array(keys).not_contains(
		["wg.battle.already.burn.wild", "wg.battle.cannot.paralysis.wild"]
	)
	# An Ice type is never frozen, said or not.
	var icy := _quiet(&"plainmon", &"icemon")
	assert_bool(BattleStatuses.give_status(icy, icy.sides[1][0], &"freeze")).is_false()


func test_confusion_hurts_its_holder_then_ends() -> void:
	var battle := _quiet()
	battle.config.confusion_min = 3
	battle.config.confusion_max = 3
	battle.config.confusion_chance = 100
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"confusion")
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.is_confused", "wg.battle.hurt_itself"])
	assert_array(keys).not_contains(["wg.battle.used"])
	# 40 power, typeless: 880 × 120 / 50 = 2112, / 120 = 17, + 2 = 19.
	assert_int(own.max_hp - own.hp).is_equal(19)
	assert_array(_turn(battle)).contains(["wg.battle.hurt_itself"])
	var last := _turn(battle)
	assert_array(last).contains(["wg.battle.snapped_out", "wg.battle.used"])
	assert_array(last).not_contains(["wg.battle.is_confused"])
	assert_object(own.effect(&"confusion")).is_null()


func test_confusion_once_and_not_while_asleep() -> void:
	var battle := _battle(
		_world.make(&"plainmon", [&"confuse_ray"]), _world.make(&"plainmon", [&"swords_dance"])
	)
	battle.config.confusion_chance = 0
	battle.config.confusion_min = 5
	battle.config.confusion_max = 5
	assert_array(_turn(battle)).contains(["wg.battle.confused.wild"])
	assert_array(_turn(battle)).contains(["wg.battle.already.confusion.wild"])
	var foe: WgBattler = battle.sides[1][0]
	battle.config.sleep_min = 5
	battle.config.sleep_max = 5
	BattleStatuses.give_status(battle, foe, &"sleep")
	assert_array(_turn(battle)).not_contains(["wg.battle.is_confused.wild"])


func test_a_flinch_stops_only_one_who_has_not_acted() -> void:
	var bite := _world.moves.find(&"bite")
	bite.effect_chance = 0
	var battle := _battle(
		_world.make(&"plainmon", [&"bite"]), _world.make(&"plainmon", [&"swords_dance"])
	)
	var keys := _turn(battle)
	assert_array(keys).contains(["wg.battle.flinched.wild"])
	assert_array(keys).not_contains(["wg.battle.used.wild"])
	# It lasts a turn.
	assert_array(battle.sides[1][0].effects).is_empty()
	battle.sides[1][0].stages[&"speed"] = 6
	keys = _turn(battle)
	assert_array(keys).contains(["wg.battle.used.wild"])
	assert_array(keys).not_contains(["wg.battle.flinched.wild"])
	# Having acted this turn, it does not flinch.
	assert_bool(BattleStatuses.give_status(battle, battle.sides[1][0], &"flinch")).is_false()
	assert_array(battle.sides[1][0].effects).is_empty()


func test_an_added_effect_happens_by_its_chance() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var ember := _world.moves.find(&"ember")
	var procedure := _world.battles.procedure_for(ember)
	var targets: Array[WgBattler] = [foe]
	var worked := 0
	for _try in 3000:
		if procedure.effect_working(battle, own, ember, targets):
			worked += 1
	assert_int(worked).is_between(240, 360)


## Two foes for one move, yet to act: a battle's foe and a second Pokémon
## of its side.
func _two_foes(battle: WgBattle) -> Array[WgBattler]:
	var second := WgBattler.of(_world.make(&"plainmon", [&"swords_dance"]), 1, 1)
	second.wild = true
	var foes: Array[WgBattler] = [battle.sides[1][0], second]
	# Both to act this turn: a flinch can stop them.
	for foe in foes:
		foe.attack_order = 1
	return foes


## How the two foes ended after `play`, `tries` times: each pair of
## outcomes (each foe's status and flinch), counted; each foe healed and
## cured between tries.
func _outcomes(
	battle: WgBattle, foes: Array[WgBattler], tries: int, play: Callable
) -> Dictionary[String, int]:
	var counted: Dictionary[String, int] = {}
	for _try in tries:
		play.call()
		var each: PackedStringArray = []
		for foe in foes:
			each.append("%s %s" % [foe.status, foe.effect(&"flinch") != null])
		var pair := " | ".join(each)
		counted[pair] = counted.get(pair, 0) + 1
		for foe in foes:
			battle.cure(foe)
			foe.effects.clear()
			foe.hp = foe.max_hp
	return counted


## Times, out of `tries`, the two foes ended differently (`_outcomes()`).
func _differ(battle: WgBattle, foes: Array[WgBattler], tries: int, play: Callable) -> int:
	var differ := 0
	var counted := _outcomes(battle, foes, tries, play)
	for pair in counted:
		var halves := pair.split(" | ")
		if halves[0] != halves[1]:
			differ += counted[pair]
	return differ


func test_an_added_effect_is_drawn_for_each_target() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var foes := _two_foes(battle)
	var ember := _world.moves.find(&"ember")
	var procedure := _world.battles.procedure_for(ember)
	# 10 % each: one burnt alone 18 % of the time (the reference: never).
	var differ := _differ(
		battle, foes, 1000, func() -> void: procedure.proceed(battle, own, ember, foes)
	)
	assert_int(differ).is_between(120, 240)


func test_the_status_picked_is_drawn_for_each_target() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var foes := _two_foes(battle)
	var tri := _world.moves.find(&"tri_attack")
	var procedure := _world.battles.procedure_for(tri)
	# A third each, for each: each of the 9 pairs 1 time in 9.
	var counted := _outcomes(
		battle, foes, 900, func() -> void: procedure.deal_status(battle, own, tri, foes)
	)
	assert_int(counted.size()).is_equal(9)
	for pair in counted:
		assert_int(counted[pair]).is_between(60, 140)


func test_a_fang_draws_for_each_target_apart_or_not() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var foes := _two_foes(battle)
	var fang := _world.moves.find(&"fire_fang")
	var procedure := _world.battles.procedure_for(fang)
	var play := func() -> void: procedure.deal_status(battle, own, fang, foes)
	# Drawn once, as the reference: burnt or flinched at even odds, they
	# differ half of the time.
	battle.config.fang_apart = false
	assert_int(_differ(battle, foes, 600, play)).is_between(240, 360)
	# Its chance was drawn before (`effect_working()`): one of the two each
	# time, whatever its chance.
	fang.effect_chance = 50
	for pair in _outcomes(battle, foes, 200, play):
		assert_array(Array(pair.split(" | "))).not_contains([" false"])
	# Apart, each always (its chance 100): both burnt and flinched.
	fang.effect_chance = 100
	battle.config.fang_apart = true
	assert_int(_differ(battle, foes, 50, play)).is_equal(0)
	fang.effect_chance = 50
	# Two draws at 50 % each: four outcomes, the same 1 time in 4.
	assert_int(_differ(battle, foes, 600, play)).is_between(380, 520)


func test_one_status_among_several_picked_by_their_chances() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tri := _world.moves.find(&"tri_attack")
	var procedure := _world.battles.procedure_for(tri)
	var targets: Array[WgBattler] = [foe]
	var counts := {&"burn": 0, &"freeze": 0, &"paralysis": 0}
	for _try in 3000:
		procedure.deal_status(battle, own, tri, targets)
		counts[foe.status] = counts[foe.status] + 1
		battle.cure(foe)
	for status: StringName in counts:
		assert_int(counts[status]).is_between(880, 1120)
