extends GdUnitTestSuite

# Rotation battles' abilities and effects (feature 46): what a rotation
# keeps and what it is not (a switch), the first turn rotated in, Pursuit,
# Sky Drop, the abilities on coming in and the primal weathers, the moves
# on an ally, the bench without the back, a forced move.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


## The foe's choice, aimed at the player's front, whatever it may do.
class Chosen:
	extends WgBattleScript

	var chosen: WgBattleChoice

	func choice_of(_battle: WgBattle, battler: WgBattler) -> WgBattleChoice:
		if chosen == null or battler.side != 1:
			return null
		chosen.target_side = 0
		chosen.target_position = 0
		return chosen


var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var aimed := {"target": &"adjacent_ally", "priority": 5, "effect": &"helping_hand"}
	_add(&"helping_hand", status, aimed)
	_add(&"ally_switch", status, {"target": &"user", "priority": 2, "effect": &"ally_switch"})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _add(id: StringName, category: WgMove.Category, more := {}) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = &"normal"
	move.category = category
	move.accuracy = 0
	move.pp = 10
	for key: String in more:
		move.set(key, more[key])
	_world.moves.register(move)


func _mon(species: StringName, known: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(species, known, 50, {"ability": ability})


## Amy's `foe` against Red's `own`, in rotation, started; no critical hit,
## the damage's roll at its top.
func _rotation(own: Array, foe: Array, seed := 1) -> WgBattle:
	var setup := WgBattleSetup.wild(own, foe)
	setup.kind = &"trainer"
	setup.rotation = true
	setup.player = "Red"
	var amy := WgTrainer.new()
	amy.id = &"amy"
	amy.name = "Amy"
	setup.trainers.assign([amy])
	setup.trainer_bags.append({})
	var battle := _world.battles.create(setup)
	battle.seed_all(seed)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## Red's three, the front's, the left one's and the right one's moves.
func _own(front: Array, left: Array = [&"splash"], right: Array = [&"splash"]) -> Array:
	return [_mon(&"plainmon", front), _mon(&"leafmon", left), _mon(&"birdmon", right)]


## Amy's three, all of `known`.
func _foes(known: Array = [&"splash"]) -> Array:
	return [_mon(&"flamon", known), _mon(&"aquamon", known), _mon(&"icemon", known)]


## The move `index` of the one at the back on the `way` side, rotated in.
static func _rotating(way: StringName, index := 0) -> WgBattleChoice:
	var choice := WgBattleChoice.use(index)
	choice.rotate = way
	return choice


static func _turn(battle: WgBattle, choice: WgBattleChoice) -> Array[String]:
	battle.choose(choice)
	return World.said(battle.play_turn())


func test_fake_out_works_on_the_turn_rotated_in_not_the_next_nor_from_the_back() -> void:
	var battle := _rotation(_own([&"splash"], [&"fake_out"]), _foes())
	var foe := battle.active(1)
	_turn(battle, WgBattleChoice.use(0))
	# At the back since the start, rotated in on the second turn: it works.
	var said := _turn(battle, _rotating(&"left"))
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_array(said).not_contains(["wg.battle.failed"])
	var hurt := foe.hp
	said = _turn(battle, WgBattleChoice.use(0))
	assert_array(said).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(hurt)


func test_mat_block_works_on_the_turn_rotated_in() -> void:
	var slow := [_world.make(&"flamon", [&"jab"], 5), _world.make(&"aquamon", [&"jab"], 5)]
	var battle := _rotation(_own([&"splash"], [&"mat_block"]), slow)
	_turn(battle, WgBattleChoice.use(0))
	var leaf: WgBattler = battle.sides[0][1]
	var said := _turn(battle, _rotating(&"left"))
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_int(leaf.hp).is_equal(leaf.max_hp)


func test_one_rotated_in_by_itself_at_a_turn_s_end_has_its_first_turn_next() -> void:
	var own := _own([&"splash"], [&"fake_out"])
	(own[0] as WgPokemon).hp = 1
	var battle := _rotation(own, _foes([&"tackle"]))
	_turn(battle, WgBattleChoice.use(0))
	var leaf: WgBattler = battle.sides[0][1]
	assert_object(battle.active(0)).is_same(leaf)
	assert_int(leaf.rotated_in).is_equal(battle.turn + 1)
	var foe := battle.active(1)
	_turn(battle, WgBattleChoice.use(0))
	assert_int(foe.hp).is_less(foe.max_hp)


func test_those_at_the_back_come_out_with_the_front() -> void:
	var battle := _rotation(_own([&"splash"]), _foes())
	for battler: WgBattler in battle.sides[0]:
		assert_int(battler.came_out).is_equal(0)


func test_pursuit_never_pursues_a_rotation_and_hits_the_one_rotated_in() -> void:
	var foes := [_mon(&"flamon", [&"pursuit"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(_own([&"splash"]), foes)
	var plain: WgBattler = battle.sides[0][0]
	var leaf: WgBattler = battle.sides[0][1]
	var said := _turn(battle, _rotating(&"left", 0))
	assert_int(plain.hp).is_equal(plain.max_hp)
	assert_int(leaf.hp).is_less(leaf.max_hp)
	assert_int(said.find("wg.battle.rotate.right")).is_less(said.find("wg.battle.used"))


func test_one_rotating_in_to_pursue_a_switch_rotates_first_then_strikes() -> void:
	var own := _own([&"splash"])
	own.append(_mon(&"crowmon"))
	var foes := [_mon(&"flamon"), _mon(&"aquamon", [&"pursuit"]), _mon(&"icemon")]
	var battle := _rotation(own, foes)
	var script := Chosen.new()
	script.chosen = _rotating(&"left")
	battle.setup.battle_script = script
	var plain: WgBattler = battle.sides[0][0]
	var said := _turn(battle, WgBattleChoice.switch_to(3))
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	assert_int(plain.hp).is_less(plain.max_hp)
	var crow: WgBattler = battle.sides[0][3]
	assert_int(crow.hp).is_equal(crow.max_hp)
	assert_int(said.find("wg.battle.rotate.right")).is_less(said.find("wg.battle.used.foe"))
	assert_int(said.find("wg.battle.used.foe")).is_less(said.find("wg.battle.come_back.switch"))


func test_a_target_of_sky_drop_rotated_out_is_let_go_unhurt_the_one_in_acting() -> void:
	var foes := [_mon(&"flamon", [&"sky_drop"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(_own([&"splash"], [&"tackle"]), foes)
	var plain: WgBattler = battle.sides[0][0]
	var leaf: WgBattler = battle.sides[0][1]
	var foe := battle.active(1)
	_turn(battle, WgBattleChoice.use(0))
	assert_object(plain.effect(&"out_of_reach")).is_not_null()
	var said := _turn(battle, _rotating(&"left"))
	# Let go as it rotates out, before the carrier's turn.
	assert_int(said.find("reach plainmon")).is_less(said.find("wg.battle.rotate.right"))
	assert_object(plain.effect(&"out_of_reach")).is_null()
	assert_int(plain.hp).is_equal(plain.max_hp)
	assert_object(leaf.effect(&"out_of_reach")).is_null()
	assert_int(leaf.hp).is_equal(leaf.max_hp)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_object(foe.effect(&"forced_move")).is_null()


func test_abilities_on_coming_in_act_only_for_one_sent_out_at_the_front() -> void:
	var own := [
		_mon(&"plainmon", [&"splash"]),
		_mon(&"leafmon", [&"splash"], &"intimidate"),
		_mon(&"birdmon", [&"splash"], &"intimidate"),
	]
	var battle := _rotation(own, _foes())
	var foe := battle.active(1)
	assert_int(foe.stages.get(&"attack", 0)).is_equal(0)
	_turn(battle, _rotating(&"left", 0))
	assert_int(foe.stages.get(&"attack", 0)).is_equal(0)


func test_the_front_s_ability_on_coming_in_acts_at_the_start() -> void:
	var own := [_mon(&"plainmon", [&"splash"], &"intimidate"), _mon(&"leafmon")]
	var battle := _rotation(own, _foes())
	assert_int(battle.active(1).stages.get(&"attack", 0)).is_equal(-1)


func test_a_primal_weather_ends_as_its_holder_rotates_out_none_coming_in() -> void:
	var own := [
		_mon(&"plainmon", [&"splash"], &"desolate_land"),
		_mon(&"leafmon", [&"splash"], &"primordial_sea"),
		_mon(&"birdmon"),
	]
	var battle := _rotation(own, _foes())
	assert_str(String(battle.weather.name)).is_equal("hardsun")
	_turn(battle, _rotating(&"left", 0))
	assert_object(battle.weather).is_null()


func test_natural_cure_and_regenerator_do_not_act_on_a_rotation() -> void:
	var own := [
		_mon(&"plainmon", [&"splash"], &"natural_cure"),
		_mon(&"leafmon", [&"splash"], &"regenerator"),
		_mon(&"birdmon"),
	]
	var battle := _rotation(own, _foes())
	var plain: WgBattler = battle.sides[0][0]
	var leaf: WgBattler = battle.sides[0][1]
	BattleStatuses.give_status(battle, plain, &"paralysis")
	leaf.hp = leaf.max_hp / 2
	_turn(battle, _rotating(&"left", 0))
	_turn(battle, _rotating(&"right", 0))
	assert_str(String(plain.status)).is_equal("paralysis")
	assert_int(leaf.hp).is_equal(leaf.max_hp / 2)


func test_mean_look_holds_no_rotation() -> void:
	var foes := [_mon(&"flamon", [&"mean_look"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(_own([&"splash"]), foes)
	_turn(battle, WgBattleChoice.use(0))
	assert_bool(battle.can_rotate(battle.active(0), &"left")).is_true()
	_turn(battle, _rotating(&"left", 0))
	assert_object(battle.active(0)).is_same(battle.sides[0][1])


func test_shadow_tag_holds_no_rotation() -> void:
	var foes := [_mon(&"flamon", [&"splash"], &"shadow_tag"), _mon(&"aquamon")]
	var battle := _rotation(_own([&"splash"]), foes)
	assert_bool(battle.can_rotate(battle.active(0), &"right")).is_true()


func test_a_pokemon_recharging_does_not_rotate() -> void:
	var battle := _rotation(_own([&"hyper_beam"]), _foes())
	var plain: WgBattler = battle.sides[0][0]
	_turn(battle, WgBattleChoice.use(0))
	_turn(battle, _rotating(&"left", 0))
	assert_object(battle.active(0)).is_same(plain)


func test_perish_song_s_count_stays_at_the_back() -> void:
	var battle := _rotation(_own([&"perish_song"]), _foes())
	var plain: WgBattler = battle.sides[0][0]
	_turn(battle, WgBattleChoice.use(0))
	var count := plain.effect(&"perish_song").counter
	_turn(battle, _rotating(&"left", 0))
	_turn(battle, WgBattleChoice.use(0))
	assert_int(plain.effect(&"perish_song").counter).is_equal(count)
	assert_bool(plain.is_alive()).is_true()


func test_leech_seed_drains_nothing_at_the_back() -> void:
	var foes := [_mon(&"flamon", [&"leech_seed"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(_own([&"splash"]), foes)
	var plain: WgBattler = battle.sides[0][0]
	var script := Chosen.new()
	script.chosen = WgBattleChoice.use(0)
	battle.setup.battle_script = script
	_turn(battle, WgBattleChoice.use(0))
	assert_object(plain.effect(&"leech_seed")).is_not_null()
	script.chosen = null
	_turn(battle, _rotating(&"left", 0))
	var hp := plain.hp
	_turn(battle, WgBattleChoice.use(0))
	assert_int(plain.hp).is_equal(hp)


func test_a_move_on_an_ally_and_ally_switch_fail() -> void:
	var battle := _rotation(_own([&"helping_hand", &"ally_switch"]), _foes())
	var said := _turn(battle, WgBattleChoice.use(0))
	assert_array(said).contains(["wg.battle.failed"])
	said = _turn(battle, WgBattleChoice.use(1))
	assert_array(said).contains(["wg.battle.failed"])
	assert_object(battle.active(0)).is_same(battle.sides[0][0])


func test_heal_bell_cures_those_at_the_back() -> void:
	var battle := _rotation(_own([&"heal_bell"]), _foes())
	var leaf: WgBattler = battle.sides[0][1]
	BattleStatuses.give_status(battle, leaf, &"paralysis")
	_turn(battle, WgBattleChoice.use(0))
	assert_str(String(leaf.status)).is_empty()


func test_roar_brings_one_from_the_bench_never_from_the_back() -> void:
	var own := _own([&"splash"])
	own.append(_mon(&"crowmon"))
	var foes := [_mon(&"flamon", [&"roar"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(own, foes)
	_turn(battle, WgBattleChoice.use(0))
	assert_object(battle.active(0)).is_same(battle.sides[0][3])
	assert_str(String(battle.sides[0][1].ring)).is_equal("left")


func test_roar_with_the_bench_empty_fails_the_back_staying() -> void:
	var foes := [_mon(&"flamon", [&"roar"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(_own([&"splash"]), foes)
	var said := _turn(battle, WgBattleChoice.use(0))
	assert_array(said).contains(["wg.battle.failed"])
	assert_object(battle.active(0)).is_same(battle.sides[0][0])


func test_u_turn_with_the_bench_empty_asks_no_switch() -> void:
	var battle := _rotation(_own([&"u_turn"]), _foes())
	_turn(battle, WgBattleChoice.use(0))
	assert_object(battle.offered).is_null()
	assert_object(battle.active(0)).is_same(battle.sides[0][0])


func test_struggle_with_a_rotation_when_the_one_coming_has_no_pp() -> void:
	var battle := _rotation(_own([&"splash"], [&"tackle"]), _foes())
	var leaf: WgBattler = battle.sides[0][1]
	leaf.moves[0].pp = 0
	var foe := battle.active(1)
	var said := _turn(battle, _rotating(&"left", 0))
	assert_object(battle.active(0)).is_same(leaf)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_int(leaf.hp).is_less(leaf.max_hp)
	assert_array(said).contains(["wg.battle.used"])


func test_future_sight_strikes_the_one_at_the_front_that_turn() -> void:
	var foes := [_mon(&"flamon", [&"future_sight"]), _mon(&"aquamon"), _mon(&"icemon")]
	var battle := _rotation(_own([&"splash"]), foes)
	var script := Chosen.new()
	script.chosen = WgBattleChoice.use(0)
	battle.setup.battle_script = script
	_turn(battle, WgBattleChoice.use(0))
	script.chosen = null
	var plain: WgBattler = battle.sides[0][0]
	var leaf: WgBattler = battle.sides[0][1]
	_turn(battle, _rotating(&"left", 0))
	_turn(battle, WgBattleChoice.use(0))
	_turn(battle, WgBattleChoice.use(0))
	assert_int(plain.hp).is_equal(plain.max_hp)
	assert_int(leaf.hp).is_less(leaf.max_hp)
