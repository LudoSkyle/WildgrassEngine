extends GdUnitTestSuite

# Oblivious's cure after each action, and the mental list (design 39,
# batch 2).

const World := preload("res://tests/support/battle_world.gd")
const Attract := preload("res://addons/wildgrass/battle/effects/attract.gd")
const BattleMental := preload("res://addons/wildgrass/battle/battle_mental.gd")
const Disable := preload("res://addons/wildgrass/battle/effects/disable.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const Taunt := preload("res://addons/wildgrass/battle/effects/taunt.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(gender: WgPokemon.Gender, moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	var made := _world.make(&"plainmon", moves, 50, {"ability": ability})
	made.gender = gender
	return made


## A wild battle of a male Pokémon knowing `moves` (with `ability`)
## against a female one with Oblivious, started; the player's faster.
func _battle(moves: Array = [&"splash"], ability := &"") -> WgBattle:
	var battle := _world.battle(
		[_mon(WgPokemon.Gender.MALE, moves, ability)],
		[_mon(WgPokemon.Gender.FEMALE, [&"splash"], &"oblivious")],
		1,
		&"wild"
	)
	battle.start()
	_own(battle).stages[&"speed"] = 1
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_a_mold_breaker_s_attract_is_cured_after_its_action_its_banner_then_its_words() -> void:
	var battle := _battle([&"attract"], &"mold_breaker")
	var said := _turn(battle)
	var fell := said.find("wg.battle.attract.fell.wild")
	assert_int(fell).is_not_equal(-1)
	var banner := said.find("ability plainmon", fell)
	assert_int(banner).is_greater(fell)
	assert_str(said[banner + 1]).is_equal("wg.battle.attract.over.wild")
	assert_object(_foe(battle).effect(&"attract")).is_null()


func test_a_taunt_it_has_is_cured_after_the_next_action() -> void:
	var battle := _battle()
	_foe(battle).add_effect(Taunt.new(3))
	var said := _turn(battle)
	var banner := said.find("ability plainmon")
	assert_str(said[banner + 1]).is_equal("wg.battle.taunt.ended.wild")
	assert_int(said.count("wg.battle.taunt.ended.wild")).is_equal(1)
	assert_object(_foe(battle).effect(&"taunt")).is_null()


func test_it_cures_neither_disable_nor_heal_block_as_the_main_games() -> void:
	var battle := _battle()
	var foe := _foe(battle)
	foe.add_effect(Disable.new(_world.moves.find(&"splash")))
	foe.add_effect(HealBlock.new())
	var said := _turn(battle)
	assert_array(said).not_contains(["ability plainmon"])
	assert_object(foe.effect(&"disable")).is_not_null()
	assert_object(foe.effect(&"heal_block")).is_not_null()


func test_nothing_to_cure_no_banner() -> void:
	assert_array(_turn(_battle())).not_contains(["ability plainmon"])


func test_the_mental_list_ends_each_one_named_at_once_saying_so() -> void:
	var battle := _battle()
	var own := _own(battle)
	var foe := _foe(battle)
	foe.add_effect(Attract.new(own))
	foe.add_effect(Taunt.new(3))
	foe.add_effect(Disable.new(_world.moves.find(&"splash")))
	var cured: Array[StringName] = [&"attract", &"disable"]
	assert_bool(BattleMental.has_any(foe, cured)).is_true()
	battle.events.clear()
	BattleMental.cure(battle, foe, cured)
	assert_array(World.keys(battle.events)).is_equal(
		["wg.battle.attract.over.wild", "wg.battle.disable_ended.wild"]
	)
	assert_bool(BattleMental.has_any(foe, cured)).is_false()
	(
		assert_array(
			foe.effects.map(func(effect: WgBattleEffect) -> StringName: return effect.name)
		)
		. is_equal([&"taunt"])
	)
	assert_object(foe.effect(&"taunt")).is_not_null()
	assert_array(BattleMental.EFFECTS).is_equal(
		[&"attract", &"encore", &"taunt", &"torment", &"heal_block", &"disable"]
	)
