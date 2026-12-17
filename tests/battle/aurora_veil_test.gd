extends GdUnitTestSuite

# Aurora Veil (feature 33, step 6b, decision 10): raised in hail, it halves
# physical and special moves on its side, without adding up with Reflect
# and Light Screen.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the damage's random factor at 100,
## the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A plainmon knowing `moves` against one knowing `foe_moves`.
func _plain(moves: Array, foe_moves: Array = [&"splash"]) -> WgBattle:
	return _battle([_world.make(&"plainmon", moves)], [_world.make(&"plainmon", foe_moves)])


## A turn: the player's move `slot` chosen.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.keys(events)


## The damage of the move `id` from `user` on `target`, no critical hit
## unless `critical`.
func _damage(
	battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName, critical := false
) -> int:
	return BattleFormulas.damage(battle, user, target, _world.moves.find(id), critical)


## An Aurora Veil on the player's side of a battle no longer kept.
func _veil_of_a_battle_gone() -> WgBattleEffect:
	return Wall.new(_plain([&"splash"]), &"aurora_veil", 0, 5)


func test_aurora_veil_halves_physical_and_special_moves_in_hail_for_5_turns() -> void:
	var battle := _plain([&"aurora_veil"])
	battle.weather = Weather.new(&"hail", 99)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var physical := _damage(battle, foe, own, &"tackle")
	var special := _damage(battle, foe, own, &"ember")
	var critical := _damage(battle, foe, own, &"tackle", true)
	var against_foe := _damage(battle, own, foe, &"tackle")
	assert_array(_turn(battle)).contains(["wg.battle.aurora_veil"])
	assert_int(BattleStatuses.side_effect(battle, 0, &"aurora_veil").counter).is_equal(4)
	assert_int(_damage(battle, foe, own, &"tackle")).is_less(physical)
	assert_int(_damage(battle, foe, own, &"ember")).is_less(special)
	assert_int(_damage(battle, foe, own, &"tackle", true)).is_equal(critical)
	assert_int(_damage(battle, own, foe, &"tackle")).is_equal(against_foe)
	# Raised already: it fails.
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	for _turn_left in 2:
		assert_array(_turn(battle)).not_contains(["wg.battle.aurora_veil.ended"])
	# Its fifth turn, counting the one it was raised on.
	assert_array(_turn(battle)).contains(["wg.battle.aurora_veil.ended"])
	assert_object(BattleStatuses.side_effect(battle, 0, &"aurora_veil")).is_null()


func test_aurora_veil_lasts_8_turns_with_a_light_clay_and_says_the_foe_s() -> void:
	var battle := _plain([&"splash"], [&"aurora_veil"])
	battle.weather = Weather.new(&"hail", 99)
	battle.sides[1][0].held_item = &"light_clay"
	assert_array(_turn(battle)).contains(["wg.battle.aurora_veil.foe"])
	assert_int(BattleStatuses.side_effect(battle, 1, &"aurora_veil").counter).is_equal(7)
	var veil := BattleStatuses.side_effect(battle, 1, &"aurora_veil")
	veil.counter = 1
	assert_array(_turn(battle)).contains(["wg.battle.aurora_veil.ended.foe"])


func test_aurora_veil_fails_in_hail_not_felt() -> void:
	var battle := _plain([&"aurora_veil"])
	battle.weather = Weather.new(&"hail", 99)
	battle.sides[1][0].ability = &"air_lock"
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_array(battle.side_effects[0]).is_empty()


func test_aurora_veil_doesn_t_add_up_with_reflect_nor_light_screen() -> void:
	var battle := _plain([&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var physical := _damage(battle, foe, own, &"tackle")
	var special := _damage(battle, foe, own, &"ember")
	var reflect := Wall.new(battle, &"reflect", 0, 5)
	BattleStatuses.add_side_effect(battle, 0, reflect)
	var walled := _damage(battle, foe, own, &"tackle")
	assert_int(walled).is_less(physical)
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"aurora_veil", 0, 5))
	assert_int(_damage(battle, foe, own, &"tackle")).is_equal(walled)
	var veiled := _damage(battle, foe, own, &"ember")
	assert_int(veiled).is_less(special)
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"light_screen", 0, 5))
	assert_int(_damage(battle, foe, own, &"ember")).is_equal(veiled)
	# A Reflect gone: the veil alone, as much.
	reflect.kill()
	assert_int(_damage(battle, foe, own, &"tackle")).is_equal(walled)
	# The other side's Reflect: not its own.
	var foe_veiled := _plain([&"splash"])
	var mine: WgBattler = foe_veiled.sides[0][0]
	var theirs: WgBattler = foe_veiled.sides[1][0]
	var open_hit := _damage(foe_veiled, mine, theirs, &"tackle")
	BattleStatuses.add_side_effect(foe_veiled, 0, Wall.new(foe_veiled, &"reflect", 0, 5))
	BattleStatuses.add_side_effect(foe_veiled, 1, Wall.new(foe_veiled, &"aurora_veil", 1, 5))
	assert_int(_damage(foe_veiled, mine, theirs, &"tackle")).is_less(open_hit)
	# Status moves: nothing to halve.
	var veil := Wall.new(battle, &"aurora_veil", 0, 5)
	var growl := _world.moves.find(&"growl")
	assert_float(veil.mod1_multiplier(foe, own, growl, false)).is_equal(1.0)


func test_a_veil_outliving_its_battle_still_halves() -> void:
	var veil := _veil_of_a_battle_gone()
	var battle := _plain([&"splash"])
	var tackle := _world.moves.find(&"tackle")
	var target: WgBattler = battle.sides[0][0]
	assert_float(veil.mod1_multiplier(battle.sides[1][0], target, tackle, false)).is_equal(0.5)


func test_brick_break_breaks_an_aurora_veil() -> void:
	var battle := _plain([&"brick_break"])
	BattleStatuses.add_side_effect(battle, 1, Wall.new(battle, &"aurora_veil", 1, 5))
	assert_array(_turn(battle)).contains(["wg.battle.aurora_veil.ended.foe"])
	assert_array(battle.side_effects[1]).is_empty()


func test_aurora_veil_fails_without_hail() -> void:
	var battle := _plain([&"aurora_veil"])
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_array(battle.side_effects[0]).is_empty()
