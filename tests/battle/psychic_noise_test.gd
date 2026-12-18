extends GdUnitTestSuite

# Psychic Noise (design 39): its blow, then Heal Block on each target it
# hurt for two turns, through `can_heal()`; Aroma Veil keeps it off.

const World := preload("res://tests/support/battle_world.gd")
const BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"], ability := &"", level := 50) -> WgPokemon:
	return _world.make(&"plainmon", moves, level, {"ability": ability})


## A wild battle, started, no critical hit, nothing said yet; `double` two
## on each side.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A turn, the player's Pokémon each choosing its move `slot` at `aims`
## (side, position); what is said.
func _turn(battle: WgBattle, aims: Array = [[1, 0]], slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	for aim: Array in aims:
		events.append_array(battle.choose(WgBattleChoice.use(slot, aim[0], aim[1])))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_its_blow_then_heal_block_for_two_turns_with_its_words_as_the_main_games() -> void:
	var battle := _battle([_mon([&"psychic_noise", &"splash"])], [_mon([&"splash"], &"", 100)])
	var foe := battle.active(1, 0)
	var said := _turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	var blocked := said.find("wg.battle.heal_blocked.wild")
	assert_int(blocked).is_greater(said.find("wg.battle.used"))
	foe.hp = foe.max_hp - 10
	assert_bool(BattleHealth.can_heal(battle, foe)).is_false()
	said = _turn(battle, [[1, 0]], 1)
	assert_array(said).contains(["wg.battle.heal_block_ended.wild"])
	assert_object(foe.effect(&"heal_block")).is_null()
	assert_bool(BattleHealth.can_heal(battle, foe)).is_true()


func test_a_longer_heal_block_is_kept_a_shorter_lengthened_its_words_again() -> void:
	for case: Array in [[4, 4], [1, 2]]:
		var battle := _battle([_mon([&"psychic_noise"])], [_mon([&"splash"], &"", 100)])
		var foe := battle.active(1, 0)
		var block := HealBlock.new()
		block.counter = case[0]
		foe.add_effect(block)
		var noise := _world.moves.find(&"psychic_noise")
		var targets: Array[WgBattler] = [foe]
		battle.procedures.procedure_for(noise).deal_effect(
			battle, battle.active(0, 0), noise, targets
		)
		assert_int(block.counter).override_failure_message(str(case)).is_equal(case[1])
		assert_int(foe.effects.count(block)).is_equal(1)
		assert_object(foe.effect(&"heal_block")).is_same(block)
		assert_array(World.keys(battle.events)).contains(["wg.battle.heal_blocked.wild"])


func test_a_target_knocked_out_by_it_gets_none() -> void:
	var battle := _battle([_mon([&"psychic_noise"])], [_mon([&"splash"], &"", 5)])
	var foe := battle.active(1, 0)
	foe.hp = 1
	var said := _turn(battle)
	assert_bool(foe.is_alive()).is_false()
	assert_array(said).not_contains(["wg.battle.heal_blocked.wild"])
	assert_object(foe.effect(&"heal_block")).is_null()


func test_an_aroma_veil_keeps_it_off_its_holder_and_allies_its_blow_still_hurts() -> void:
	var battle := _battle(
		[_mon([&"psychic_noise"]), _mon([&"psychic_noise"])],
		[_mon([&"splash"], &"", 100), _mon([&"splash"], &"aroma_veil", 100)],
		true
	)
	var said := _turn(battle, [[1, 0], [1, 1]])
	for position in 2:
		var foe := battle.active(1, position)
		assert_int(foe.hp).is_less(foe.max_hp)
		assert_object(foe.effect(&"heal_block")).is_null()
	assert_int(said.count("ability plainmon")).is_equal(2)
	assert_int(said.count("wg.battle.aroma_veil.protected.wild")).is_equal(2)
	var banner := said.find("ability plainmon")
	assert_str(said[banner + 1]).is_equal("wg.battle.aroma_veil.protected.wild")
	assert_array(said).not_contains(["wg.battle.heal_blocked.wild"])


func test_a_mold_breaker_goes_past_an_aroma_veil() -> void:
	var battle := _battle(
		[_mon([&"psychic_noise"], &"mold_breaker")], [_mon([&"splash"], &"aroma_veil", 100)]
	)
	var said := _turn(battle)
	assert_object(battle.active(1, 0).effect(&"heal_block")).is_not_null()
	assert_array(said).not_contains(["wg.battle.aroma_veil.protected.wild"])
