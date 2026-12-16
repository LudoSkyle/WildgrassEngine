extends GdUnitTestSuite

# Aroma Veil (design 39, batch 2).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


func _mon(moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A wild battle, started, nothing said yet; `double` two on each side.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A turn, the player's Pokémon each choosing its first move at `aims`
## (side, position), or the first foe; what is said.
func _turn(battle: WgBattle, aims: Array = [[1, 0]]) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	for aim: Array in aims:
		events.append_array(battle.choose(WgBattleChoice.use(0, aim[0], aim[1])))
	events.append_array(battle.play_turn())
	return World.said(events)


func _no_effects(said: Array[String]) -> int:
	return (
		said
		. filter(func(line: String) -> bool: return line.begins_with("wg.battle.no_effect"))
		. size()
	)


func test_a_taunt_doesn_t_affect_its_holder_its_banner_then_no_effect() -> void:
	var battle := _battle([_mon([&"taunt"])], [_mon([&"splash"], &"aroma_veil")])
	var said := _turn(battle)
	var banner := said.find("ability plainmon")
	assert_int(banner).is_not_equal(-1)
	assert_str(said[banner + 1]).starts_with("wg.battle.no_effect")
	assert_object(battle.active(1, 0).effect(&"taunt")).is_null()


func test_disable_doesn_t_affect_its_holder_as_the_main_games() -> void:
	var battle := _battle([_mon([&"disable"])], [_mon([&"splash"], &"aroma_veil")])
	_turn(battle)
	battle.events.clear()
	var said := _turn(battle)
	assert_array(said).contains(["ability plainmon"])
	assert_object(battle.active(1, 0).effect(&"disable")).is_null()


func test_encore_studio_s_mental_flag_doesn_t_affect_its_holder() -> void:
	var battle := _battle([_mon([&"encore"])], [_mon([&"splash"], &"aroma_veil")])
	var said := _turn(battle)
	var banner := said.find("ability plainmon")
	assert_int(banner).is_not_equal(-1)
	assert_str(said[banner + 1]).starts_with("wg.battle.no_effect")


func test_attract_doesn_t_affect_its_holder() -> void:
	var own := _mon([&"attract"])
	own.gender = WgPokemon.Gender.MALE
	var foe := _mon([&"splash"], &"aroma_veil")
	foe.gender = WgPokemon.Gender.FEMALE
	var battle := _battle([own], [foe])
	var said := _turn(battle)
	var banner := said.find("ability plainmon")
	assert_int(banner).is_not_equal(-1)
	assert_str(said[banner + 1]).starts_with("wg.battle.no_effect")
	assert_object(battle.active(1, 0).effect(&"attract")).is_null()


func test_its_allies_are_kept_off_too_heal_block_as_well_as_the_main_games() -> void:
	var battle := _battle(
		[_mon([&"taunt"]), _mon([&"heal_block"])], [_mon(), _mon([&"splash"], &"aroma_veil")], true
	)
	var said := _turn(battle, [[1, 0], [1, 0]])
	for position in 2:
		var foe := battle.active(1, position)
		assert_object(foe.effect(&"taunt")).is_null()
		assert_object(foe.effect(&"heal_block")).is_null()
	assert_int(said.count("ability plainmon")).is_equal(3)
	assert_int(_no_effects(said)).is_equal(3)


func test_a_foe_s_ally_without_it_is_not_kept_off() -> void:
	var battle := _battle(
		[_mon([&"taunt"]), _mon([&"splash"], &"aroma_veil")], [_mon(), _mon()], true
	)
	_turn(battle, [[1, 0], [1, 0]])
	assert_object(battle.active(1, 0).effect(&"taunt")).is_not_null()


func test_a_move_giving_nothing_mental_still_affects_it() -> void:
	var battle := _battle([_mon([&"growl"])], [_mon([&"splash"], &"aroma_veil")])
	var said := _turn(battle)
	assert_array(said).not_contains(["ability plainmon"])
	assert_int(battle.active(1, 0).stages[&"attack"]).is_equal(-1)


func test_a_mold_breaker_s_taunt_goes_through() -> void:
	var battle := _battle([_mon([&"taunt"], &"mold_breaker")], [_mon([&"splash"], &"aroma_veil")])
	_turn(battle)
	assert_object(battle.active(1, 0).effect(&"taunt")).is_not_null()


func test_cursed_body_disables_nothing_under_a_veil_its_own_or_an_ally_s() -> void:
	for veiled in 2:
		var battle := _battle(
			[
				_mon([&"tackle"], &"aroma_veil" if veiled == 0 else &""),
				_mon([&"splash"], &"aroma_veil" if veiled == 1 else &"")
			],
			[_mon([&"splash"], &"cursed_body"), _mon()],
			true
		)
		var own := battle.active(0, 0)
		var foe := battle.active(1, 0)
		var cursed := BattleField.ability_of(battle, foe)
		var state := battle.random.state
		for draw in 30:
			cursed.on_post_damage(battle, foe, 1, own, _world.moves.find(&"tackle"))
		assert_array(battle.events).is_empty()
		assert_object(own.effect(&"disable")).is_null()
		assert_int(battle.random.state).is_equal(state)


func test_cursed_body_still_disables_beside_another_ability() -> void:
	var battle := _battle(
		[_mon([&"tackle"]), _mon([&"splash"], &"oblivious")],
		[_mon([&"splash"], &"cursed_body"), _mon()],
		true
	)
	var own := battle.active(0, 0)
	var cursed := BattleField.ability_of(battle, battle.active(1, 0))
	for draw in 60:
		if own.effect(&"disable") != null:
			break
		cursed.on_post_damage(battle, battle.active(1, 0), 1, own, _world.moves.find(&"tackle"))
	assert_object(own.effect(&"disable")).is_not_null()
