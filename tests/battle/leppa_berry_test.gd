extends GdUnitTestSuite

# Leppa Berry (design 39, batch 4).

const World := preload("res://tests/support/battle_world.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var item := WgItem.new()
	item.id = &"leppa_berry"
	item.kind = &"pp"
	item.name = "Leppa Berry"
	item.battle_usable = true
	item.data = {"berry": {}, "pp": 10}
	_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


## A wild battle, the player's Pokémon or the foe (`foe`) holding Leppa
## Berry, each knowing Splash and Growl; started, nothing said yet, the
## player's faster.
func _battle(foe := false) -> WgBattle:
	var held := {"held_item": &"leppa_berry"}
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash", &"growl"], 50, {} if foe else held)],
		[_world.make(&"plainmon", [&"splash", &"growl"], 50, held if foe else {})],
		1,
		&"wild"
	)
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's move in `slot`: its events.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The first event said with `key`.
static func _said(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


## Move slots with these PP, each `[pp, max_pp]`.
static func _slots(pps: Array) -> Array[WgMoveSlot]:
	var slots: Array[WgMoveSlot] = []
	for pp: Array in pps:
		var slot := WgMoveSlot.new()
		slot.pp = pp[0]
		slot.max_pp = pp[1]
		slots.append(slot)
	return slots


func test_at_the_end_of_a_turn_a_move_at_0_pp_gets_10_back_then_the_berry_is_gone() -> void:
	var battle := _battle()
	var own: WgBattler = battle.sides[0][0]
	own.moves[1].max_pp = 40
	own.moves[1].pp = 0
	var events := _turn(battle)
	var said := _said(events, "wg.battle.berry_pp")
	assert_object(said).is_not_null()
	assert_dict(said.values).is_equal(
		{"pokemon": "Plainmon", "item": "Leppa Berry", "move": "Growl"}
	)
	assert_int(own.moves[1].pp).is_equal(10)
	assert_int(own.moves[0].pp).is_equal(9)
	assert_str(String(own.held_item)).is_empty()
	assert_str(String(own.kept_item)).is_empty()


func test_it_waits_for_a_move_to_drop_to_0_pp() -> void:
	var battle := _battle()
	var own: WgBattler = battle.sides[0][0]
	own.moves[1].max_pp = 40
	own.moves[1].pp = 1
	assert_object(_said(_turn(battle), "wg.battle.berry_pp")).is_null()
	assert_str(String(own.held_item)).is_equal("leppa_berry")
	assert_object(_said(_turn(battle, 1), "wg.battle.berry_pp")).is_not_null()
	assert_int(own.moves[1].pp).is_equal(10)
	assert_str(String(own.held_item)).is_empty()


func test_a_move_s_pp_come_back_at_most_to_its_most() -> void:
	var battle := _battle()
	var own: WgBattler = battle.sides[0][0]
	own.moves[1].max_pp = 5
	own.moves[1].pp = 0
	_turn(battle)
	assert_int(own.moves[1].pp).is_equal(5)


func test_a_wild_holder_s_line_is_the_wild_one() -> void:
	var battle := _battle(true)
	var foe: WgBattler = battle.sides[1][0]
	foe.moves[1].max_pp = 40
	foe.moves[1].pp = 0
	assert_object(_said(_turn(battle), "wg.battle.berry_pp.wild")).is_not_null()
	assert_int(foe.moves[1].pp).is_equal(10)


func test_the_first_at_0_pp_else_the_fewest_of_those_missing_some_else_the_fewest() -> void:
	var battler := WgBattler.new()
	battler.moves = _slots([[3, 5], [2, 10], [0, 5], [0, 5]])
	assert_int(Items.berry_move(battler)).is_equal(2)
	battler.moves = _slots([[5, 5], [4, 10], [4, 8], [1, 1]])
	assert_int(Items.berry_move(battler)).is_equal(1)
	battler.moves = _slots([[3, 10], [1, 1]])
	assert_int(Items.berry_move(battler)).is_equal(0)
	battler.moves = _slots([[5, 5], [3, 3], [3, 3]])
	assert_int(Items.berry_move(battler)).is_equal(1)
	battler.moves = _slots([])
	assert_int(Items.berry_move(battler)).is_equal(-1)


func test_eaten_by_one_with_no_move_it_says_nothing() -> void:
	var battle := _battle()
	var own: WgBattler = battle.sides[0][0]
	own.moves.clear()
	Items.eat(battle, own, _world.items.item(&"leppa_berry"))
	assert_array(World.keys(battle.events)).is_empty()


func test_a_berry_the_game_does_not_list_stays_held() -> void:
	_world.cleanup()
	_world = World.new(self)
	var battle := _battle()
	var own: WgBattler = battle.sides[0][0]
	own.moves[1].pp = 0
	assert_object(_said(_turn(battle), "wg.battle.berry_pp")).is_null()
	assert_int(own.moves[1].pp).is_equal(0)
	assert_str(String(own.held_item)).is_equal("leppa_berry")
