extends GdUnitTestSuite

# Magic Room (design 39, batch 6): on the field for 5 turns, every
# battler's item works not; used again, it ends; the bag's items still do.

const World := preload("res://tests/support/battle_world.gd")
const BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const MagicRoom := preload("res://addons/wildgrass/battle/effects/magic_room.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"leftovers", &"air_balloon"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Plainmon knowing `moves`, holding `item`.
func _mon(moves: Array, item := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"held_item": item})


## A trainer battle: `own` against `foe`; started, the player's faster,
## nothing said yet.
func _battle(own: WgPokemon, foe: WgPokemon) -> WgBattle:
	var battle := _world.battle([own], [foe], 1, &"trainer")
	battle.setup.player = "Red"
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, `choice` for the player: what is said.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return World.said(events)


## The Magic Rooms on the field.
static func _rooms(battle: WgBattle) -> int:
	return (
		battle
		. field_effects
		. filter(func(effect: WgBattleEffect) -> bool: return effect.name == &"magic_room")
		. size()
	)


func test_every_item_works_not_for_5_turns_with_its_words() -> void:
	var battle := _battle(
		_mon([&"magic_room", &"splash"], &"leftovers"), _mon([&"splash"], &"leftovers")
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = own.max_hp / 2
	foe.hp = foe.max_hp / 2
	var said := _turn(battle)
	assert_int(said.find("wg.battle.magic_room")).is_greater(said.find("wg.battle.used"))
	for battler: WgBattler in [own, foe]:
		assert_that(battler.active_item(battle)).is_equal(&"")
		assert_that(battler.held_item).is_equal(&"leftovers")
		assert_object(BattleField.item_of(battle, battler)).is_null()
		assert_int(battler.hp).is_equal(battler.max_hp / 2)
	# Its fifth turn ends it, its words once; the Leftovers work the next.
	for turn in 3:
		said = _turn(battle, WgBattleChoice.use(1))
		assert_array(said).not_contains(["wg.battle.magic_room.ended"])
	said = _turn(battle, WgBattleChoice.use(1))
	assert_int(said.count("wg.battle.magic_room.ended")).is_equal(1)
	assert_int(_rooms(battle)).is_equal(0)
	assert_that(own.active_item(battle)).is_equal(&"leftovers")
	said = _turn(battle, WgBattleChoice.use(1))
	assert_array(said).contains(
		["wg.battle.restored_with_item", "wg.battle.restored_with_item.foe"]
	)


func test_used_again_it_ends_with_its_ending_words_only() -> void:
	var battle := _battle(_mon([&"magic_room"], &"leftovers"), _mon([&"splash"]))
	_turn(battle)
	var said := _turn(battle)
	assert_int(said.count("wg.battle.magic_room.ended")).is_equal(1)
	assert_array(said).not_contains(["wg.battle.magic_room"])
	assert_int(_rooms(battle)).is_equal(0)
	var own: WgBattler = battle.sides[0][0]
	assert_that(own.active_item(battle)).is_equal(&"leftovers")
	# A third use brings it back.
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.magic_room"])
	assert_int(_rooms(battle)).is_equal(1)


func test_a_direct_read_goes_without_it_and_one_ended_holds_back_no_more() -> void:
	var battle := _battle(_mon([&"splash"], &"air_balloon"), _mon([&"splash"]))
	var own: WgBattler = battle.sides[0][0]
	assert_bool(BattleField.is_grounded(battle, own)).is_false()
	var room := MagicRoom.new(5)
	battle.field_effects.append(room)
	assert_bool(BattleField.is_grounded(battle, own)).is_true()
	room.kill()
	assert_bool(BattleField.is_grounded(battle, own)).is_false()


func test_one_use_in_a_double_makes_one_room_past_a_protect() -> void:
	var own := [_mon([&"magic_room"]), _mon([&"magic_room"])]
	var battle := _world.battle(own, [_mon([&"protect"]), _mon([&"protect"])], 1)
	battle.setup.double = true
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var said := World.said(battle.play_turn())
	# The first makes it, the second ends it: each once.
	assert_int(said.count("wg.battle.magic_room")).is_equal(1)
	assert_int(said.count("wg.battle.magic_room.ended")).is_equal(1)
	assert_int(_rooms(battle)).is_equal(0)


func test_the_bag_s_items_still_work_under_it() -> void:
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.kind = &"heal"
	potion.name = "Potion"
	potion.battle_usable = true
	potion.data = {"hp": 20}
	_world.items.register(potion)
	_world.bag.add(&"potion", 3)
	var battle := _battle(_mon([&"splash"]), _mon([&"splash"]))
	battle.sides[0][0].hp -= 50
	battle.field_effects.append(MagicRoom.new(5))
	assert_str(BattleBag.item_refusal(battle, &"potion", 0)).is_empty()
