extends GdUnitTestSuite

# Embargo (design 39, batch 6): its target's item works not for 5 turns,
# and no item of the bag is used on it; gone as it leaves the field.

const World := preload("res://tests/support/battle_world.gd")
const BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Embargo := preload("res://addons/wildgrass/battle/effects/embargo.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var leftovers := WgItem.new()
	leftovers.id = &"leftovers"
	leftovers.name = "Leftovers"
	_world.items.register(leftovers)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Plainmon knowing `moves`, holding `item`.
func _mon(moves: Array, item := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"held_item": item})


## A battle of `kind`: `own` against `foe`; started, the player's faster
## unless `own_first` is false, nothing said yet.
func _battle(own: Array, foe: Array, kind := &"trainer", own_first := true) -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.setup.player = "Red"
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


func test_its_target_s_item_works_not_for_5_turns_with_its_words() -> void:
	var battle := _battle([_mon([&"embargo", &"splash"])], [_mon([&"splash"], &"leftovers")])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2
	var said := _turn(battle)
	assert_int(said.find("wg.battle.embargo.foe")).is_greater(said.find("wg.battle.used"))
	assert_that(foe.active_item(battle)).is_equal(&"")
	assert_that(foe.held_item).is_equal(&"leftovers")
	assert_object(BattleField.item_of(battle, foe)).is_null()
	assert_array(said).not_contains(["wg.battle.restored_with_item.foe"])
	assert_int(foe.hp).is_equal(foe.max_hp / 2)
	# Its fifth turn ends it, with its words; its Leftovers work again.
	for turn in 3:
		said = _turn(battle, WgBattleChoice.use(1))
		assert_array(said).not_contains(["wg.battle.embargo.ended.foe"])
	said = _turn(battle, WgBattleChoice.use(1))
	assert_array(said).contains(["wg.battle.embargo.ended.foe"])
	assert_int(foe.hp).is_equal(foe.max_hp / 2)
	assert_that(foe.active_item(battle)).is_equal(&"leftovers")
	said = _turn(battle, WgBattleChoice.use(1))
	assert_array(said).contains(["wg.battle.restored_with_item.foe"])


func test_it_fails_on_one_already_under_it() -> void:
	var battle := _battle([_mon([&"embargo"])], [_mon([&"splash"])])
	_turn(battle)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.embargo.foe"])
	# Its count not started again: it ends on its first fifth turn.
	for turn in 3:
		said = _turn(battle)
	assert_array(said).contains(["wg.battle.embargo.ended.foe"])


func test_it_is_gone_as_its_holder_leaves_the_field() -> void:
	var own := [_mon([&"splash"], &"leftovers"), _mon([&"splash"])]
	var battle := _battle(own, [_mon([&"embargo"])], &"trainer", false)
	_turn(battle)
	var first: WgBattler = battle.sides[0][0]
	assert_that(first.active_item(battle)).is_equal(&"")
	_turn(battle, WgBattleChoice.switch_to(1))
	_turn(battle, WgBattleChoice.switch_to(1))
	var back: WgBattler = battle.sides[0][0]
	assert_object(back.effect(&"embargo")).is_null()
	assert_that(back.active_item(battle)).is_equal(&"leftovers")
	# One ended, not yet taken away, holds it back no longer.
	var ended := Embargo.new(5)
	back.add_effect(ended)
	assert_that(back.active_item(battle)).is_equal(&"")
	ended.kill()
	assert_that(back.active_item(battle)).is_equal(&"leftovers")


func test_no_item_of_the_bag_is_used_on_it() -> void:
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.kind = &"heal"
	potion.name = "Potion"
	potion.battle_usable = true
	potion.data = {"hp": 20}
	_world.items.register(potion)
	_world.bag.add(&"potion", 3)
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])], &"wild")
	var own: WgBattler = battle.sides[0][0]
	own.hp -= 50
	assert_str(BattleBag.item_refusal(battle, &"potion", 0)).is_empty()
	own.add_effect(Embargo.new(5))
	assert_str(BattleBag.item_refusal(battle, &"potion", 0)).is_equal("wg.battle.embargo")
	var events := battle.choose(WgBattleChoice.use_item(&"potion", 0))
	assert_array(World.keys(events)).is_equal(["wg.battle.embargo"])
	assert_dict(events[0].values).is_equal({"player": "Red", "pokemon": own.name()})
	assert_int(_world.bag.count(&"potion")).is_equal(3)
