extends GdUnitTestSuite

# A trainer's AI in a rotation battle (feature 46): a level that may
# switch rotates to a better move, never on a tie; a lower level never
# rotates; a fainted front is replaced from the bench.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Amy (AI `level`) and her `foe` against Red's Flamon, Leafmon and
## Birdmon, in rotation, started; no critical hit.
func _rotation(foe: Array, level: int) -> WgBattle:
	var own := [
		_world.make(&"flamon", [&"splash"]),
		_world.make(&"leafmon", [&"splash"]),
		_world.make(&"birdmon", [&"splash"]),
	]
	var setup := WgBattleSetup.wild(own, foe)
	setup.kind = &"trainer"
	setup.rotation = true
	setup.player = "Red"
	var amy := WgTrainer.new()
	amy.id = &"amy"
	amy.name = "Amy"
	amy.ai = level
	setup.trainers.assign([amy])
	setup.trainer_bags.append({})
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


## Icemon (Tackle) at the front, Aquamon (Water Gun) at its left, Plainmon
## (Tackle) at its right.
func _foes() -> Array:
	return [
		_world.make(&"icemon", [&"tackle"]),
		_world.make(&"aquamon", [&"water_gun"]),
		_world.make(&"plainmon", [&"tackle"]),
	]


static func _species(three: Array[WgBattler]) -> Array[String]:
	var found: Array[String] = []
	for each in three:
		found.append(String(each.pokemon.species) if each != null else "")
	return found


func test_a_level_that_may_switch_rotates_to_a_better_move() -> void:
	var battle := _rotation(_foes(), 4)
	var choice := BattleAi.choose(battle, battle.active(1))
	assert_str(choice.rotate).is_equal("left")
	assert_int(choice.move).is_equal(0)
	var front := battle.active(0)
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_array(_species(battle.ring(1))).is_equal(["aquamon", "plainmon", "icemon"])
	assert_int(front.hp).is_less(front.max_hp)


func test_on_a_tie_the_front_stays() -> void:
	var foes := [
		_world.make(&"flamon", [&"tackle"]),
		_world.make(&"flamon", [&"tackle"]),
		_world.make(&"flamon", [&"tackle"]),
	]
	var battle := _rotation(foes, 7)
	for seed in 5:
		battle.seed_all(seed)
		assert_str(BattleAi.choose(battle, battle.active(1)).rotate).is_empty()


func test_a_level_that_may_not_switch_never_rotates() -> void:
	var battle := _rotation(_foes(), 3)
	assert_str(BattleAi.choose(battle, battle.active(1)).rotate).is_empty()
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_array(_species(battle.ring(1))).is_equal(["icemon", "aquamon", "plainmon"])


func test_a_fainted_front_is_replaced_from_the_bench_the_back_staying() -> void:
	var foes := _foes()
	foes.append(_world.make(&"crowmon", [&"tackle"]))
	var battle := _rotation(foes, 4)
	var gone := battle.active(1)
	assert_object(BattleAi.replacement(battle, gone)).is_same(battle.sides[1][3])
