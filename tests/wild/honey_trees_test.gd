extends GdUnitTestSuite

# The honey trees (feature 42), as the reference's: a Pokémon drawn as the
# Honey is slathered, there to fight from 6 hours to 24 hours after, the
# draws' chances, the Munchlax trees, the save.

const World := preload("res://tests/support/walking_world.gd")

## A player's id with no byte divisible by 21: no Munchlax tree.
const PLAIN_ID := 0x01020304
const WAIT := 21540
const LEAVE := 86340

var _world: World
var _trees: WgHoneyTrees
var _clock := [1000]


func before_test() -> void:
	_world = World.new(self)
	_trees = _world.services.honey_trees
	_trees.now = func() -> int: return _clock[0]
	_world.trainer.boy_id = PLAIN_ID
	_clock[0] = 1000


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Tree `id` slathered until a Pokémon is drawn there.
func _slather_with_pokemon(id: int) -> void:
	for seed_value in 50:
		_trees.seed(seed_value)
		_trees.slather(id)
		if int(_trees.tree(id)["column"]) != 0:
			return


## How many of `draws` slathers of tree `id` give each value of `field`.
func _counts(id: int, field: String, draws: int, size: int) -> Array[int]:
	var counts: Array[int] = []
	counts.resize(size)
	counts.fill(0)
	for each in draws:
		_trees.slather(id)
		counts[int(_trees.tree(id)[field])] += 1
	return counts


## Each count in hundredths of `total`, rounded.
func _percents(counts: Array[int], total: int) -> Array[int]:
	var shares: Array[int] = []
	for count in counts:
		shares.append(roundi(count * 100.0 / total))
	return shares


func test_a_pokemon_slathered_for_waits_six_hours_to_fight_and_leaves_at_twenty_four() -> void:
	assert_bool(_trees.has_pokemon(4)).is_false()
	assert_int(_trees.tree(4)["column"]).is_equal(0)
	_slather_with_pokemon(4)
	assert_int(_trees.tree(4)["slathered"]).is_equal(1000)
	assert_bool(_trees.has_pokemon(4)).is_true()
	_clock[0] = 1000 + WAIT
	assert_bool(_trees.can_battle(4)).is_false()
	_clock[0] = 1000 + WAIT + 1
	assert_bool(_trees.can_battle(4)).is_true()
	_clock[0] = 1000 + LEAVE - 1
	assert_bool(_trees.has_pokemon(4)).is_true()
	_clock[0] = 1000 + LEAVE
	assert_array([_trees.has_pokemon(4), _trees.can_battle(4)]).is_equal([false, false])
	assert_dict(_trees.pokemon_in(4)).is_empty()


func test_the_column_the_index_and_the_shakes_are_drawn_with_the_reference_s_chances() -> void:
	_trees.seed(7)
	var draws := 20000
	assert_array(_percents(_counts(0, "column", draws, 3), draws)).is_equal([10, 70, 20])
	assert_array(_percents(_counts(0, "mon_index", draws, 6), draws)).is_equal(
		[40, 20, 20, 10, 5, 5]
	)
	# The shakes of column 1: 20, 59, 20 and 1 in 100.
	var shakes: Array[int] = [0, 0, 0, 0]
	var ones := 0
	for each in draws:
		_trees.slather(1)
		if int(_trees.tree(1)["column"]) == 1:
			ones += 1
			shakes[int(_trees.tree(1)["shakes"])] += 1
	assert_array(_percents(shakes, ones)).is_equal([20, 59, 20, 1])
	# A Munchlax tree: 9, 20, 70 and 1 in 100.
	_world.trainer.boy_id = 0x01020315
	assert_array(_percents(_counts(0, "column", draws, 4), draws)).is_equal([9, 20, 70, 1])


func test_a_byte_of_the_player_s_id_divisible_by_the_trees_count_makes_every_tree_munchlax(
) -> void:
	assert_bool(_trees.is_munchlax_tree(0)).is_false()
	for found: int in [0x01020315, 0x01022A04, 0x013F0304, 0x54020304, 0x00020304]:
		_world.trainer.boy_id = found
		assert_bool(_trees.is_munchlax_tree(5)).override_failure_message("%x" % found).is_true()


func test_the_pokemon_is_its_column_s_at_its_index_and_leaves_the_tree_empty_once_taken() -> void:
	(
		_trees
		. restore(
			{
				"trees":
				{
					"3": {"column": 2, "mon_index": 5, "shakes": 1, "slathered": 0},
					"6": {"column": 3, "mon_index": 2, "shakes": 3, "slathered": 0},
				}
			}
		)
	)
	_clock[0] = WAIT + 1
	var levels := {}
	for each in 200:
		var found := _trees.pokemon_in(3)
		assert_str(found["species"]).is_equal("heracross")
		levels[found["level"]] = true
	(
		assert_array(levels.keys().filter(func(level: int) -> bool: return level < 5 or level > 15))
		. is_empty()
	)
	assert_int(levels.size()).is_equal(11)
	assert_str(_trees.take(6)["species"]).is_equal("munchlax")
	assert_bool(_trees.has_pokemon(6)).is_false()
	assert_dict(_trees.take(6)).is_empty()


func test_the_last_tree_draws_the_last_pokemon_s_index_again_nine_times_in_ten() -> void:
	_trees.seed(3)
	_trees.last_tree = 4
	_trees.last_mon_index = 5
	var draws := 10000
	# 90 in 100 kept, and 5 of the 10 others drawn.
	assert_int(_counts(4, "mon_index", draws, 6)[5]).is_between(8900, 9200)
	assert_int(_counts(6, "mon_index", draws, 6)[5]).is_between(350, 650)


func test_the_save_keeps_the_trees_and_the_last_one_a_tree_not_of_numbers_left() -> void:
	_slather_with_pokemon(2)
	_trees.last_tree = 2
	_trees.last_mon_index = 3
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_trees.state()))
	var tree := _trees.tree(2)
	_trees.reset()
	assert_bool(_trees.has_pokemon(2)).is_false()
	saved["trees"]["x"] = {"column": 1}
	saved["trees"]["7"] = "honey"
	_trees.restore(saved)
	assert_dict(_trees.tree(2)).is_equal(tree)
	assert_array([_trees.last_tree, _trees.last_mon_index]).is_equal([2, 3])
	assert_dict(_trees.state()["trees"]).contains_keys(["2"]).has_size(1)
	# A tree past the count is logged, as the reference's.
	_trees.tree(21)
	assert_array(_world.logged).contains(["ERROR no honey tree 21 (trees 0 to 20)"])
