extends GdUnitTestSuite

# Gastro Acid (design 39, batch 6): its target's ability suppressed until
# it leaves the field, every read of it with it.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Plainmon knowing `moves`, with `ability`.
func _mon(moves: Array, ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A trainer battle: `own` against `foe`; started, the player's faster
## unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer")
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1 if own_first else -1
	battle.events.clear()
	return battle


## A turn, `choice` for the player: what is said.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_its_target_s_ability_is_suppressed_with_its_words() -> void:
	var battle := _battle([_mon([&"gastro_acid"])], [_mon([&"splash"], &"speed_boost")])
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_int(said.find("wg.battle.ability_suppressed.foe")).is_greater(
		said.find("wg.battle.used")
	)
	assert_object(foe.effect(&"ability_suppressed")).is_not_null()
	assert_that(foe.ability).is_equal(&"")
	assert_that(foe.own_ability).is_equal(&"speed_boost")
	# Its Speed Boost (its ability's effect) no longer raises its Speed.
	var speed: int = foe.stages[&"speed"]
	_turn(battle)
	assert_int(foe.stages[&"speed"]).is_equal(speed)


func test_every_direct_read_goes_without_it() -> void:
	var battle := _battle([_mon([&"gastro_acid"], &"levitate")], [_mon([&"gastro_acid"])], false)
	var own: WgBattler = battle.sides[0][0]
	assert_bool(BattleField.is_grounded(battle, own)).is_false()
	_turn(battle)
	assert_bool(BattleField.is_grounded(battle, own)).is_true()
	assert_object(BattleField.ability_of(battle, own)).is_null()
	# Magic Guard, read directly too.
	battle = _battle([_mon([&"gastro_acid"], &"magic_guard")], [_mon([&"gastro_acid"])], false)
	own = battle.sides[0][0]
	assert_bool(BattleAbilities.hurt_indirectly(own)).is_false()
	_turn(battle)
	assert_bool(BattleAbilities.hurt_indirectly(own)).is_true()


func test_its_ability_is_back_once_it_left_the_field() -> void:
	var own := [_mon([&"splash"], &"levitate"), _mon([&"splash"])]
	var battle := _battle(own, [_mon([&"gastro_acid"])], false)
	var first: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_that(first.ability).is_equal(&"")
	_turn(battle, WgBattleChoice.switch_to(1))
	_turn(battle, WgBattleChoice.switch_to(1))
	var back: WgBattler = battle.sides[0][0]
	assert_that(back.own_ability).is_equal(&"levitate")
	assert_that(back.ability).is_equal(&"levitate")


func test_suppressed_its_ability_does_not_act_as_it_leaves() -> void:
	for ability: StringName in [&"regenerator", &"natural_cure"]:
		for suppressed: bool in [true, false]:
			var own := [_mon([&"splash"], ability), _mon([&"splash"])]
			var hers: StringName = &"gastro_acid" if suppressed else &"splash"
			var battle := _battle(own, [_mon([hers])], false)
			_turn(battle)
			var holder: WgBattler = battle.sides[0][0]
			holder.hp = 1
			holder.status = &"paralysis"
			_turn(battle, WgBattleChoice.switch_to(1))
			var acted := holder.hp > 1 if ability == &"regenerator" else holder.status == &""
			assert_bool(acted).override_failure_message(ability).is_equal(not suppressed)


func test_not_on_one_already_suppressed_nor_on_an_unchangeable_ability() -> void:
	var battle := _battle([_mon([&"gastro_acid"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect.foe"])
	assert_array(said).not_contains(["wg.battle.ability_suppressed.foe"])
	battle = _battle([_mon([&"gastro_acid"])], [_mon([&"splash"], &"schooling")])
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect.foe"])
	assert_that(battle.sides[1][0].ability).is_equal(&"schooling")
	# A Prankster's on a Dark type.
	battle = _battle([_mon([&"gastro_acid"], &"prankster")], [_mon([&"splash"])])
	var dark: WgBattler = battle.sides[1][0]
	dark.types.assign([&"dark"])
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect.foe"])
